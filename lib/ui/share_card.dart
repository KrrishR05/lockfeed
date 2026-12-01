import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:share_plus/share_plus.dart';

import '../app/native.dart';
import '../app/scope.dart';
import '../app/theme.dart';
import '../data/store.dart';
import 'brain.dart' show fmtMinutes;
import 'onboarding.dart' show LogoMark;
import 'settings_screen.dart' show kPlayStoreUrl;

Future<void> openWeekShare(BuildContext context) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => const WeekShareScreen()));

/// The last 7 days, summed up for the share card.
class WeekSummary {
  const WeekSummary({
    required this.correct,
    required this.exits,
    required this.brain,
    required this.brainChange,
    required this.streak,
    required this.dailySolved,
    required this.reels,
    required this.reelsBefore,
    this.exam,
  });

  final int correct, exits, streak, dailySolved, reels, reelsBefore;
  final double brain, brainChange;
  final String? exam;

  int get minutesSaved => exits * 10;

  /// Percent fewer reels than the week before, or null when it isn't fewer.
  int? get reelsDrop {
    if (reelsBefore < 10 || reels >= reelsBefore) return null;
    return ((reelsBefore - reels) * 100 / reelsBefore).round();
  }

  static Future<WeekSummary> load(Store store) async {
    final now = DateTime.now();
    final week = [for (var i = 0; i < 7; i++) dayKey(now.subtract(Duration(days: i)))];
    var correct = 0, exits = 0, daily = 0;
    for (final k in week) {
      correct += store.days[k]?.correct ?? 0;
      exits += store.days[k]?.exits ?? 0;
      if (store.daily[k]?[2] == 1) daily++;
    }
    // Scroll IQ at the end of the day before this week started.
    final start = dayKey(now.subtract(const Duration(days: 7)));
    final before = store.brainHist.keys.where((k) => k.compareTo(start) <= 0).toList()..sort();
    final base = before.isEmpty ? 1000 : store.brainHist[before.last]!;
    final reels = await Native.reels(14);
    int sum(Iterable<String> keys) => keys.fold(0, (a, k) => a + (reels[k]?.values.fold<int>(0, (x, y) => x + y) ?? 0));
    final prev = [for (var i = 7; i < 14; i++) dayKey(now.subtract(Duration(days: i)))];
    final left = store.examDaysLeft;
    final e = store.exam;
    return WeekSummary(
      correct: correct,
      exits: exits,
      brain: store.brain,
      brainChange: (store.brain10 - base) / 10,
      streak: store.liveStreak,
      dailySolved: daily,
      reels: sum(week),
      reelsBefore: sum(prev),
      exam: e != null && left != null && left >= 0
          ? '${store.examName.isNotEmpty ? store.examName : e.name} in $left day${left == 1 ? '' : 's'}'
          : null,
    );
  }
}

class WeekShareScreen extends StatefulWidget {
  const WeekShareScreen({super.key});

  @override
  State<WeekShareScreen> createState() => _WeekShareScreenState();
}

class _WeekShareScreenState extends State<WeekShareScreen> {
  final _key = GlobalKey();
  WeekSummary? _w;
  bool _sharing = false;

  @override
  void initState() {
    super.initState();
    WeekSummary.load(context.store).then((w) {
      if (mounted) setState(() => _w = w);
    });
  }

  Future<void> _share() async {
    setState(() => _sharing = true);
    try {
      final boundary = _key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 1080 / WeekCard.width);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      await SharePlus.instance.share(ShareParams(
        files: [XFile.fromData(data!.buffer.asUint8List(), mimeType: 'image/png', name: 'lockfeed-week.png')],
        text: '${_w != null && _w!.correct > 0 ? 'I answered ${_w!.correct} question${_w!.correct == 1 ? '' : 's'} before opening my apps this week. Your turn:' : 'My week on LockFeed. It asks me a question before Instagram opens.'}\n$kPlayStoreUrl',
      ));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Couldn’t create the image. Try again.')));
      }
    }
    if (mounted) setState(() => _sharing = false);
  }

  @override
  Widget build(BuildContext context) {
    final w = _w;
    return Scaffold(
      appBar: AppBar(title: const Text('Your week')),
      body: w == null
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                    child: FittedBox(
                      child: RepaintBoundary(key: _key, child: WeekCard(w: w, name: context.store.name)),
                    ),
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                    child: FilledButton.icon(
                      onPressed: _sharing ? null : _share,
                      icon: const Icon(Icons.ios_share_rounded),
                      label: const Text('Share to Status or Story'),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

/// A 9:16 card (shared at 1080×1920). Always the light paper look so it matches the brand.
class WeekCard extends StatelessWidget {
  const WeekCard({super.key, required this.w, this.name = ''});
  final WeekSummary w;
  final String name;

  static const width = 360.0, height = 640.0;
  static const _paper = Color(0xFFF6F0E1), _card = Color(0xFFFFFDF7), _muted = Color(0xFF6B6457), _green = Color(0xFF2F8F57);

  @override
  Widget build(BuildContext context) {
    final up = w.brainChange >= 0;
    final drop = w.reelsDrop;
    final stats = <(String, String)>[
      (fmtMinutes(w.minutesSaved), 'not spent scrolling'),
      ('${w.exits}', w.exits == 1 ? 'time I closed an app' : 'times I closed an app instead'),
      ('${w.correct}', 'questions answered right'),
      if (drop != null) ('$drop%', 'fewer reels than last week')
      else if (w.dailySolved > 0) ('${w.dailySolved}/7', 'daily puzzles solved')
      else ('${w.streak}', w.streak == 1 ? 'day learning streak' : 'day learning streak'),
    ];
    return MediaQuery(
      data: const MediaQueryData(textScaler: TextScaler.noScaling),
      child: Container(
        width: width,
        height: height,
        color: _paper,
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 22),
        child: DefaultTextStyle(
          style: const TextStyle(color: kInk, decoration: TextDecoration.none),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const LogoMark(size: 30),
                  const SizedBox(width: 8),
                  const Text('LockFeed', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                  const Spacer(),
                  Text(_range(), style: const TextStyle(color: _muted, fontSize: 12, fontWeight: FontWeight.w600)),
                ],
              ),
              const SizedBox(height: 22),
              Text(name.isEmpty ? 'My week,' : '$name’s week,', style: const TextStyle(fontFamily: kHand, fontSize: 40, height: 1)),
              Stack(
                children: [
                  Positioned(left: 0, right: 40, bottom: 4, height: 16, child: Container(color: kYellow)),
                  Text(w.exits > 0 || w.reelsDrop != null ? 'scrolled less.' : 'learned more.', style: const TextStyle(fontFamily: kHand, fontSize: 40, height: 1.1)),
                ],
              ),
              const SizedBox(height: 18),
              for (final s in stats) ...[
                _row(s.$1, s.$2),
                const SizedBox(height: 10),
              ],
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: kYellow,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: kInk, width: 1.6),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.psychology_rounded, color: kInk, size: 26),
                    const SizedBox(width: 10),
                    const Expanded(child: Text('Scroll IQ', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15))),
                    Text(w.brain.round().toString(), style: const TextStyle(fontFamily: kHand, fontSize: 30, height: 1)),
                    const SizedBox(width: 6),
                    Text('${up ? '▲' : '▼'} ${w.brainChange.abs().toStringAsFixed(1)}',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  ],
                ),
              ),
              if (w.exam != null) ...[
                const SizedBox(height: 10),
                Text(w.exam!, style: const TextStyle(fontFamily: kHand, fontSize: 22, height: 1.1)),
              ],
              const Spacer(),
              const Text('Before Instagram or YouTube opens, LockFeed asks me one quick question.',
                  style: TextStyle(color: _muted, fontSize: 12.5, height: 1.35)),
              const SizedBox(height: 6),
              const Text('Free on Google Play: search "LockFeed"', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(String value, String label) => Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: kInk, width: 1.6),
          boxShadow: const [BoxShadow(color: kInk, offset: Offset(3, 3))],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: 104,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(value,
                    style: TextStyle(fontFamily: kHand, fontSize: 34, height: 1, color: value.endsWith('%') ? _green : kInk)),
              ),
            ),
            Expanded(child: Text(label, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, height: 1.25))),
          ],
        ),
      );

  static String _range() {
    const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final end = DateTime.now();
    final start = end.subtract(const Duration(days: 6));
    String f(DateTime d) => '${d.day} ${m[d.month - 1]}';
    return '${f(start)} – ${f(end)}';
  }
}
