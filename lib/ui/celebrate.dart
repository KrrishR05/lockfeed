import 'dart:math';

import 'package:flutter/material.dart';

import 'buddy.dart';

/// A short burst of paper confetti for a right answer. Plays once when it appears (give it a new key to
/// replay). Draws nothing after ~1.4 s and never takes touches.
class ConfettiBurst extends StatefulWidget {
  const ConfettiBurst({super.key, this.count = 46});
  final int count;

  @override
  State<ConfettiBurst> createState() => _ConfettiBurstState();
}

class _ConfettiBurstState extends State<ConfettiBurst> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))
    ..forward();
  late final List<_Bit> _bits;

  static const _colors = [
    Color(0xFFF6C834), // yellow
    Color(0xFF2F8F57), // green
    Color(0xFFD64C8C), // pink
    Color(0xFF4A7FE0), // blue
    Color(0xFFF08A3C), // orange
  ];

  @override
  void initState() {
    super.initState();
    final r = Random();
    _bits = List.generate(widget.count, (i) {
      final angle = -pi / 2 + (r.nextDouble() - 0.5) * pi * 0.95; // mostly upwards, fanned out
      final speed = 0.55 + r.nextDouble() * 0.65;
      return _Bit(
        dx: cos(angle) * speed,
        dy: sin(angle) * speed,
        spin: (r.nextDouble() - 0.5) * 14,
        size: 6 + r.nextDouble() * 7,
        color: _colors[i % _colors.length],
        round: r.nextBool(),
      );
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, _) => CustomPaint(painter: _ConfettiPainter(_bits, _c.value), size: Size.infinite),
        ),
      );
}

class _Bit {
  _Bit({required this.dx, required this.dy, required this.spin, required this.size, required this.color, required this.round});
  final double dx, dy, spin, size;
  final Color color;
  final bool round;
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.bits, this.t);
  final List<_Bit> bits;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    if (t >= 1) return;
    // Burst from the lower middle of the screen, then gravity pulls the bits down.
    final origin = Offset(size.width / 2, size.height * 0.62);
    final reach = size.height * 0.75;
    final fade = t < 0.7 ? 1.0 : (1 - (t - 0.7) / 0.3);
    final p = Paint();
    for (final b in bits) {
      final x = origin.dx + b.dx * reach * t;
      final y = origin.dy + b.dy * reach * t + 0.9 * reach * t * t;
      p.color = b.color.withValues(alpha: fade.clamp(0, 1));
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(b.spin * t);
      if (b.round) {
        canvas.drawCircle(Offset.zero, b.size / 2.4, p);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: b.size, height: b.size * 0.5), const Radius.circular(1.5)),
          p,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}

/// Buddy hopping for joy: pops in, then bounces a few times.
class HappyBuddy extends StatefulWidget {
  const HappyBuddy({super.key, this.size = 58, this.mood = BuddyMood.proud});
  final double size;
  final BuddyMood mood;

  @override
  State<HappyBuddy> createState() => _HappyBuddyState();
}

class _HappyBuddyState extends State<HappyBuddy> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))
    ..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, child) {
          final t = _c.value;
          final pop = Curves.elasticOut.transform((t * 1.6).clamp(0, 1));
          final hop = -sin(t * pi * 3) * 10 * (1 - t);
          return Transform.translate(
            offset: Offset(0, hop),
            child: Transform.scale(scale: 0.4 + 0.6 * pop, child: child),
          );
        },
        child: LockBuddy(mood: widget.mood, size: widget.size),
      );
}

/// Praise for a right answer: varied so it never feels canned. Plain English, never emoji.
class Cheers {
  Cheers._();
  static final _r = Random();

  static const titles = [
    'Correct!',
    'Boom!',
    'Nailed it!',
    'Big brain!',
    'Perfect!',
    'Well done!',
    'Too good!',
    'Spot on!',
    'Brilliant!',
    'Bang on!',
  ];

  static const lines = [
    'Brain 1, Scroll 0.',
    'Your brain just did a rep.',
    'Sharp. That’s how it’s done.',
    'Learning beats scrolling. Every time.',
    'One more thing you know now.',
    'Top of the class.',
    'That felt good, right? Do it again tomorrow.',
    'Your brain is on fire!',
    'Buddy is doing a happy dance.',
    'Quick and correct. Love it.',
    'You just earned that scroll.',
    'Future you says thanks.',
  ];

  /// Extra hype for answers in a row this session (2+), or a big total today.
  static String? streakLine(int streak) => switch (streak) {
        < 2 => null,
        2 => '2 in a row!',
        3 => '3 in a row. You’re on fire!',
        4 => '4 in a row. Unstoppable!',
        5 => '5 in a row. Legend mode!',
        _ => '$streak in a row. Who even are you?',
      };

  static String title() => titles[_r.nextInt(titles.length)];
  static String line() => lines[_r.nextInt(lines.length)];
}
