import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/native.dart';
import '../app/theme.dart';
import '../data/bank.dart';
import '../data/store.dart';
import '../ui/parent_pin.dart';
import 'buddy_wait.dart';
import 'gate_flow.dart';

/// Root of the `lockMain` isolate. It lives in a pre-warmed engine and is shown
/// by LockActivity whenever a locked app is opened.
class GateApp extends StatefulWidget {
  const GateApp({super.key});

  @override
  State<GateApp> createState() => _GateAppState();
}

class _GateAppState extends State<GateApp> {
  Store? _store;
  QuestionBank? _bank;
  AppInfo? _target;
  int _generation = 0;
  DateTime _lastLock = DateTime(2000);

  @override
  void initState() {
    super.initState();
    Native.setHandler(_onCall);
    _init();
  }

  Future<void> _init() async {
    final results = await Future.wait([Store.load(), QuestionBank.load(), Native.lockTarget()]);
    if (!mounted) return;
    setState(() {
      _store = results[0] as Store;
      _bank = results[1] as QuestionBank;
      _target ??= results[2] as AppInfo?;
    });
  }

  Future<dynamic> _onCall(MethodCall call) async {
    if (call.method == 'lock') {
      final m = call.arguments as Map;
      final app = AppInfo(m['package'] as String, m['label'] as String);
      // A launching app can report itself twice; don't restart a quiz that just began.
      final now = DateTime.now();
      if (_target?.package == app.package && now.difference(_lastLock) < const Duration(seconds: 3)) return null;
      _lastLock = now;
      Native.icon(app.package);
      await _store?.reload();
      if (!mounted) return null;
      setState(() {
        _target = app;
        _generation++;
      });
    }
    return null;
  }

  Future<void> _close(bool openApp) async {
    final gen = _generation;
    await Native.closeGate(openApp: openApp);
    // Clear after the activity is gone so the next lock starts fresh.
    await Future.delayed(const Duration(milliseconds: 350));
    // A new lock that arrived meanwhile must not be wiped.
    if (mounted && gen == _generation) {
      setState(() {
        _target = null;
        _generation++;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = _store;
    return ListenableBuilder(
      listenable: store ?? ValueNotifier(0),
      builder: (context, _) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'LockFeed',
        theme: kLightTheme,
        darkTheme: kDarkTheme,
        themeMode: store?.themeMode ?? ThemeMode.system,
        builder: (c, child) => MediaQuery(
          data: MediaQuery.of(c).copyWith(textScaler: MediaQuery.of(c).textScaler.clamp(maxScaleFactor: 1.2)),
          child: child!,
        ),
        home: Builder(
          builder: (context) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: (Theme.of(context).brightness == Brightness.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
              .copyWith(statusBarColor: Colors.transparent),
          child: (store == null || _bank == null || _target == null)
              ? const _Loading()
              : Native.pinGuarded.contains(_target!.package)
                  ? _PinGate(key: ValueKey(_generation), app: _target!, store: store, onClose: _close)
                  : GateFlow(
                  key: ValueKey(_generation),
                  app: _target!,
                  store: store,
                  bank: _bank!,
                  onClose: _close,
                ),
          ),
        ),
      ),
    );
  }
}

/// Android Settings or an uninstall screen while a parent PIN is set: the PIN instead of a quiz.
class _PinGate extends StatelessWidget {
  const _PinGate({super.key, required this.app, required this.store, required this.onClose});
  final AppInfo app;
  final Store store;
  final void Function(bool openApp) onClose;

  Future<void> _open() async {
    // Open until they leave it, like a solved quiz.
    await Native.grantUnlock(app.package, 0);
    onClose(true);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<LockConfig>(
        future: Native.config(),
        builder: (context, snap) {
          final cfg = snap.data;
          if (cfg == null) return const _Loading();
          if (cfg.inUltraLock) return _UltraClosed(app: app, start: store.detoxStart, until: cfg.detoxUntil, onClose: onClose);
          return _pinPad(context);
        },
      );

  Widget _pinPad(BuildContext context) => PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) onClose(false);
        },
        child: Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            actions: [TextButton(onPressed: () => onClose(false), child: const Text('Not now'))],
          ),
          body: PinPad(
            title: 'Parent PIN',
            subtitle: '${app.label} needs the parent PIN',
            check: store.checkPin,
            onDone: (ok) {
              if (ok) _open();
            },
            onForgot: () async {
              if (await askRecovery(context, store)) _open();
            },
          ),
        ),
      );
}

/// Ultra lock is on: Android Settings and uninstall screens stay closed until it ends (no PIN, no way out).
class _UltraClosed extends StatelessWidget {
  const _UltraClosed({required this.app, required this.start, required this.until, required this.onClose});
  final AppInfo app;
  final int start, until;
  final void Function(bool openApp) onClose;

  @override
  Widget build(BuildContext context) {
    final end = DateTime.fromMillisecondsSinceEpoch(until);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) onClose(false);
      },
      child: Scaffold(
        body: BuddyWait(
          start: start > 0 && start < until ? DateTime.fromMillisecondsSinceEpoch(start) : DateTime.now(),
          until: end,
          title: 'Ultra lock is on',
          subtitle: '${app.label} is closed until ${lockEndText(context, end)}. '
              'Calls, messages and the camera still work.',
          actions: [FilledButton(onPressed: () => onClose(false), child: const Text('Back to home'))],
        ),
      ),
    );
  }
}

/// Shown while the quiz engine starts (first open after a while): never a blank screen.
class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => const Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 3)),
              SizedBox(height: 14),
              Text('Loading your question…'),
            ],
          ),
        ),
      );
}
