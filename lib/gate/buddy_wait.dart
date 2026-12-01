import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../ui/buddy.dart';

/// "Hang in there" screen for when an app is closed for a while (Ultra lock, Detox, daily limit):
/// Buddy bobs inside a ring that ticks down every second, and cheers you on with a new line every few
/// seconds. Tap Buddy for another line.
class BuddyWait extends StatefulWidget {
  const BuddyWait({
    super.key,
    required this.until,
    required this.start,
    required this.title,
    required this.subtitle,
    required this.actions,
    this.kid = false,
  });

  final DateTime until;
  final DateTime start;
  final String title;
  final String subtitle;
  final List<Widget> actions;
  final bool kid;

  @override
  State<BuddyWait> createState() => _BuddyWaitState();
}

class _BuddyWaitState extends State<BuddyWait> with TickerProviderStateMixin {
  static const _paper = Color(0xFFF3ECD8);
  static const _muted = Color(0xFFB0A68E);

  static const _lines = [
    'Stay strong. You can do it!',
    'Just a little longer. You can do it!',
    'Cravings pass in about 90 seconds. Hold on with me.',
    'Future you is already proud.',
    'Drink a glass of water. The craving will pass.',
    'Every minute here is a win.',
    'You’re stronger than the scroll.',
    'Stand up, stretch, look out of the window.',
    'Breathe with me: in for 4, out for 6.',
    'Phone down. Something real is waiting.',
    'The feed will be there. Your time won’t.',
    'Do one small task. I’ll keep the clock.',
    'Champions are built in moments like this.',
    'Your thumb wants more. Your brain says no.',
    'Notice the urge. Let it pass. That’s the workout.',
  ];

  static const _kidLines = [
    'You’re doing great!',
    'Let’s play something outside!',
    'Draw a picture for me?',
    'Jump 10 times. Ready, go!',
    'Read a story with someone?',
    'Let’s go play outside!',
  ];

  final _r = Random();
  late final AnimationController _bob =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat(reverse: true);
  late final AnimationController _hop = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
  Timer? _tick;
  int _seconds = 0;
  String _line = '';

  List<String> get _pool => widget.kid ? _kidLines : _lines;

  /// A random line that isn't the one on screen.
  String _pick() {
    final pool = _pool;
    String l;
    do {
      l = pool[_r.nextInt(pool.length)];
    } while (pool.length > 1 && l == _line);
    return l;
  }

  @override
  void initState() {
    super.initState();
    _line = _pick();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _seconds++;
        if (_seconds % 7 == 0) _line = _pick();
      });
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    _bob.dispose();
    _hop.dispose();
    super.dispose();
  }

  void _poke() {
    _hop.forward(from: 0);
    setState(() => _line = _pick());
  }

  String _clock(Duration d) {
    if (d.isNegative) d = Duration.zero;
    final h = d.inHours, m = d.inMinutes % 60, s = d.inSeconds % 60;
    String two(int v) => v.toString().padLeft(2, '0');
    return h > 0 ? '$h:${two(m)}:${two(s)}' : '${two(m)}:${two(s)}';
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final left = widget.until.difference(now);
    final total = widget.until.difference(widget.start).inMilliseconds;
    final frac = total <= 0 ? 0.0 : (left.inMilliseconds / total).clamp(0.0, 1.0);
    final ring = min(MediaQuery.of(context).size.width * 0.62, 260.0);
    return Container(
      color: const Color(0xFF15130E),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 26),
          child: Column(
            children: [
              const Spacer(),
              Text(widget.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontFamily: kHand, fontSize: 36, color: _paper, height: 1.1)),
              const SizedBox(height: 4),
              Text(widget.subtitle, textAlign: TextAlign.center, style: const TextStyle(color: _muted, fontSize: 14.5)),
              const SizedBox(height: 22),
              // The speech bubble, with a new line every few seconds.
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 350),
                transitionBuilder: (c, a) => FadeTransition(
                  opacity: a,
                  child: ScaleTransition(scale: Tween(begin: 0.92, end: 1.0).animate(a), child: c),
                ),
                child: Container(
                  key: ValueKey(_line),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF9E6),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: kYellow, width: 2),
                  ),
                  child: Text(_line,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Color(0xFF1D1B17), fontWeight: FontWeight.w700, fontSize: 15.5, height: 1.3)),
                ),
              ),
              const SizedBox(height: 14),
              GestureDetector(
                onTap: _poke,
                child: SizedBox(
                  width: ring,
                  height: ring,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      TweenAnimationBuilder<double>(
                        tween: Tween(end: frac),
                        duration: const Duration(milliseconds: 900),
                        builder: (_, v, _) => CustomPaint(size: Size.square(ring), painter: _Ring(v, _seconds.isEven)),
                      ),
                      AnimatedBuilder(
                        animation: Listenable.merge([_bob, _hop]),
                        builder: (_, child) {
                          final bob = (Curves.easeInOut.transform(_bob.value) - 0.5) * 10;
                          final hop = -sin(_hop.value * pi) * 22;
                          final tilt = sin(_bob.value * pi * 2) * 0.05;
                          return Transform.translate(
                            offset: Offset(0, bob + hop - ring * 0.12),
                            child: Transform.rotate(angle: tilt, child: child),
                          );
                        },
                        child: LockBuddy(
                          mood: widget.kid ? BuddyMood.happy : BuddyMood.proud,
                          size: ring * 0.38,
                          rim: const Color(0xFFF3ECD8),
                        ),
                      ),
                      Positioned(
                        bottom: ring * 0.17,
                        child: Column(
                          children: [
                            Text(_clock(left),
                                style: const TextStyle(
                                    fontFamily: kHand, fontSize: 40, color: _paper, height: 1, fontFeatures: [FontFeature.tabularFigures()])),
                            const Text('to go', style: TextStyle(color: _muted, fontSize: 12.5)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(flex: 2),
              ...widget.actions,
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}

/// Track plus a yellow arc for the time still to go, with a dot at its tip that pulses each second.
class _Ring extends CustomPainter {
  _Ring(this.frac, this.pulse);
  final double frac;
  final bool pulse;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 10;
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..color = const Color(0xFF2C2820);
    canvas.drawCircle(c, r, track);
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round
      ..color = kYellow;
    final sweep = 2 * pi * frac;
    canvas.drawArc(Rect.fromCircle(center: c, radius: r), -pi / 2, sweep, false, arc);
    if (frac > 0) {
      final a = -pi / 2 + sweep;
      final tip = c + Offset(cos(a), sin(a)) * r;
      canvas.drawCircle(tip, pulse ? 9 : 7, Paint()..color = const Color(0xFFFFF3C4));
    }
  }

  @override
  bool shouldRepaint(_Ring old) => old.frac != frac || old.pulse != pulse;
}

/// "6:30 PM" today, "tomorrow 6:30 AM", or "Mon 3 Dec, 6:30 PM" further out.
String lockEndText(BuildContext context, DateTime t) {
  final now = DateTime.now();
  final time = TimeOfDay.fromDateTime(t).format(context);
  final days = DateTime(t.year, t.month, t.day).difference(DateTime(now.year, now.month, now.day)).inDays;
  if (days <= 0) return time;
  if (days == 1) return 'tomorrow $time';
  const wd = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const mo = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${wd[t.weekday - 1]} ${t.day} ${mo[t.month - 1]}, $time';
}
