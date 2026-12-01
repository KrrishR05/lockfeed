import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../app/native.dart';
import '../app/theme.dart';
import '../data/store.dart';
import 'buddy.dart';
import 'widgets.dart';

/// Average length of one short video, used only for the clearly-labelled estimate.
const kSecondsPerShortVideo = 22;

String fmtMinutes(int minutes) => minutes < 60 ? '${minutes}m' : '${minutes ~/ 60}h ${minutes % 60}m';

/// Scroll IQ + streak on one card. Scroll IQ is a game score, not an IQ measure.
class BrainScoreCard extends StatelessWidget {
  const BrainScoreCard({super.key, required this.store, this.onTap});
  final Store store;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final lf = context.lf;
    final delta = store.brainDelta;
    final up = delta >= 0;
    final now = DateTime.now();
    final points = [
      for (var i = 6; i >= 0; i--) store.brainHist[dayKey(now.subtract(Duration(days: i)))],
    ];
    return Panel(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Icon(Icons.psychology_rounded, size: 18, color: lf.text),
                      const SizedBox(width: 4),
                      Text('Scroll IQ', style: TextStyle(color: lf.muted, fontSize: 12.5, fontWeight: FontWeight.w600)),
                    ]),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(store.brain.round().toString(),
                            style: TextStyle(fontFamily: kHand, fontSize: 54, height: 1.0, color: lf.text)),
                        const SizedBox(width: 8),
                        if (delta.abs() >= 0.1)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: up ? lf.successSoft : lf.dangerSoft,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${up ? '▲' : '▼'} ${delta.abs().toStringAsFixed(1)}',
                              style: TextStyle(color: up ? lf.success : lf.danger, fontWeight: FontWeight.w700, fontSize: 12.5),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(width: 110, height: 46, child: CustomPaint(painter: Sparkline(points, lf.text, lf.highlighter))),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Text('Up when you learn or skip scrolling. For fun, not an IQ test.',
                  style: TextStyle(color: lf.muted, fontSize: 11)),
            ],
          ),
          const SizedBox(height: 10),
          Divider(color: lf.border),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.local_fire_department_rounded, color: lf.warm, size: 24),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  store.liveStreak == 0 ? 'Start a streak today' : '${store.liveStreak}-day learning streak',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              for (var i = 6; i >= 0; i--)
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: (store.days[dayKey(now.subtract(Duration(days: i)))]?.correct ?? 0) > 0 ? lf.warm : lf.border,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Tiny line chart; nulls (days without data) are skipped.
class Sparkline extends CustomPainter {
  Sparkline(this.values, this.color, this.fill);
  final List<int?> values;
  final Color color, fill;

  @override
  void paint(Canvas canvas, Size size) {
    final pts = <Offset>[];
    final known = values.whereType<int>().toList();
    if (known.length < 2) {
      final p = Paint()
        ..color = color.withValues(alpha: 0.25)
        ..strokeWidth = 2;
      canvas.drawLine(Offset(0, size.height * 0.7), Offset(size.width, size.height * 0.7), p);
      return;
    }
    final lo = known.reduce(min) - 5, hi = known.reduce(max) + 5;
    for (var i = 0; i < values.length; i++) {
      final v = values[i];
      if (v == null) continue;
      final x = size.width * i / (values.length - 1);
      final y = size.height - (v - lo) / (hi - lo) * size.height;
      pts.add(Offset(x, y));
    }
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (final p in pts.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    final area = Path.from(path)
      ..lineTo(pts.last.dx, size.height)
      ..lineTo(pts.first.dx, size.height)
      ..close();
    canvas.drawPath(area, Paint()..color = fill.withValues(alpha: 0.35));
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
    canvas.drawCircle(pts.last, 4, Paint()..color = color);
  }

  @override
  bool shouldRepaint(Sparkline old) => true;
}

/// Shown on Home while a detox is running.
class DetoxBanner extends StatefulWidget {
  const DetoxBanner({super.key, required this.config, required this.onTap});
  final LockConfig config;
  final VoidCallback onTap;

  @override
  State<DetoxBanner> createState() => _DetoxBannerState();
}

class _DetoxBannerState extends State<DetoxBanner> {
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 30), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left = widget.config.detoxLeft;
    return Panel(
      onTap: widget.onTap,
      color: const Color(0xFF2A261F),
      child: Row(
        children: [
          const Icon(Icons.spa_rounded, color: kYellow, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Focus detox on', style: TextStyle(color: Color(0xFFF3ECD8), fontWeight: FontWeight.w700)),
                Text('${fmtMinutes(left.inMinutes + 1)} left. Locked apps stay closed.',
                    style: const TextStyle(color: Color(0xFFB0A68E), fontSize: 12.5)),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: Color(0xFFB0A68E)),
        ],
      ),
    );
  }
}

/// Today's habits gathered once for Home and Stats.
class TodayHabits {
  const TodayHabits({this.reels = 0, this.reelsWeek = const [], this.minutes = 0, this.opens = 0});
  final int reels, minutes, opens;
  final List<int> reelsWeek;

  static Future<TodayHabits> load() async {
    final r = await Future.wait([Native.reels(7), Native.usage(1)]);
    final reels = r[0] as Map<String, Map<String, int>>;
    final usage = r[1] as Map<String, Map<String, List<int>>>;
    final week = reels.values.map((d) => d.values.fold<int>(0, (a, b) => a + b)).toList();
    final today = usage.isEmpty ? const <String, List<int>>{} : usage.values.last;
    return TodayHabits(
      reels: week.isEmpty ? 0 : week.last,
      reelsWeek: week,
      minutes: today.values.fold<int>(0, (a, v) => a + v[0]) ~/ 60000,
      opens: today.values.fold<int>(0, (a, v) => a + v[1]),
    );
  }
}

/// Home's one-glance summary: Buddy, reels, time in locked apps, Scroll IQ and streak.
class TodayCard extends StatefulWidget {
  const TodayCard({super.key, required this.store, required this.reelsOn, this.onTap, this.onTurnOnReels});
  final Store store;
  final bool reelsOn;
  final VoidCallback? onTap;
  final VoidCallback? onTurnOnReels;

  @override
  State<TodayCard> createState() => _TodayCardState();
}

class _TodayCardState extends State<TodayCard> {
  TodayHabits _h = const TodayHabits();

  /// Minutes in Instagram/YouTube today (Buddy's number; honest time instead of a guessed reel count).
  int _scroll = 0;

  @override
  void initState() {
    super.initState();
    _load();
    widget.store.addListener(_load);
  }

  @override
  void dispose() {
    widget.store.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final h = await TodayHabits.load();
    final scroll = await Native.scrollMinutesToday();
    if (mounted) {
      setState(() {
        _h = h;
        _scroll = scroll;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final lf = context.lf;
    final store = widget.store;
    // About 4 short videos a minute: keeps Buddy's moods on the same scale as before.
    final mood = moodForReels(_scroll * 4);
    final delta = store.brainDelta;
    final up = delta >= 0;
    final streak = store.liveStreak;
    final showReels = widget.reelsOn;
    return Panel(
      onTap: widget.onTap,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              LockBuddy(mood: showReels ? mood : BuddyMood.happy, size: 72),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Today', style: TextStyle(color: lf.muted, fontSize: 13, fontWeight: FontWeight.w600)),
                    Text(
                      showReels ? '${fmtMinutes(_scroll)} scrolling' : fmtMinutes(_h.minutes),
                      style: TextStyle(fontFamily: kHand, fontSize: 42, height: 1.05, color: lf.text),
                    ),
                    Text(
                      showReels ? '${fmtMinutes(_h.minutes)} in all locked apps · ${buddyLine(mood)}' : 'in locked apps today',
                      style: TextStyle(color: lf.muted, fontSize: 12.5, height: 1.3),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (!widget.reelsOn && widget.onTurnOnReels != null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(onPressed: widget.onTurnOnReels, child: const Text('Track my scroll time')),
            ),
          const SizedBox(height: 12),
          Divider(color: lf.border, height: 1),
          const SizedBox(height: 12),
          Row(
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => showDialog<void>(
                  context: context,
                  builder: (c) => AlertDialog(
                    title: const Text('Scroll IQ'),
                    content: const Text(
                      'A game score for motivation, not a real IQ. It rises when you answer questions and when you close a '
                      'locked app instead of opening it. It dips a little when you miss a question, take a free pass or open locked apps a lot.',
                      style: TextStyle(height: 1.4),
                    ),
                    actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Got it'))],
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.psychology_rounded, size: 22, color: lf.text),
                    const SizedBox(width: 6),
                    Text('Scroll IQ ', style: TextStyle(color: lf.muted, fontWeight: FontWeight.w600)),
                    Text(store.brain.round().toString(), style: TextStyle(fontFamily: kHand, fontSize: 26, height: 1, color: lf.text)),
                    if (delta.abs() >= 0.1) ...[
                      const SizedBox(width: 6),
                      Text('${up ? '▲' : '▼'} ${delta.abs().toStringAsFixed(1)}',
                          style: TextStyle(color: up ? lf.success : lf.danger, fontWeight: FontWeight.w700, fontSize: 12.5)),
                    ],
                  ],
                ),
              ),
              const Spacer(),
              Icon(Icons.local_fire_department_rounded, color: lf.warm, size: 22),
              const SizedBox(width: 4),
              Text(streak == 0 ? 'No streak yet' : '$streak-day streak', style: const TextStyle(fontWeight: FontWeight.w600)),
            ],
          ),
        ],
      ),
    );
  }
}
