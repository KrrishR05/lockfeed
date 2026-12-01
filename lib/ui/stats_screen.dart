import 'dart:math';

import 'package:flutter/material.dart';

import '../app/native.dart';
import '../app/scope.dart';
import '../app/theme.dart';
import '../data/categories.dart';
import '../data/store.dart';
import '../pro/paywall.dart';
import 'brain.dart';
import 'insights_ui.dart';
import 'share_card.dart';
import 'buddy.dart';
import 'widgets.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  /// Bumped when the Stats tab is opened, so it re-reads today's numbers (the tab stays alive in the background).
  static final reload = ValueNotifier<int>(0);

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> with WidgetsBindingObserver {
  bool _more = false;
  Map<String, Map<String, List<int>>> _usage = {};
  Map<String, Map<String, int>> _reels = {};
  List<AppInfo> _apps = [];

  @override
  void initState() {
    super.initState();
    _load();
    StatsScreen.reload.addListener(_load);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    StatsScreen.reload.removeListener(_load);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  Future<void> _load() async {
    final r = await Future.wait([Native.usage(30), Native.installedApps(), Native.reels(30)]);
    if (!mounted) return;
    setState(() {
      _usage = r[0] as Map<String, Map<String, List<int>>>;
      _apps = r[1] as List<AppInfo>;
      _reels = r[2] as Map<String, Map<String, int>>;
    });
  }

  String _label(String pkg) => _apps.firstWhere((a) => a.package == pkg, orElse: () => AppInfo(pkg, pkg.split('.').last)).label;

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final lf = context.lf;
        final pro = store.hasPro;
        final range = pro ? 30 : 7;
        final cats = store.catStats.entries.where((e) => e.value[0] > 0).toList()
          ..sort((a, b) => b.value[0].compareTo(a.value[0]));
        return SafeArea(
          bottom: false,
          child: RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: [
                Row(
                  children: [
                    Expanded(child: Text('Your progress', style: context.tt.headlineMedium)),
                    Pill(pro ? 'Last 30 days' : 'Last 7 days', color: lf.text),
                    IconButton(
                      tooltip: 'Share my week',
                      onPressed: () => openWeekShare(context),
                      icon: const Icon(Icons.ios_share_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // The few things worth reading every day come first; the rest is one tap away.
                _Dashboard(store: store, usage: _usage, reels: _reels, label: _label),
                SectionTitle('What Buddy noticed', action: pro ? null : 'PRO', onAction: pro ? null : () => openPro(context)),
                _ProGate(pro: pro, reason: 'See what Buddy noticed about your habits', child: const InsightsPanel()),
                SectionTitle('Time in locked apps', action: pro ? null : 'PRO', onAction: pro ? null : () => openPro(context)),
                _ProGate(pro: pro, reason: 'Charts and history are Pro', child: _UsageChart(usage: _usage, days: range)),
                const SizedBox(height: 14),
                Panel(
                  flat: true,
                  padding: EdgeInsets.zero,
                  child: Theme(
                    data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      initiallyExpanded: _more,
                      onExpansionChanged: (v) {
                        _more = v;
                      },
                      tilePadding: const EdgeInsets.symmetric(horizontal: 16),
                      childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                      title: const Text('More details', style: TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text('Scroll IQ, Reels, calendar, topics, per app',
                          style: TextStyle(color: lf.muted, fontSize: 12.5)),
                      children: [
                        const SectionTitle('Scroll IQ'),
                        _ProGate(pro: pro, reason: 'Scroll IQ history is Pro', child: _BrainChart(store: store, days: range)),
                        const SizedBox(height: 12),
                        GridView.count(
                          crossAxisCount: 2,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          childAspectRatio: 1.75,
                          children: [
                            StatTile(icon: Icons.task_alt_rounded, value: '${store.correct}', label: 'Correct answers', color: lf.success),
                            StatTile(icon: Icons.percent_rounded, value: '${store.accuracy}%', label: 'Accuracy (${store.answered} answered)'),
                            StatTile(
                              icon: Icons.local_fire_department_rounded,
                              value: '${store.liveStreak}',
                              label: 'Day streak • best ${store.bestStreak}',
                              color: lf.warm,
                            ),
                            StatTile(
                              icon: Icons.self_improvement_rounded,
                              value: fmtMinutes(store.minutesSaved),
                              label: '${store.exits} times you didn’t scroll',
                              color: const Color(0xFF8E4EC6),
                            ),
                          ],
                        ),
                        const SectionTitle('Reels & Shorts'),
                        _ProGate(pro: pro, reason: 'Reels history is Pro', child: _ReelsChart(reels: _reels, days: range)),
                        const SectionTitle('Activity'),
                        _ProGate(pro: pro, reason: 'Your activity calendar is Pro', child: Panel(child: _Calendar(store: store))),
                        if (cats.isNotEmpty) ...[
                          const SectionTitle('By topic'),
                          Panel(
                            child: Column(
                              children: [for (final e in cats) _CatRow(id: e.key, answered: e.value[0], correct: e.value[1])],
                            ),
                          ),
                        ],
                        SectionTitle('Per app', action: pro ? null : 'PRO', onAction: pro ? null : () => openPro(context)),
                        _ProGate(
                          pro: pro,
                          reason: 'Per-app time and opens are Pro',
                          child: _PerApp(usage: _usage, store: store, label: _label),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Time saved is estimated at 10 minutes each time you close a locked app instead of unlocking it. '
                  'Scroll IQ is a game score for motivation, not a real IQ test.',
                  style: TextStyle(color: lf.muted, fontSize: 11.5),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Blurs and locks a section for free users.
/// Everything important for today, visible without scrolling.
class _Dashboard extends StatelessWidget {
  const _Dashboard({required this.store, required this.usage, required this.reels, required this.label});
  final Store store;
  final Map<String, Map<String, List<int>>> usage;
  final Map<String, Map<String, int>> reels;
  final String Function(String) label;

  @override
  Widget build(BuildContext context) {
    final lf = context.lf;
    final today = dayKey(DateTime.now());
    final u = usage[today] ?? const <String, List<int>>{};
    final mins = u.values.fold<int>(0, (a, v) => a + v[0]) ~/ 60000;
    final opens = u.values.fold<int>(0, (a, v) => a + v[1]);
    final reelCount = reels[today]?.values.fold<int>(0, (a, b) => a + b) ?? 0;
    final top = u.entries.isEmpty ? null : u.entries.reduce((a, b) => a.value[0] >= b.value[0] ? a : b);
    final delta = store.brainDelta;
    Widget tile(Widget icon, String value, String caption, {Color? accent}) => Panel(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              icon,
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(value, style: TextStyle(fontFamily: kHand, fontSize: 30, height: 1, color: accent ?? lf.text)),
              ),
              Text(caption, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: lf.muted, fontSize: 11.5)),
            ],
          ),
        );
    return Column(
      children: [
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.0,
          children: [
            tile(Icon(Icons.psychology_rounded, size: 20, color: lf.text), store.brain.round().toString(),
                'Scroll IQ ${delta >= 0 ? '▲' : '▼'} ${delta.abs().toStringAsFixed(1)}'),
            tile(LockBuddy(mood: moodForReels(reelCount), size: 24), '≈$reelCount', 'Reels (estimate)'),
            tile(Icon(Icons.hourglass_bottom_rounded, size: 20, color: lf.text), fmtMinutes(mins), 'In locked apps'),
            tile(Icon(Icons.touch_app_rounded, size: 20, color: lf.text), '$opens', 'App opens'),
            tile(Icon(Icons.self_improvement_rounded, size: 20, color: lf.success), fmtMinutes(store.today.exits * 10),
                'Saved today', accent: lf.success),
            tile(Icon(Icons.local_fire_department_rounded, size: 20, color: lf.warm), '${store.liveStreak}', 'Day streak'),
          ],
        ),
        if (top != null) ...[
          const SizedBox(height: 10),
          Panel(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                AppIcon(top.key, size: 32, label: label(top.key)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text('Most used today: ${label(top.key)}',
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
                Text('${fmtMinutes(top.value[0] ~/ 60000)} · ${top.value[1]} ${top.value[1] == 1 ? 'open' : 'opens'}', style: TextStyle(color: lf.muted, fontSize: 12.5)),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _ReelsChart extends StatelessWidget {
  const _ReelsChart({required this.reels, required this.days});
  final Map<String, Map<String, int>> reels;
  final int days;

  @override
  Widget build(BuildContext context) {
    final lf = context.lf;
    final now = DateTime.now();
    final keys = [for (var i = days - 1; i >= 0; i--) dayKey(now.subtract(Duration(days: i)))];
    int count(String k, String pkg) => reels[k]?[pkg] ?? 0;
    final ig = keys.map((k) => count(k, 'com.instagram.android')).toList();
    final yt = keys.map((k) => count(k, 'com.google.android.youtube')).toList();
    final totals = [for (var i = 0; i < keys.length; i++) ig[i] + yt[i]];
    final peak = totals.fold<int>(1, max);
    final active = totals.where((t) => t > 0).length;
    final avg = active == 0 ? 0 : totals.fold<int>(0, (a, b) => a + b) ~/ active;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              LockBuddy(mood: moodForReels(avg), size: 40),
              const SizedBox(width: 10),
              Expanded(
                child: Text('About $avg a day', style: TextStyle(fontFamily: kHand, fontSize: 26, color: lf.text)),
              ),
              _legend(context, kYellow, 'Reels'),
              const SizedBox(width: 10),
              _legend(context, lf.text.withValues(alpha: 0.7), 'Shorts'),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 100,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < keys.length; i++)
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: days > 10 ? 1 : 5),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Container(height: 92 * yt[i] / peak, color: lf.text.withValues(alpha: 0.7)),
                          Container(
                            height: 2 + 92 * ig[i] / peak,
                            decoration: const BoxDecoration(
                              color: kYellow,
                              borderRadius: BorderRadius.vertical(bottom: Radius.circular(3)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text('Estimated from swipes to a new video in Instagram and YouTube.', style: TextStyle(color: lf.muted, fontSize: 10.5)),
        ],
      ),
    );
  }

  Widget _legend(BuildContext context, Color c, String t) => Row(
        children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(3))),
          const SizedBox(width: 4),
          Text(t, style: TextStyle(fontSize: 11.5, color: context.lf.muted)),
        ],
      );
}

/// Pro-only section: shows the content for Pro, a blurred preview for free users.
class _ProGate extends StatelessWidget {
  const _ProGate({required this.pro, required this.reason, required this.child});
  final bool pro;
  final String reason;
  final Widget child;

  @override
  Widget build(BuildContext context) => pro ? child : ProLocked(reason: reason, child: child);
}

class _BrainChart extends StatelessWidget {
  const _BrainChart({required this.store, required this.days});
  final Store store;
  final int days;

  @override
  Widget build(BuildContext context) {
    final lf = context.lf;
    final now = DateTime.now();
    final pts = [for (var i = days - 1; i >= 0; i--) store.brainHist[dayKey(now.subtract(Duration(days: i)))]];
    final known = pts.whereType<int>().toList();
    final best = known.isEmpty ? store.brain10 : known.reduce(max);
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(store.brain.round().toString(), style: TextStyle(fontFamily: kHand, fontSize: 48, height: 1, color: lf.text)),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text('Scroll IQ', style: TextStyle(color: lf.muted, fontWeight: FontWeight.w600)),
              ),
              const Spacer(),
              Text('Best ${(best / 10).round()}', style: TextStyle(color: lf.muted, fontSize: 12.5)),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(height: 90, width: double.infinity, child: CustomPaint(painter: Sparkline(pts, lf.text, lf.highlighter))),
        ],
      ),
    );
  }
}

class _UsageChart extends StatelessWidget {
  const _UsageChart({required this.usage, required this.days});
  final Map<String, Map<String, List<int>>> usage;
  final int days;

  @override
  Widget build(BuildContext context) {
    final lf = context.lf;
    final now = DateTime.now();
    final keys = [for (var i = days - 1; i >= 0; i--) dayKey(now.subtract(Duration(days: i)))];
    int mins(String k) => (usage[k]?.values.fold<int>(0, (a, v) => a + v[0]) ?? 0) ~/ 60000;
    int opens(String k) => usage[k]?.values.fold<int>(0, (a, v) => a + v[1]) ?? 0;
    final values = keys.map(mins).toList();
    final total = values.fold<int>(0, (a, b) => a + b);
    final totalOpens = keys.map(opens).fold<int>(0, (a, b) => a + b);
    final active = values.where((v) => v > 0).length;
    final avg = active == 0 ? 0 : total ~/ active;
    final peak = values.fold<int>(1, max);
    final videos = total * 60 ~/ kSecondsPerShortVideo;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _num(context, fmtMinutes(avg), 'avg / day'),
              _num(context, '$totalOpens', 'opens'),
              _num(context, '≈ $videos', 'short videos*'),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 110,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < values.length; i++)
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: days > 10 ? 1 : 5),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: values[i] / peak),
                        duration: Duration(milliseconds: 350 + i * 15),
                        curve: Curves.easeOutCubic,
                        builder: (context, v, _) => Container(
                          height: 4 + 100 * v,
                          decoration: BoxDecoration(
                            color: i == values.length - 1 ? kYellow : lf.text.withValues(alpha: 0.75),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Text(days == 7 ? 'Last 7 days' : 'Last 30 days', style: TextStyle(color: lf.muted, fontSize: 11.5)),
              const Spacer(),
              Text('Today', style: TextStyle(color: lf.muted, fontSize: 11.5)),
            ],
          ),
          const SizedBox(height: 6),
          Text('*Estimate at ~$kSecondsPerShortVideo s per video, from time in the app. All on your phone.',
              style: TextStyle(color: lf.muted, fontSize: 10.5)),
        ],
      ),
    );
  }

  Widget _num(BuildContext context, String v, String label) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(v, style: TextStyle(fontFamily: kHand, fontSize: 30, height: 1, color: context.lf.text)),
            Text(label, style: TextStyle(color: context.lf.muted, fontSize: 11.5)),
          ],
        ),
      );
}

/// Five weeks of learning activity, GitHub-style.
class _Calendar extends StatelessWidget {
  const _Calendar({required this.store});
  final Store store;

  @override
  Widget build(BuildContext context) {
    final lf = context.lf;
    final today = DateTime.now();
    // Monday four weeks before this week's Monday.
    final monday = DateTime(today.year, today.month, today.day).subtract(Duration(days: today.weekday - 1));
    final first = monday.subtract(const Duration(days: 28));
    final cells = List.generate(35, (i) => first.add(Duration(days: i)));
    Color shade(int c) {
      if (c == 0) return lf.border.withValues(alpha: 0.6);
      if (c < 3) return kYellow.withValues(alpha: 0.4);
      if (c < 8) return kYellow.withValues(alpha: 0.75);
      return kYellow;
    }

    return Column(
      children: [
        Row(
          children: [
            for (final d in const ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
              Expanded(child: Center(child: Text(d, style: TextStyle(color: lf.muted, fontSize: 11)))),
          ],
        ),
        const SizedBox(height: 6),
        for (var w = 0; w < 5; w++)
          Row(
            children: [
              for (var d = 0; d < 7; d++)
                Expanded(
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: Builder(builder: (context) {
                      final day = cells[w * 7 + d];
                      final future = day.isAfter(today);
                      final c = store.days[dayKey(day)]?.correct ?? 0;
                      return Container(
                        margin: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: future ? Colors.transparent : shade(c),
                          borderRadius: BorderRadius.circular(5),
                          border: dayKey(day) == dayKey(today) ? Border.all(color: lf.ink, width: 1.6) : null,
                        ),
                      );
                    }),
                  ),
                ),
            ],
          ),
        const SizedBox(height: 4),
        Text('Each square is a day; brighter = more right answers.', style: TextStyle(color: lf.muted, fontSize: 11)),
      ],
    );
  }
}

class _PerApp extends StatelessWidget {
  const _PerApp({required this.usage, required this.store, required this.label});
  final Map<String, Map<String, List<int>>> usage;
  final Store store;
  final String Function(String) label;

  @override
  Widget build(BuildContext context) {
    final lf = context.lf;
    final totals = <String, List<int>>{};
    for (final d in usage.values) {
      d.forEach((pkg, v) {
        final t = totals.putIfAbsent(pkg, () => [0, 0]);
        t[0] += v[0];
        t[1] += v[1];
      });
    }
    final list = totals.entries.toList()..sort((a, b) => b.value[0].compareTo(a.value[0]));
    if (list.isEmpty) {
      return Panel(child: Text('Open a locked app and its time will show up here.', style: TextStyle(color: lf.muted)));
    }
    final peak = list.first.value[0].clamp(1, 1 << 40);
    return Panel(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        children: [
          for (final e in list.take(8))
            ListTile(
              leading: AppIcon(e.key, size: 36, label: label(e.key)),
              title: Text(label(e.key), maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(value: e.value[0] / peak, minHeight: 6, color: kYellow, backgroundColor: lf.border),
                ),
              ),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(fmtMinutes(e.value[0] ~/ 60000), style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text('${e.value[1]} opens • ${store.appStats[e.key]?.exits ?? 0} skipped',
                      style: TextStyle(color: lf.muted, fontSize: 11)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
class _CatRow extends StatelessWidget {
  const _CatRow({required this.id, required this.answered, required this.correct});
  final String id;
  final int answered, correct;

  @override
  Widget build(BuildContext context) {
    final c = categoryById(id);
    final pct = answered == 0 ? 0.0 : correct / answered;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          CategoryBadge(c, size: 32),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5))),
                    Text('$correct/$answered', style: TextStyle(color: context.lf.muted, fontSize: 12.5)),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(value: pct, minHeight: 6, backgroundColor: context.lf.border, color: c.color),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
