import 'package:flutter/material.dart';

import '../app/native.dart';
import '../app/scope.dart';
import '../app/theme.dart';
import '../data/insights.dart';
import '../data/store.dart';
import '../pro/paywall.dart';
import 'buddy.dart';
import 'widgets.dart';

/// Gathers what LockFeed recorded and turns it into insights.
Future<List<Insight>> loadInsights(Store store) async {
  final r = await Future.wait([Native.reels(30), Native.hours('reels', 14), Native.hours('usage', 14)]);
  final reels = r[0] as Map<String, Map<String, int>>;
  final reelH = r[1] as Map<String, List<int>>;
  final useH = r[2] as Map<String, List<int>>;
  List<int> sumHours(Map<String, List<int>> m) {
    final out = List<int>.filled(24, 0);
    for (final day in m.values) {
      for (var h = 0; h < 24 && h < day.length; h++) {
        out[h] += day[h];
      }
    }
    return out;
  }

  return buildInsights(InsightData(
    reelsByDay: {for (final e in reels.entries) e.key: e.value.values.fold(0, (a, b) => a + b)},
    reelHours: sumHours(reelH),
    usageHours: sumHours(useH),
    correctByDay: {for (final e in store.days.entries) e.key: e.value.correct},
    exits: store.exits,
  ));
}

class _InsightTile extends StatelessWidget {
  const _InsightTile(this.insight);
  final Insight insight;

  @override
  Widget build(BuildContext context) {
    final lf = context.lf;
    final c = insight.good ? lf.success : lf.text;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: insight.good ? lf.successSoft : lf.accentSoft,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(insight.icon, color: c, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(insight.title, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, height: 1.25)),
              const SizedBox(height: 3),
              Text(insight.body, style: TextStyle(color: lf.muted, fontSize: 13, height: 1.4)),
            ],
          ),
        ),
      ],
    );
  }
}

/// Home: one insight, different every day.
class InsightCard extends StatefulWidget {
  const InsightCard({super.key, required this.onMore});
  final VoidCallback onMore;

  @override
  State<InsightCard> createState() => _InsightCardState();
}

class _InsightCardState extends State<InsightCard> {
  List<Insight>? _all;
  late final Store _store = context.store;

  @override
  void initState() {
    super.initState();
    _load();
    _store.addListener(_load);
  }

  @override
  void dispose() {
    _store.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final all = await loadInsights(_store);
    if (mounted) setState(() => _all = all);
  }

  @override
  Widget build(BuildContext context) {
    final all = _all;
    if (all == null) return const SizedBox.shrink();
    final today = insightOfTheDay(all, DateTime.now());
    if (today == null) {
      return Panel(
        flat: true,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            const LockBuddy(mood: BuddyMood.happy, size: 36),
            const SizedBox(width: 12),
            Expanded(
              child: Text('Use LockFeed for a few days and Buddy will start telling you what it notices.',
                  style: TextStyle(color: context.lf.muted, fontSize: 13, height: 1.35)),
            ),
          ],
        ),
      );
    }
    return Panel(
      onTap: widget.onMore,
      padding: const EdgeInsets.fromLTRB(14, 14, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Buddy noticed', style: TextStyle(color: context.lf.muted, fontSize: 12, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          _InsightTile(today),
          if (all.length > 1)
            Align(
              alignment: Alignment.centerRight,
              child: Text('${all.length - 1} more in Stats', style: TextStyle(color: context.cs.primary, fontSize: 12.5, fontWeight: FontWeight.w600)),
            ),
        ],
      ),
    );
  }
}

/// Stats: everything Buddy has noticed. Free shows one; Pro shows all of them.
class InsightsPanel extends StatefulWidget {
  const InsightsPanel({super.key});

  @override
  State<InsightsPanel> createState() => _InsightsPanelState();
}

class _InsightsPanelState extends State<InsightsPanel> {
  List<Insight>? _all;
  late final Store _store = context.store;

  bool _showAll = false;

  @override
  void initState() {
    super.initState();
    loadInsights(_store).then((v) {
      if (mounted) setState(() => _all = v);
    });
  }

  @override
  Widget build(BuildContext context) {
    final lf = context.lf;
    final all = _all;
    if (all == null) return const SizedBox(height: 60);
    if (all.isEmpty) {
      return Panel(
        child: Row(
          children: [
            const LockBuddy(mood: BuddyMood.happy, size: 48),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                'Not enough data yet. After about 3 days of use, this is where LockFeed shows your danger hours, '
                'what learning does to your scrolling, and where your year is going.',
                style: TextStyle(color: lf.muted, height: 1.4, fontSize: 13.5),
              ),
            ),
          ],
        ),
      );
    }
    final pro = _store.hasPro;
    final first = insightOfTheDay(all, DateTime.now())!;
    final rest = all.where((i) => i.id != first.id).toList();
    Widget list(List<Insight> items) => Panel(
          child: Column(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0) Divider(color: lf.border, height: 22),
                _InsightTile(items[i]),
              ],
            ],
          ),
        );
    return Column(
      children: [
        list([first]),
        if (rest.isNotEmpty) ...[
          const SizedBox(height: 10),
          pro
              ? Column(
                  children: [
                    list(_showAll ? rest : rest.take(2).toList()),
                    if (rest.length > 2)
                      TextButton(
                        onPressed: () => setState(() => _showAll = !_showAll),
                        child: Text(_showAll ? 'Show fewer' : 'Show all ${rest.length + 1} insights'),
                      ),
                  ],
                )
              : ProLocked(
                  reason: 'See every insight about your habits',
                  label: '${rest.length} more insight${rest.length == 1 ? '' : 's'}',
                  child: list(rest),
                ),
        ],
        const SizedBox(height: 8),
        Text(
          'Based on what LockFeed counted on this phone. Reel time is an estimate of $kSecondsPerReel seconds a video. '
          'These are patterns, not medical advice.',
          style: TextStyle(color: lf.muted, fontSize: 10.5),
        ),
      ],
    );
  }
}
