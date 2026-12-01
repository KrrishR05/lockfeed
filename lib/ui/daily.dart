import 'dart:async';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../app/scope.dart';
import '../app/theme.dart';
import '../data/exams.dart';
import '../data/path_puzzle.dart';
import '../quiz/path_view.dart';
import 'settings_screen.dart' show kPlayStoreUrl;
import 'widgets.dart';

Future<void> openDaily(BuildContext context) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => const DailyScreen()));

String _dailyShareText(int number, List<int> r, int streak) {
  final hints = r[1] == 0 ? 'no hints' : '${r[1]} hint${r[1] == 1 ? '' : 's'}';
  return 'LockFeed Daily #$number: solved in ${fmtClock(r[0])} with $hints.'
      '${streak > 1 ? ' $streak days in a row.' : ''}\n'
      'Same puzzle for everyone today. Can you beat me?\n$kPlayStoreUrl';
}

/// Home entry: today's puzzle, or today's result with a share button.
class DailyCard extends StatelessWidget {
  const DailyCard({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final lf = context.lf;
    final now = DateTime.now();
    final n = dailyNumber(now);
    final r = store.dailyToday;
    final weekend = now.weekday >= DateTime.saturday;
    final solved = r != null && r[2] == 1;
    final streak = store.dailyStreak;
    return Panel(
      onTap: r == null ? () => openDaily(context) : null,
      color: r == null ? lf.accentSoft : null,
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: kYellow,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: kInk, width: 1.6),
            ),
            child: Icon(solved ? Icons.check_rounded : Icons.route_rounded, color: kInk),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Daily #$n', style: TextStyle(fontFamily: kHand, fontSize: 24, height: 1, color: lf.text)),
                const SizedBox(height: 3),
                Text(
                  r == null
                      ? 'Same puzzle for everyone · ${weekend ? '6×6' : '5×5'}${streak > 0 ? ' · $streak-day streak' : ''}'
                      : solved
                      ? 'Solved in ${fmtClock(r[0])}${streak > 1 ? ' · $streak days in a row' : ''}'
                      : 'Not today. A new one at midnight.',
                  style: TextStyle(color: lf.muted, fontSize: 12.5),
                ),
              ],
            ),
          ),
          if (r == null)
            FilledButton(
              onPressed: () => openDaily(context),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                minimumSize: const Size(0, 38),
              ),
              child: const Text('Play'),
            )
          else if (solved)
            IconButton(
              tooltip: 'Share result',
              onPressed: () => SharePlus.instance.share(ShareParams(text: _dailyShareText(n, r, streak))),
              icon: const Icon(Icons.ios_share_rounded),
            ),
        ],
      ),
    );
  }
}

class DailyScreen extends StatefulWidget {
  const DailyScreen({super.key});

  @override
  State<DailyScreen> createState() => _DailyScreenState();
}

class _DailyScreenState extends State<DailyScreen> {
  final _day = DateTime.now();
  late final int _number = dailyNumber(_day);
  late final PathPuzzle _puzzle = dailyPuzzle(_day);
  final _clock = Stopwatch();
  Timer? _tick;
  int _hints = 0;
  bool _gaveUp = false;

  @override
  void initState() {
    super.initState();
    if (context.store.dailyToday == null) {
      _clock.start();
      _tick = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  Future<void> _finish(bool solved) async {
    _clock.stop();
    _tick?.cancel();
    if (!solved) setState(() => _gaveUp = true);
    await context.store.recordDaily(seconds: _clock.elapsed.inSeconds, hints: _hints, solved: solved);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final lf = context.lf;
    final r = store.dailyToday;
    final playing = r == null;
    return Scaffold(
      appBar: AppBar(
        title: Text('Daily #$_number', style: const TextStyle(fontFamily: kHand, fontSize: 28)),
        actions: [
          if (playing)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Text(
                  fmtClock(_clock.elapsed.inSeconds),
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, fontFeatures: [FontFeature.tabularFigures()]),
                ),
              ),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          Text(
            playing
                ? 'Draw one line through every square, passing 1 to ${_puzzle.last} in order. Everyone gets this puzzle today.'
                : 'Come back tomorrow for #${_number + 1}.',
            style: TextStyle(color: lf.muted, height: 1.35),
          ),
          const SizedBox(height: 14),
          if (playing || _gaveUp)
            PathPuzzleView(
              puzzle: _puzzle,
              haptics: store.haptics,
              locked: !playing,
              onHint: () => _hints++,
              onResult: _finish,
            ),
          if (r != null) ...[
            if (!_gaveUp) const SizedBox(height: 4),
            _Result(number: _number, result: r, streak: store.dailyStreak),
          ],
        ],
      ),
    );
  }
}

class _Result extends StatelessWidget {
  const _Result({required this.number, required this.result, required this.streak});
  final int number;
  final List<int> result;
  final int streak;

  @override
  Widget build(BuildContext context) {
    final lf = context.lf;
    final solved = result[2] == 1;
    return Panel(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(solved ? 'Solved in ${fmtClock(result[0])}' : 'Here’s the solution.',
              style: TextStyle(fontFamily: kHand, fontSize: 32, height: 1.05, color: lf.text)),
          const SizedBox(height: 6),
          Text(
            solved
                ? '${result[1] == 0 ? 'No hints. Scroll IQ +2.' : '${result[1]} hint${result[1] == 1 ? '' : 's'}. Scroll IQ +1.'}'
                    '${streak > 1 ? '  $streak days in a row.' : ''}'
                : 'Your streak starts again tomorrow. Every puzzle makes the next one easier.',
            style: TextStyle(color: lf.muted, height: 1.35),
          ),
          if (solved) ...[
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: () => SharePlus.instance.share(ShareParams(text: _dailyShareText(number, result, streak))),
              icon: const Icon(Icons.ios_share_rounded),
              label: const Text('Challenge a friend'),
            ),
          ],
          const SizedBox(height: 6),
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Done')),
        ],
      ),
    );
  }
}
