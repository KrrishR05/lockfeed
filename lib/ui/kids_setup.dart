import 'package:flutter/material.dart';

import '../app/native.dart';
import '../app/scope.dart';
import '../app/theme.dart';
import '../pro/paywall.dart';
import 'app_picker.dart';
import 'home.dart';
import 'kids_and_language.dart';
import 'onboarding.dart';
import 'parent_pin.dart';
import 'widgets.dart';

/// Kids mode, the parent's way in: the guided setup the first time, the settings screen after that.
/// Free users can walk through the whole setup; Pro is asked for only at the end, to switch it on.
Future<void> openKidsSetup(BuildContext context, ProtectionStatus status) async {
  final store = context.store;
  // Once Kids mode is set up, changing it (timer, games, level) is for the parent only.
  if (store.kidApps.isNotEmpty && !await askPin(context, reason: 'Kids mode needs the parent PIN', always: true)) return;
  if (!context.mounted) return;
  if (store.hasPro && store.kidApps.isNotEmpty) {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => KidsModeScreen(status: status)));
    return;
  }
  await Navigator.of(context).push(MaterialPageRoute(builder: (_) => KidsSetupScreen(status: status)));
}

class KidsSetupScreen extends StatefulWidget {
  const KidsSetupScreen({super.key, required this.status});
  final ProtectionStatus status;

  @override
  State<KidsSetupScreen> createState() => _KidsSetupScreenState();
}

class _KidsSetupScreenState extends State<KidsSetupScreen> {
  int _step = 0;
  late final _name = TextEditingController(text: context.store.kidName);
  late int _level = context.store.kidLevel;
  late Set<String> _apps = Set.of(context.store.kidApps);
  late bool _hindi = context.store.kidHindi;
  late int _minutes = context.store.kidMinutes;

  static const _steps = 5;

  String get _kid => _name.text.trim().isEmpty ? 'your child' : _name.text.trim();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _next() {
    FocusScope.of(context).unfocus();
    setState(() => _step++);
  }

  void _back() {
    if (_step == 0) {
      Navigator.pop(context);
    } else {
      setState(() => _step--);
    }
  }

  /// Save what the parent chose. The apps are locked only with Pro, so a free user doesn't go past
  /// the free app limit; the rest is saved either way, so nothing has to be typed again.
  Future<bool> _save() async {
    final store = context.store;
    await store.setKidName(_name.text);
    await store.setKidLevel(_level);
    await store.setKidHindi(_hindi);
    await store.setKidMinutes(_minutes);
    await store.setKidApps(_apps);
    if (!store.hasPro) return false;
    await widget.status.setLocked({...widget.status.locked, ..._apps});
    return true;
  }

  Future<void> _finish() async {
    if (await _save()) {
      _next();
      return;
    }
    if (!mounted) return;
    await openPro(context, reason: 'Turn on Kids mode for $_kid');
    if (!mounted) return;
    final on = await _save();
    if (!mounted) return;
    if (on) {
      _next();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Your setup is saved. Kids mode switches on when you start Pro.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final lf = context.lf;
    final done = _step == _steps - 1;
    return PopScope(
      canPop: _step == 0 || done,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _back();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Kids mode'),
          leading: done ? const SizedBox.shrink() : IconButton(icon: const Icon(Icons.arrow_back_rounded), onPressed: _back),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(4),
            child: LinearProgressIndicator(value: (_step + 1) / _steps, backgroundColor: lf.accentSoft),
          ),
        ),
        body: SafeArea(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: KeyedSubtree(key: ValueKey(_step), child: _body(context)),
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context) => switch (_step) {
        0 => _intro(context),
        1 => _child(context),
        2 => _pickApps(context),
        3 => _pin(context),
        _ => _done(context),
      };

  Widget _page(BuildContext context, {required List<Widget> children, required Widget button}) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ListView(padding: const EdgeInsets.fromLTRB(24, 20, 24, 12), children: children),
          ),
          Padding(padding: const EdgeInsets.fromLTRB(24, 0, 24, 16), child: button),
        ],
      );

  Widget _intro(BuildContext context) {
    final lf = context.lf;
    Widget point(IconData icon, String title, String text) => Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: context.cs.primary, size: 28),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                    const SizedBox(height: 2),
                    Text(text, style: TextStyle(color: lf.muted, height: 1.35)),
                  ],
                ),
              ),
            ],
          ),
        );
    return _page(
      context,
      children: [
        Text('Learning before playing', style: context.tt.headlineSmall),
        const SizedBox(height: 8),
        Text('Set it up once in about 2 minutes. You don’t need to know anything technical.',
            style: TextStyle(color: lf.muted, height: 1.4)),
        const SizedBox(height: 24),
        point(Icons.quiz_rounded, 'A question before each game',
            'Pictures, animals, India, space, English, science and maths, made for ages 3 to 11.'),
        point(Icons.lock_rounded, 'They can’t switch it off',
            'A parent PIN guards LockFeed, its settings and uninstalling.'),
        point(Icons.insights_rounded, 'See how they did',
            'Home shows how many questions your child answered today and how many were right.'),
      ],
      button: FilledButton(onPressed: _next, child: const Text('Start setup')),
    );
  }

  Widget _child(BuildContext context) {
    final lf = context.lf;
    Widget level(int v, String title, String text) {
      final on = _level == v;
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Panel(
          flat: true,
          color: on ? lf.accentSoft : null,
          onTap: () => setState(() => _level = v),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                    Text(text, style: TextStyle(color: lf.muted, fontSize: 13)),
                  ],
                ),
              ),
              Icon(on ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                  color: on ? context.cs.primary : lf.muted),
            ],
          ),
        ),
      );
    }

    return _page(
      context,
      children: [
        Text('Who is it for?', style: context.tt.headlineSmall),
        const SizedBox(height: 16),
        TextField(
          controller: _name,
          textCapitalization: TextCapitalization.words,
          maxLength: 20,
          decoration: const InputDecoration(labelText: 'Child’s first name (optional)', hintText: 'e.g. Aarav'),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 8),
        Text('How old?', style: context.tt.titleMedium),
        const SizedBox(height: 10),
        level(0, 'Ages 3 to 4', 'Pictures only: animals, colours, counting. No reading needed'),
        level(1, 'Ages 5 to 7', 'Pictures, simple sums and easy questions'),
        level(2, 'Ages 8 to 11', 'Tables, spelling, India, space and science'),
        const SizedBox(height: 6),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Also show questions in Hindi', style: TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text('For picture questions', style: TextStyle(color: lf.muted, fontSize: 13)),
          value: _hindi,
          onChanged: (v) => setState(() => _hindi = v),
        ),
        const SizedBox(height: 6),
        Text('After a right answer, the app stays open for', style: context.tt.titleMedium),
        const SizedBox(height: 10),
        KidMinutesPicker(value: _minutes, onChanged: (v) => setState(() => _minutes = v)),
      ],
      button: FilledButton(onPressed: _next, child: const Text('Next')),
    );
  }

  Widget _pickApps(BuildContext context) => Column(
        children: [
          Expanded(
            child: AppPickerList(
              selected: _apps,
              onChanged: (s) => setState(() => _apps = s),
              header: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Which apps does $_kid play?', style: context.tt.headlineSmall),
                    const SizedBox(height: 6),
                    Text('Games, YouTube, YouTube Kids… Tap each one.',
                        style: TextStyle(color: context.lf.muted, height: 1.4)),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _apps.isEmpty ? null : _next,
                child: Text(_apps.isEmpty ? 'Pick at least one app' : 'Next (${_apps.length} picked)'),
              ),
            ),
          ),
        ],
      );

  Widget _pin(BuildContext context) {
    final store = context.store;
    final lf = context.lf;
    return _page(
      context,
      children: [
        Text('Add a parent PIN', style: context.tt.headlineSmall),
        const SizedBox(height: 8),
        Text(
          'Without it, a clever child can open LockFeed and remove their games. With it, the PIN is needed to '
          'change LockFeed, open Android Settings or uninstall apps.',
          style: TextStyle(color: lf.muted, height: 1.4),
        ),
        const SizedBox(height: 20),
        if (store.hasPin)
          Panel(
            color: lf.accentSoft,
            child: const Row(
              children: [
                Icon(Icons.check_circle_rounded),
                SizedBox(width: 10),
                Expanded(child: Text('Parent PIN is on', style: TextStyle(fontWeight: FontWeight.w700))),
              ],
            ),
          )
        else
          OutlinedButton.icon(
            onPressed: () async {
              await openParentPin(context);
              if (mounted) setState(() {});
            },
            icon: const Icon(Icons.pin_rounded),
            label: const Text('Set a 4-digit PIN'),
          ),
      ],
      button: FilledButton(
        onPressed: _finish,
        child: Text(store.hasPin ? 'Turn on Kids mode' : 'Skip and turn on'),
      ),
    );
  }

  Widget _done(BuildContext context) {
    final lf = context.lf;
    final first = _apps.isEmpty ? null : _apps.first;
    return _page(
      context,
      children: [
        const SizedBox(height: 24),
        const Center(child: LogoMark(size: 72)),
        const SizedBox(height: 20),
        Text('All set!', textAlign: TextAlign.center, style: context.tt.headlineMedium),
        const SizedBox(height: 8),
        Text(
          'Next time $_kid opens ${_apps.length == 1 ? 'that app' : 'one of those ${_apps.length} apps'}, '
          'a question comes first. Get it right and the game opens.',
          textAlign: TextAlign.center,
          style: TextStyle(color: lf.muted, height: 1.4),
        ),
        const SizedBox(height: 20),
        if (first != null)
          OutlinedButton.icon(
            onPressed: () async {
              final apps = await Native.installedApps();
              if (!context.mounted) return;
              final app = apps.firstWhere((a) => a.package == first, orElse: () => AppInfo(first, 'the game'));
              await openPreview(context, app);
            },
            icon: const Icon(Icons.play_circle_outline_rounded),
            label: const Text('Try what your child will see'),
          ),
      ],
      button: FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Done')),
    );
  }
}

/// How long a kids' app stays open before the next question.
class KidMinutesPicker extends StatelessWidget {
  const KidMinutesPicker({super.key, required this.value, required this.onChanged});
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => SegmentedButton<int>(
        showSelectedIcon: false,
        segments: const [
          ButtonSegment(value: 5, label: Text('5 min')),
          ButtonSegment(value: 10, label: Text('10 min')),
          ButtonSegment(value: 15, label: Text('15 min')),
          ButtonSegment(value: 30, label: Text('30 min')),
        ],
        selected: {value},
        onSelectionChanged: (v) => onChanged(v.first),
      );
}
