import 'dart:math';

import 'package:flutter/material.dart';

/// LockFeed's own mascot: a little padlock with a face. Drawn in code (same shapes as the
/// native island pop-up in Overlays.kt), so it's original and scales anywhere.
enum BuddyMood { happy, meh, tired, dizzy, proud, alarmed, fried }

BuddyMood moodForReels(int reels, {bool proud = false}) {
  if (proud) return BuddyMood.proud;
  if (reels <= 15) return BuddyMood.happy;
  if (reels <= 40) return BuddyMood.meh;
  if (reels <= 80) return BuddyMood.tired;
  if (reels <= 150) return BuddyMood.dizzy;
  if (reels <= 400) return BuddyMood.alarmed;
  return BuddyMood.fried;
}

String buddyLine(BuddyMood m) => switch (m) {
      BuddyMood.happy => 'Looking good. Plenty of energy left.',
      BuddyMood.meh => 'Still fun? A short break keeps it that way.',
      BuddyMood.tired => 'Getting sleepy. Yours too?',
      BuddyMood.dizzy => 'That’s a lot of scrolling! Time for a break?',
      BuddyMood.proud => 'Nice break! I’m proud of you.',
      BuddyMood.alarmed => 'That’s hundreds of reels. Please take a break.',
      BuddyMood.fried => 'I’m fried. Let’s put the phone down.',
    };

class LockBuddy extends StatelessWidget {
  const LockBuddy({super.key, this.mood = BuddyMood.happy, this.size = 64, this.rim = BuddyPainter.ink});
  final BuddyMood mood;
  final double size;
  final Color rim;

  @override
  Widget build(BuildContext context) =>
      SizedBox(width: size, height: size, child: CustomPaint(painter: BuddyPainter(mood, rim: rim)));
}

/// The buddy: a chunky yellow padlock with a face, in the same hand-drawn family as the app icon.
/// Same geometry as the native counter bubble (Buddy.draw in Overlays.kt). [rim] lightens the dark
/// outline for dark backgrounds.
class BuddyPainter extends CustomPainter {
  BuddyPainter(this.mood, {this.rim = ink});
  final BuddyMood mood;
  final Color rim;

  static const ink = Color(0xFF1D1B17);
  static const yellow = Color(0xFFF6C834);
  static const _dark = Color(0xFFE2A818);
  static const _light = Color(0xFFFFE682);
  static const _cheek = Color(0xFFF08060);

  Paint _fill(Color c) => Paint()..color = c;
  Paint _line(Color c, double w) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  Path _poly(List<Offset> pts, {bool close = false}) {
    final p = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (final o in pts.skip(1)) {
      p.lineTo(o.dx, o.dy);
    }
    if (close) p.close();
    return p;
  }

  Path _rounded(List<Offset> pts, double rr) {
    final path = Path();
    final n = pts.length;
    for (var i = 0; i < n; i++) {
      final p0 = pts[(i + n - 1) % n], p1 = pts[i], p2 = pts[(i + 1) % n];
      final v1 = p0 - p1, v2 = p2 - p1;
      final k = min(rr, min(v1.distance / 2, v2.distance / 2));
      final a = p1 + v1 / v1.distance * k, b = p1 + v2 / v2.distance * k;
      i == 0 ? path.moveTo(a.dx, a.dy) : path.lineTo(a.dx, a.dy);
      path.quadraticBezierTo(p1.dx, p1.dy, b.dx, b.dy);
    }
    return path..close();
  }

  @override
  void paint(Canvas c, Size s) {
    final w = s.width;
    c.save();
    c.scale(w);
    c.translate(0.5, 0.5);
    c.rotate(-4 * pi / 180);
    c.translate(-0.5, -0.5);

    c.drawOval(const Rect.fromLTRB(0.16, 0.93, 0.84, 0.99), _fill(const Color(0x2E1D1B17)));

    const shackleBox = Rect.fromLTRB(0.30, 0.05, 0.70, 0.45);
    final shackle = Path()
      ..moveTo(0.30, 0.48)
      ..lineTo(0.30, 0.25)
      ..arcTo(shackleBox, pi, pi, false)
      ..lineTo(0.70, 0.48);
    c.drawPath(shackle, _line(rim, 0.125));
    c.drawArc(shackleBox, 200 * pi / 180, 50 * pi / 180, false, _line(const Color(0xFF5C564C), 0.028));

    final body = _rounded(const [Offset(0.14, 0.37), Offset(0.86, 0.37), Offset(0.87, 0.955), Offset(0.13, 0.955)], 0.12);
    c.drawPath(body, _fill(yellow));
    c.save();
    c.clipPath(body);
    c.drawPath(_poly(const [Offset(0.30, 0.975), Offset(0.88, 0.62), Offset(0.88, 0.975)], close: true), _fill(_dark));
    c.drawOval(const Rect.fromLTRB(0.15, 0.43, 0.46, 0.50), _fill(_light));
    c.restore();
    c.drawPath(body, _line(rim, 0.06));

    final cheek = _fill(_cheek.withAlpha(mood == BuddyMood.proud ? 200 : 150));
    c.drawOval(const Rect.fromLTRB(0.227, 0.708, 0.323, 0.772), cheek);
    c.drawOval(const Rect.fromLTRB(0.677, 0.708, 0.773, 0.772), cheek);

    const ey = 0.655, exl = 0.37, exr = 0.63, my = 0.78;
    final ink_ = _fill(ink);
    void openEye(double x, [double dx = 0, double dy = 0]) {
      c.drawOval(Rect.fromLTRB(x + dx - 0.052, ey + dy - 0.078, x + dx + 0.052, ey + dy + 0.078), ink_);
      c.drawCircle(Offset(x + dx - 0.014, ey + dy - 0.03), 0.014, _fill(Colors.white));
    }

    Path spiral(double x, double y, double r) => _poly([
          for (var i = 0; i <= 40; i++)
            Offset(x + r * (i / 40) * cos(2.2 * 2 * pi * i / 40), y + r * (i / 40) * sin(2.2 * 2 * pi * i / 40)),
        ]);

    switch (mood) {
      case BuddyMood.happy:
        openEye(exl);
        openEye(exr);
        c.drawArc(const Rect.fromLTRB(0.415, 0.68, 0.585, 0.82), 20 * pi / 180, 140 * pi / 180, false, _line(ink, 0.032));
      case BuddyMood.meh:
        openEye(exl, 0.008, -0.004);
        openEye(exr, 0.008, -0.004);
        c.drawPath(_poly(const [Offset(exl - 0.045, ey - 0.12), Offset(exl + 0.045, ey - 0.125)]), _line(ink, 0.026));
        c.drawPath(_poly(const [Offset(exr - 0.045, ey - 0.135), Offset(exr + 0.045, ey - 0.11)]), _line(ink, 0.026));
        c.drawPath(_poly(const [Offset(0.43, my), Offset(0.5, my + 0.008), Offset(0.57, my - 0.01)]), _line(ink, 0.03));
      case BuddyMood.tired:
        for (final x in const [exl, exr]) {
          c.drawOval(Rect.fromLTRB(x - 0.052, ey - 0.078, x + 0.052, ey + 0.078), ink_);
          c.drawArc(Rect.fromLTRB(x - 0.055, ey - 0.081, x + 0.055, ey + 0.081), pi, pi, true, _fill(_dark));
          c.drawPath(_poly([Offset(x - 0.064, ey - 0.002), Offset(x + 0.064, ey - 0.002)]), _line(ink, 0.03));
        }
        c.drawOval(const Rect.fromLTRB(0.455, 0.755, 0.545, 0.825), _line(ink, 0.026));
        for (final z in const [(0.80, 0.30, 0.07), (0.88, 0.20, 0.05)]) {
          final (zx, zy, zs) = z;
          c.drawPath(_poly([Offset(zx - zs, zy - zs), Offset(zx + zs, zy - zs), Offset(zx - zs, zy + zs), Offset(zx + zs, zy + zs)]), _line(rim, 0.022));
        }
      case BuddyMood.dizzy:
        c.drawPath(spiral(exl, ey, 0.062), _line(ink, 0.024));
        c.drawPath(spiral(exr, ey, 0.062), _line(ink, 0.024));
        c.drawPath(_poly(const [Offset(0.42, my), Offset(0.46, my - 0.018), Offset(0.5, my), Offset(0.54, my - 0.018), Offset(0.58, my)]), _line(ink, 0.028));
        final drop = _fill(const Color(0xFF78C8FF));
        c.drawPath(_poly(const [Offset(0.83, 0.42), Offset(0.785, 0.52), Offset(0.875, 0.52)], close: true), drop);
        c.drawCircle(const Offset(0.83, 0.52), 0.045, drop);
        c.drawCircle(const Offset(0.818, 0.512), 0.012, _fill(Colors.white));
      case BuddyMood.alarmed:
        for (final x in const [exl, exr]) {
          c.drawOval(Rect.fromLTRB(x - 0.062, ey - 0.09, x + 0.062, ey + 0.09), ink_);
          c.drawCircle(Offset(x - 0.016, ey - 0.036), 0.016, _fill(Colors.white));
        }
        c.drawPath(_poly(const [Offset(exl - 0.055, ey - 0.12), Offset(exl + 0.045, ey - 0.175)]), _line(ink, 0.026));
        c.drawPath(_poly(const [Offset(exr - 0.045, ey - 0.175), Offset(exr + 0.055, ey - 0.12)]), _line(ink, 0.026));
        c.drawOval(const Rect.fromLTRB(0.465, 0.76, 0.535, 0.835), ink_);
        final sweat = _fill(const Color(0xFF78C8FF));
        c.drawPath(_poly(const [Offset(0.83, 0.42), Offset(0.785, 0.52), Offset(0.875, 0.52)], close: true), sweat);
        c.drawCircle(const Offset(0.83, 0.52), 0.045, sweat);
        c.drawCircle(const Offset(0.818, 0.512), 0.012, _fill(Colors.white));
      case BuddyMood.fried:
        for (final x in const [exl, exr]) {
          c.drawPath(_poly([Offset(x - 0.05, ey - 0.05), Offset(x + 0.05, ey + 0.05)]), _line(ink, 0.032));
          c.drawPath(_poly([Offset(x + 0.05, ey - 0.05), Offset(x - 0.05, ey + 0.05)]), _line(ink, 0.032));
        }
        c.drawOval(const Rect.fromLTRB(0.47, 0.795, 0.55, 0.875), _fill(const Color(0xFFEE786E)));
        c.drawPath(_poly(const [Offset(0.41, my), Offset(0.59, my)]), _line(ink, 0.032));
        for (final z in const [(0.80, 0.30, 0.07), (0.88, 0.20, 0.05)]) {
          final (zx, zy, zs) = z;
          c.drawPath(_poly([Offset(zx - zs, zy - zs), Offset(zx + zs, zy - zs), Offset(zx - zs, zy + zs), Offset(zx + zs, zy + zs)]), _line(rim, 0.022));
        }
      case BuddyMood.proud:
        for (final x in const [exl, exr]) {
          c.drawArc(Rect.fromLTRB(x - 0.05, ey - 0.03, x + 0.05, ey + 0.09), 200 * pi / 180, 140 * pi / 180, false, _line(ink, 0.03));
        }
        final smile = Path()..arcTo(const Rect.fromLTRB(0.405, 0.64, 0.595, 0.83), 10 * pi / 180, 160 * pi / 180, true);
        c.drawPath(smile..close(), ink_);
        c.drawOval(const Rect.fromLTRB(0.46, 0.788, 0.54, 0.836), _fill(const Color(0xFFEE786E)));
        for (final sp in const [(0.14, 0.30, 0.06), (0.88, 0.34, 0.045)]) {
          final (sx, sy, sz) = sp;
          c.drawPath(_poly([Offset(sx, sy - sz), Offset(sx, sy + sz)]), _line(rim, 0.024));
          c.drawPath(_poly([Offset(sx - sz, sy), Offset(sx + sz, sy)]), _line(rim, 0.024));
        }
    }
    c.restore();
  }

  @override
  bool shouldRepaint(BuddyPainter old) => old.mood != mood || old.rim != rim;
}
