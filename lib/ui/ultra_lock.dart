import 'dart:async';

import 'package:flutter/material.dart';

import '../app/scope.dart';
import '../app/theme.dart';
import '../pro/paywall.dart';
import 'home.dart';
import 'widgets.dart';

Future<void> openUltraLock(BuildContext context, ProtectionStatus status) async {
  if (!requirePro(context, 'Ultra lock is a Pro mode')) return;
  await Navigator.of(context).push(MaterialPageRoute(builder: (_) => _UltraLockScreen(status: status)));
}

/// Ultra lock (Pro): pick an end time and the locked apps stay closed until then. There is no way out:
/// no quiz, no emergency unlock, no "End early", and Android Settings and uninstall screens are blocked too
/// (so it can't be switched off). Calls, messages and the camera keep working.
class _UltraLockScreen extends StatefulWidget {
  const _UltraLockScreen({required this.status});
  final ProtectionStatus status;

  @override
  State<_UltraLockScreen> createState() => _UltraLockScreenState();
}

class _UltraLockScreenState extends State<_UltraLockScreen> {
  static const _max = Duration(hours: 12);
  late DateTime _end = DateTime.now().add(const Duration(hours: 1));
  bool _all = false;
  Timer? _tick;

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

  Duration get _length => _end.difference(DateTime.now());

  void _quick(Duration d) => setState(() => _end = DateTime.now().add(d));

  Future<void> _pickTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_end),
      helpText: 'Lock until',
    );
    if (t == null || !mounted) return;
    final now = DateTime.now();
    var end = DateTime(now.year, now.month, now.day, t.hour, t.minute);
    if (!end.isAfter(now)) end = end.add(const Duration(days: 1));
    if (end.difference(now) > _max) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ultra lock can be up to 12 hours.')));
      return;
    }
    setState(() => _end = end);
  }

  String _fmt(Duration d) {
    final m = d.inMinutes + (d.inSeconds % 60 > 0 ? 1 : 0);
    if (m < 60) return '$m min';
    return m % 60 == 0 ? '${m ~/ 60} h' : '${m ~/ 60} h ${m % 60} min';
  }

  Future<void> _start() async {
    final len = _length;
    if (len.inMinutes < 5) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pick at least 5 minutes from now.')));
      return;
    }
    final end = TimeOfDay.fromDateTime(_end).format(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Start Ultra lock?'),
        content: Text(
          '${_all ? 'Every app except calls, messages, camera and clock' : 'Your ${widget.status.locked.length} locked apps'} '
          'stay closed until $end (${_fmt(len)}).\n\n'
          'There is no way out: no quiz, no emergency unlock, no ending early, not even with the parent PIN. '
          'Android Settings and uninstalling are blocked too until it ends.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Lock it'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    final until = _end.millisecondsSinceEpoch;
    await context.store.markDetox(now, until - now);
    await widget.status.update(detoxAll: _all, detoxHard: true, detoxUntil: until);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final lf = context.lf;
    final cfg = widget.status.config;
    final active = cfg.inUltraLock;
    return Scaffold(
      appBar: AppBar(title: const Text('Ultra lock')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: active ? _active(context, cfg.detoxLeft, cfg.detoxUntil) : _setup(context, lf),
      ),
    );
  }

  List<Widget> _active(BuildContext context, Duration left, int until) {
    final lf = context.lf;
    final end = TimeOfDay.fromDateTime(DateTime.fromMillisecondsSinceEpoch(until)).format(context);
    final h = left.inHours, m = left.inMinutes % 60, s = left.inSeconds % 60;
    String two(int v) => v.toString().padLeft(2, '0');
    return [
      const SizedBox(height: 20),
      Center(child: Icon(Icons.lock_clock_rounded, size: 72, color: lf.warm)),
      const SizedBox(height: 8),
      Center(
        child: Text(h > 0 ? '$h:${two(m)}:${two(s)}' : '${two(m)}:${two(s)}',
            style: TextStyle(fontFamily: kHand, fontSize: 72, color: lf.text, height: 1)),
      ),
      Center(child: Text('Locked until $end', style: TextStyle(color: lf.muted))),
      const SizedBox(height: 24),
      const Panel(
        child: Text(
          'No way out, and that’s the point. Practise in LockFeed, go outside, or get the thing done. '
          'It ends by itself.',
          style: TextStyle(height: 1.45),
        ),
      ),
    ];
  }

  List<Widget> _setup(BuildContext context, LF lf) {
    final selected = TimeOfDay.fromDateTime(_end).format(context);
    final quick = const [
      ('30 min', Duration(minutes: 30)),
      ('1 hour', Duration(hours: 1)),
      ('2 hours', Duration(hours: 2)),
      ('3 hours', Duration(hours: 3)),
    ];
    return [
      Text(
        'Pick a time. Until then your locked apps won’t open at all: no quiz, no emergency unlock, no ending early.',
        style: TextStyle(color: lf.muted, height: 1.45),
      ),
      const SectionTitle('Lock until'),
      Panel(
        onTap: _pickTime,
        child: Row(
          children: [
            Icon(Icons.schedule_rounded, color: lf.text),
            const SizedBox(width: 12),
            Expanded(
              child: Text(selected, style: TextStyle(fontFamily: kHand, fontSize: 34, color: lf.text, height: 1.1)),
            ),
            Text('${_fmt(_length)} · Change', style: TextStyle(color: lf.muted, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
      const SizedBox(height: 10),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final q in quick) ActionChip(label: Text(q.$1), onPressed: () => _quick(q.$2)),
        ],
      ),
      const SizedBox(height: 16),
      Panel(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: SwitchListTile(
          value: _all,
          onChanged: (v) => setState(() => _all = v),
          title: const Text('Whole phone', style: TextStyle(fontWeight: FontWeight.w700)),
          subtitle: const Text('Every app except calls, messages, camera and clock'),
        ),
      ),
      const SizedBox(height: 12),
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _point(context, Icons.block_rounded, 'No quiz and no emergency unlock'),
            _point(context, Icons.settings_outlined, 'Android Settings and uninstalling blocked too'),
            _point(context, Icons.call_outlined, 'Calls, messages and camera still work'),
            _point(context, Icons.trending_up_rounded, 'Finish it: +2 Scroll IQ per hour'),
          ],
        ),
      ),
      const SizedBox(height: 20),
      FilledButton(
        onPressed: widget.status.locked.isEmpty && !_all ? null : _start,
        child: Text('Lock until $selected'),
      ),
      if (widget.status.locked.isEmpty && !_all)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text('Lock at least one app first.', textAlign: TextAlign.center, style: TextStyle(color: lf.muted)),
        ),
    ];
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
