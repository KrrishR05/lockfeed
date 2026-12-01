import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../app/native.dart';
import '../app/theme.dart';
import '../data/categories.dart';

/// Launcher icon of an installed app, loaded lazily over the method channel.
class AppIcon extends StatefulWidget {
  const AppIcon(this.package, {super.key, this.size = 44, this.label});
  final String package;
  final double size;
  final String? label;

  @override
  State<AppIcon> createState() => _AppIconState();
}

class _AppIconState extends State<AppIcon> {
  Uint8List? _bytes;

  @override
  void initState() {
    super.initState();
    _bytes = Native.cachedIcon(widget.package);
    if (_bytes == null) _fetch();
  }

  @override
  void didUpdateWidget(AppIcon old) {
    super.didUpdateWidget(old);
    if (old.package != widget.package) {
      _bytes = Native.cachedIcon(widget.package);
      if (_bytes == null) _fetch();
    }
  }

  Future<void> _fetch() async {
    final pkg = widget.package;
    final b = await Native.icon(pkg);
    if (mounted && pkg == widget.package) setState(() => _bytes = b);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    if (_bytes != null) {
      return Image.memory(_bytes!, width: s, height: s, gaplessPlayback: true, filterQuality: FilterQuality.medium);
    }
    final letter = (widget.label?.isNotEmpty ?? false) ? widget.label![0].toUpperCase() : '';
    return Container(
      width: s,
      height: s,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: context.lf.accentSoft, borderRadius: BorderRadius.circular(s * 0.28)),
      child: Text(letter, style: TextStyle(fontWeight: FontWeight.w700, color: context.cs.primary, fontSize: s * 0.4)),
    );
  }
}

class CategoryBadge extends StatelessWidget {
  const CategoryBadge(this.category, {super.key, this.size = 40});
  final QuizCategory category;
  final double size;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final c = category.color;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: c.withValues(alpha: dark ? 0.22 : 0.12),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: category.id == 'chess'
          ? Text('♞', style: TextStyle(fontFamily: 'ChessPieces', fontSize: size * 0.58, height: 1.05, color: dark ? Colors.white : c))
          : Icon(category.icon, size: size * 0.55, color: dark ? Color.lerp(c, Colors.white, 0.3) : c),
    );
  }
}

/// White rounded card with a hairline border, optionally tappable.
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.color,
    this.borderColor,
    this.radius = 18,
    this.flat = false,
  });
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? borderColor;
  final double radius;

  /// Skip the offset "hand-drawn" shadow (for dense lists like answer options).
  final bool flat;

  @override
  Widget build(BuildContext context) {
    final lf = context.lf;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final r = BorderRadius.circular(radius);
    final side = borderColor ?? (dark ? lf.border : lf.ink.withValues(alpha: 0.85));
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: r,
        boxShadow: flat ? null : [BoxShadow(color: lf.ink.withValues(alpha: dark ? 0.9 : 0.9), offset: const Offset(3, 3))],
      ),
      child: Material(
        color: color ?? lf.card,
        shape: RoundedRectangleBorder(borderRadius: r, side: BorderSide(color: side, width: dark ? 1.2 : 1.6)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.action, this.onAction});
  final String text;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 10),
      child: Row(
        children: [
          Expanded(child: Text(text, style: TextStyle(fontFamily: kHand, fontSize: 25, color: context.lf.text, height: 1.1))),
          if (action != null)
            GestureDetector(
              onTap: onAction,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Text(action!, style: TextStyle(color: context.cs.primary, fontWeight: FontWeight.w600, fontSize: 13)),
              ),
            ),
        ],
      ),
    );
  }
}

class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.icon, required this.value, required this.label, this.color});
  final IconData icon;
  final String value;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Panel(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: color ?? context.cs.primary),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value, style: context.tt.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
          ),
          const SizedBox(height: 2),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: context.lf.muted)),
        ],
      ),
    );
  }
}

class TimerPill extends StatelessWidget {
  const TimerPill({super.key, required this.seconds, required this.total});
  final int seconds;
  final int total;

  @override
  Widget build(BuildContext context) {
    final low = seconds <= 10;
    final color = low ? context.lf.danger : context.lf.text;
    final m = seconds ~/ 60, s = seconds % 60;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: low ? context.lf.dangerSoft : context.lf.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: low ? context.lf.danger.withValues(alpha: 0.4) : context.lf.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.timer_outlined, size: 16, color: color),
          const SizedBox(width: 4),
          Text(
            '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}',
            style: TextStyle(fontWeight: FontWeight.w600, color: color, fontFeatures: const [FontFeature.tabularFigures()]),
          ),
        ],
      ),
    );
  }
}

class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.color, this.icon});
  final String text;
  final Color? color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.cs.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 14, color: c), const SizedBox(width: 4)],
          Text(text, style: TextStyle(color: c, fontWeight: FontWeight.w600, fontSize: 12)),
        ],
      ),
    );
  }
}

/// Small burst of lines around a big check mark, like the template's success screen.
class SuccessBurst extends StatefulWidget {
  const SuccessBurst({super.key, this.color, this.icon = Icons.check_rounded, this.size = 120});
  final Color? color;
  final IconData icon;
  final double size;

  @override
  State<SuccessBurst> createState() => _SuccessBurstState();
}

class _SuccessBurstState extends State<SuccessBurst> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 700))..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? context.lf.success;
    final s = widget.size;
    return SizedBox(
      width: s * 1.9,
      height: s * 1.9,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = Curves.easeOutBack.transform(_c.value.clamp(0, 1));
          return CustomPaint(
            painter: _BurstPainter(progress: Curves.easeOut.transform(_c.value), colors: [
              const Color(0xFF4062F6),
              const Color(0xFFF59E0B),
              color,
              const Color(0xFFEC4899),
            ]),
            child: Center(
              child: Transform.scale(
                scale: t,
                child: Container(
                  width: s,
                  height: s,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color,
                    boxShadow: [BoxShadow(color: color.withValues(alpha: 0.35), blurRadius: 24, offset: const Offset(0, 8))],
                    border: Border.all(color: Colors.white, width: 5),
                  ),
                  child: Icon(widget.icon, color: Colors.white, size: s * 0.58),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _BurstPainter extends CustomPainter {
  _BurstPainter({required this.progress, required this.colors});
  final double progress;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    const n = 14;
    for (var i = 0; i < n; i++) {
      final a = i * 2 * math.pi / n + 0.2;
      final dir = Offset(math.cos(a), math.sin(a));
      final start = c + dir * (r * (0.62 + 0.12 * progress));
      final end = c + dir * (r * (0.7 + 0.24 * progress));
      final p = Paint()
        ..color = colors[i % colors.length].withValues(alpha: (1 - progress * 0.3))
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(start, end, p);
    }
  }

  @override
  bool shouldRepaint(_BurstPainter old) => old.progress != progress;
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, required this.body});
  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: context.lf.muted),
          const SizedBox(height: 12),
          Text(title, style: context.tt.titleMedium, textAlign: TextAlign.center),
          const SizedBox(height: 6),
          Text(body, style: TextStyle(color: context.lf.muted), textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
