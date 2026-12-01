import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../app/native.dart';
import '../app/theme.dart';
import 'buddy.dart';
import 'phone_setup.dart';
import 'widgets.dart';

const _ig = 'com.instagram.android';
const _yt = 'com.google.android.youtube';
const _goal = 5;

Future<void> openReelTest(BuildContext context) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => const ReelTestScreen()));

/// A guided check of the Reels & Shorts counter: open each app, watch a few, see the result,
/// and (if something's off) send the developer a structure-only log.
class ReelTestScreen extends StatefulWidget {
  const ReelTestScreen({super.key});

  @override
  State<ReelTestScreen> createState() => _ReelTestScreenState();
}

class _ReelTestScreenState extends State<ReelTestScreen> with WidgetsBindingObserver {
  Map<String, int> _base = const {};
  Map<String, int> _now = const {};
  Set<String> _installed = const {};
  bool _alive = true;
  bool _ready = false;
  String? _method;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<Map<String, int>> _today() async {
    final r = await Native.reels(1);
    return r.isEmpty ? const {} : r.values.last;
  }

  Future<void> _start() async {
    await Native.diagStart(300);
    final base = await _today();
    final apps = await Native.installedApps();
    final alive = await Native.serviceAlive();
    if (!mounted) return;
    setState(() {
      _base = base;
      _now = base;
      _installed = apps.map((a) => a.package).toSet();
      _alive = alive;
      _ready = true;
    });
  }

  Future<void> _refresh() async {
    final now = await _today();
    final alive = await Native.serviceAlive();
    final st = await Native.reelStatus();
    if (mounted) setState(() => (_now = now, _alive = alive, _method = st['tier'] as String?));
  }

  int _counted(String pkg) => (_now[pkg] ?? 0) - (_base[pkg] ?? 0);

  Future<void> _share() async {
    final log = await Native.diagReport();
    final summary = 'Result: Instagram ${_counted(_ig)} counted, YouTube ${_counted(_yt)} counted (goal $_goal each)\n';
    await SharePlus.instance.share(ShareParams(text: summary + log, subject: 'LockFeed reels test'));
  }

  @override
  Widget build(BuildContext context) {
    final lf = context.lf;
    final ig = _counted(_ig), yt = _counted(_yt);
    final hasIg = _installed.contains(_ig), hasYt = _installed.contains(_yt);
    final tested = (hasIg ? ig > 0 : true) && (hasYt ? yt > 0 : true) && (hasIg || hasYt);
    final good = (!hasIg || ig >= _goal - 1) && (!hasYt || yt >= _goal - 1) && (hasIg || hasYt);
    return Scaffold(
      appBar: AppBar(title: const Text('Test the Reels counter')),
      body: !_ready
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
              children: [
                Text(
                  'Takes about a minute. Watch $_goal reels in each app, staying about 2 seconds on each, '
                  'then come back here. This screen updates by itself.',
                  style: TextStyle(color: lf.muted, height: 1.4),
                ),
                const SizedBox(height: 16),
                if (!_alive)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Panel(
                      onTap: () => showLockStopped(context),
                      color: lf.dangerSoft,
                      borderColor: lf.danger.withValues(alpha: 0.35),
                      child: const Text(
                        'The counter isn’t running because your phone stopped LockFeed. Tap here to fix that first.',
                        style: TextStyle(fontWeight: FontWeight.w600, height: 1.35),
                      ),
                    ),
                  ),
                _AppStep(
                  n: 1,
                  name: 'Instagram Reels',
                  installed: hasIg,
                  counted: ig,
                  howTo: 'Open Instagram, tap the Reels tab, watch $_goal reels.',
                  onOpen: () => Native.launchApp(_ig),
                ),
                _AppStep(
                  n: 2,
                  name: 'YouTube Shorts',
                  installed: hasYt,
                  counted: yt,
                  howTo: 'Open YouTube, tap Shorts, watch $_goal Shorts.',
                  onOpen: () => Native.launchApp(_yt),
                ),
                const SizedBox(height: 4),
                SetupStep(
                  n: 3,
                  title: !tested
                      ? 'Your result'
                      : good
                          ? 'The counter works on your phone'
                          : 'Something’s off. Send it to us',
                  body: !tested
                      ? 'Finish steps 1 and 2, then your result shows here.'
                      : good
                          ? 'Nice. ${_method == 'swipe' ? 'It counts each finished swipe on this phone. ' : ''}If it ever looks wrong, run this test again.'
                          : 'Tap below to send a short report. It has only screen structure (view names, sizes, '
                              'list positions) plus your phone model. No text, photos, accounts or messages.',
                  done: tested && good,
                  button: tested && !good ? 'Send report' : null,
                  onTap: _share,
                ),
                if (tested && good)
                  Center(child: LockBuddy(mood: BuddyMood.proud, size: 72)),
                const SizedBox(height: 8),
                TextButton(onPressed: _share, child: Text('Send a report anyway', style: TextStyle(color: lf.muted))),
              ],
            ),
    );
  }
}

class _AppStep extends StatelessWidget {
  const _AppStep({
    required this.n,
    required this.name,
    required this.installed,
    required this.counted,
    required this.howTo,
    required this.onOpen,
  });
  final int n;
  final String name, howTo;
  final bool installed;
  final int counted;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final lf = context.lf;
    final done = counted >= _goal;
    return SetupStep(
        n: n,
        title: name,
        body: !installed
            ? 'Not installed on this phone. Skip this step.'
            : counted == 0
                ? howTo
                : '$counted of $_goal counted${done ? '. Done!' : '. Keep going.'}',
        done: done || !installed,
        button: installed && !done ? 'Open ${name.split(' ').first}' : null,
        onTap: onOpen,
        footer: installed && counted > 0 && !done
            ? Padding(
                padding: const EdgeInsets.only(top: 8),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(value: counted / _goal, minHeight: 8, backgroundColor: lf.border),
                ),
              )
            : null,
    );
  }
}
