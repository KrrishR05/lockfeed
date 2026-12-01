import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../app/native.dart';
import '../app/theme.dart';
import 'home.dart';
import 'widgets.dart';

/// Pro: a daily time limit per locked app. When it's used up, the app stays locked until tomorrow
/// (the parent PIN adds 15 minutes; without a PIN, 3 hard answers in a row add 10).
Future<void> openLimits(BuildContext context, ProtectionStatus status) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => _LimitsScreen(status: status)));

/// A 1-minute limit exists only in debug builds, to test the lock quickly.
const kLimitChoices = [0, if (kDebugMode) 1, 15, 30, 45, 60, 90, 120, 180];

String limitLabel(int m) => m == 0 ? 'No limit' : (m < 60 ? '$m min' : (m % 60 == 0 ? '${m ~/ 60} h' : '${m ~/ 60} h ${m % 60} min'));

class _LimitsScreen extends StatefulWidget {
  const _LimitsScreen({required this.status});
  final ProtectionStatus status;

  @override
  State<_LimitsScreen> createState() => _LimitsScreenState();
}

class _LimitsScreenState extends State<_LimitsScreen> {
  late final Map<String, int> _limits = Map.of(widget.status.config.limits);
  Map<String, int> _usedMin = {};
  Map<String, String> _labels = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final usage = await Native.usage(1);
    final today = usage.values.isEmpty ? const <String, List<int>>{} : usage.values.last;
    final labels = <String, String>{};
    for (final p in widget.status.locked) {
      labels[p] = await Native.appLabel(p);
    }
    if (!mounted) return;
    setState(() {
      _usedMin = today.map((k, v) => MapEntry(k, v.isEmpty ? 0 : v[0] ~/ 60000));
      _labels = labels;
    });
  }

  Future<void> _pick(String pkg) async {
    final lf = context.lf;
    final cur = _limits[pkg] ?? 0;
    final v = await showModalBottomSheet<int>(
      context: context,
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${_labels[pkg] ?? pkg}: daily limit', style: c.tt.titleMedium),
              const SizedBox(height: 4),
              Text('After this, it stays locked until tomorrow.', style: TextStyle(color: lf.muted)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final m in kLimitChoices)
                    ChoiceChip(
                      label: Text(limitLabel(m)),
                      selected: m == cur,
                      onSelected: (_) => Navigator.pop(c, m),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (v == null) return;
    setState(() => v == 0 ? _limits.remove(pkg) : _limits[pkg] = v);
    await widget.status.update(limits: _limits);
  }

  @override
  Widget build(BuildContext context) {
    final lf = context.lf;
    final apps = widget.status.locked.toList()..sort((a, b) => (_labels[a] ?? a).compareTo(_labels[b] ?? b));
    return Scaffold(
      appBar: AppBar(title: const Text('Daily time limits')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Text(
            'Pick how long each app can be used per day. When the time is up, it stays locked until midnight. '
            'The parent PIN adds 15 minutes. Without a PIN, 3 hard answers in a row add 10.',
            style: TextStyle(color: lf.muted, height: 1.4),
          ),
          const SizedBox(height: 14),
          if (apps.isEmpty)
            Text('Lock an app first, then give it a daily limit.', style: TextStyle(color: lf.muted)),
          for (final p in apps)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Panel(
                onTap: () => _pick(p),
                child: Row(
                  children: [
                    AppIcon(p, size: 40),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_labels[p] ?? p, style: const TextStyle(fontWeight: FontWeight.w700)),
                          Text('${limitLabel(_usedMin[p] ?? 0).replaceAll('No limit', '0 min')} used today',
                              style: TextStyle(color: lf.muted, fontSize: 12.5)),
                        ],
                      ),
                    ),
                    Text(limitLabel(_limits[p] ?? 0),
                        style: TextStyle(fontWeight: FontWeight.w700, color: (_limits[p] ?? 0) > 0 ? lf.text : lf.muted)),
                    const SizedBox(width: 4),
                    Icon(Icons.chevron_right_rounded, color: lf.muted),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
