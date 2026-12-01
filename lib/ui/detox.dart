import 'dart:async';

import 'package:flutter/material.dart';

import '../app/scope.dart';
import '../app/theme.dart';
import '../pro/paywall.dart';
import 'brain.dart';
import 'home.dart';
import 'ultra_lock.dart';
import 'widgets.dart';

Future<void> openDetox(BuildContext context, ProtectionStatus status) async {
  // A running detox can always be opened (to see the time or end it), even if Pro ended meanwhile.
  if (!status.config.inDetox && !requirePro(context, 'Focus Detox is a Pro mode')) return;
  await Navigator.of(context).push(MaterialPageRoute(builder: (_) => DetoxScreen(status: status)));
}

/// Focus Detox: every locked app stays closed for a set time. No quiz unlocks;
/// only an emergency unlock (3 hard answers in a row) gets you in, and it skips the bonus.
class DetoxScreen extends StatefulWidget {
  const DetoxScreen({super.key, required this.status});
  final ProtectionStatus status;

  @override
  State<DetoxScreen> createState() => _DetoxScreenState();
}

class _DetoxScreenState extends State<DetoxScreen> {
  Duration _pick = const Duration(hours: 1);
  late bool _all = widget.status.config.detoxAll;
  Timer? _tick;

  static const _options = <(String, Duration?)>[
    ('30 min', Duration(minutes: 30)),
    ('1 hour', Duration(hours: 1)),
    ('2 hours', Duration(hours: 2)),
    ('4 hours', Duration(hours: 4)),
    ('8 hours', Duration(hours: 8)),
    ('Until 6 am', null),
  ];

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  Duration _untilSix() {
    final now = DateTime.now();
    var six = DateTime(now.year, now.month, now.day, 6);
    if (!six.isAfter(now)) six = six.add(const Duration(days: 1));
    return six.difference(now);
  }

  Future<void> _start() async {
    final store = context.store;
    final now = DateTime.now().millisecondsSinceEpoch;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Start detox?'),
        content: Text(
          '${_all ? 'Your whole phone (except calls, messages, camera, clock and Settings)' : 'Your ${widget.status.locked.length} locked apps'} will stay closed for ${_label(_pick)}. '
          'Pausing LockFeed won’t work until it ends. Finish it to earn Scroll IQ.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Start'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await store.markDetox(now, _pick.inMilliseconds);
    await widget.status.update(detoxAll: _all, detoxHard: false, detoxUntil: now + _pick.inMilliseconds);
    if (mounted) setState(() {});
  }

  Future<void> _endEarly() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('End detox early?'),
        content: const Text('You’ll miss the Scroll IQ bonus for finishing. You’ve got this, though: it’s your call.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Keep going')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('End it')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await context.store.markDetox(0, 0);
    await widget.status.update(detoxUntil: 0);
    if (mounted) setState(() {});
  }

  String _label(Duration d) => d.inMinutes < 60 ? '${d.inMinutes} min' : fmtMinutes(d.inMinutes);

  @override
  Widget build(BuildContext context) {
    final lf = context.lf;
    final cfg = widget.status.config;
    final active = cfg.inDetox;
    return Scaffold(
      appBar: AppBar(title: const Text('Focus Detox')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          if (active) ...[
            const SizedBox(height: 20),
            Center(child: Icon(Icons.spa_rounded, size: 72, color: lf.warm)),
            const SizedBox(height: 8),
            Center(
              child: Text(
                _clock(cfg.detoxLeft),
                style: TextStyle(fontFamily: kHand, fontSize: 72, color: lf.text, height: 1),
              ),
            ),
            Center(child: Text('left in your detox', style: TextStyle(color: lf.muted))),
            const SizedBox(height: 24),
            Panel(
              child: Text(
                'Locked apps stay closed. Notice the urge, let it pass. Go outside, read, call someone, '
                'or practise in LockFeed. That still counts.',
                style: const TextStyle(height: 1.45),
              ),
            ),
            const SizedBox(height: 20),
            if (!cfg.inUltraLock) OutlinedButton(onPressed: _endEarly, child: const Text('End early')),
          ] else ...[
            Text(
              'Block every locked app for a while. No quiz unlocks, no pausing. Just you and the rest of your day.',
              style: TextStyle(color: lf.muted, height: 1.45),
            ),
            const SectionTitle('How long?'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final o in _options)
                  ChoiceChip(
                    label: Text(o.$1),
                    selected: o.$2 == null ? _pick == _untilSix() || (_pick.inMinutes - _untilSix().inMinutes).abs() < 2 : _pick == o.$2,
                    selectedColor: kYellow,
                    labelStyle: TextStyle(
                      color: (o.$2 == null ? (_pick.inMinutes - _untilSix().inMinutes).abs() < 2 : _pick == o.$2) ? kInk : lf.text,
                      fontWeight: FontWeight.w600,
                    ),
                    onSelected: (_) => setState(() => _pick = o.$2 ?? _untilSix()),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Panel(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: SwitchListTile(
                value: _all,
                onChanged: (v) => setState(() => _all = v),
                title: const Text('Whole phone', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('Block every app except calls, messages, camera, clock and Settings'),
              ),
            ),
            const SizedBox(height: 12),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _point(
                    context,
                    Icons.lock_rounded,
                    _all ? 'Every app except essentials is blocked' : 'All ${widget.status.locked.length} locked apps are blocked',
                  ),
                  _point(context, Icons.emergency_outlined, 'Emergency unlock: 3 hard answers in a row'),
                  _point(context, Icons.trending_up_rounded, 'Finish it: +2 Scroll IQ per hour'),
                ],
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: widget.status.locked.isEmpty && !_all ? null : _start,
              child: Text('Start ${_label(_pick)} detox'),
            ),
            if (widget.status.locked.isEmpty && !_all)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text('Lock at least one app first.', textAlign: TextAlign.center, style: TextStyle(color: lf.muted)),
              ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => openUltraLock(context, widget.status),
              child: const Text('Want no way out? Use Ultra lock'),
            ),
          ],
        ],
      ),
    );
  }

  String _clock(Duration d) {
    final h = d.inHours, m = d.inMinutes % 60, s = d.inSeconds % 60;
    String two(int v) => v.toString().padLeft(2, '0');
    return h > 0 ? '$h:${two(m)}:${two(s)}' : '${two(m)}:${two(s)}';
  }

  Widget _point(BuildContext context, IconData icon, String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            Icon(icon, size: 20, color: context.lf.text),
            const SizedBox(width: 10),
            Expanded(child: Text(text)),
          ],
        ),
      );
}
