import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/theme.dart';
import '../data/path_puzzle.dart';

/// Drag (or tap square by square) from 1 through every cell, hitting numbers in order.
/// Dragging back over the line undoes it; touching any earlier cell rewinds to there.
class PathPuzzleView extends StatefulWidget {
  const PathPuzzleView({super.key, required this.puzzle, required this.onResult, this.locked = false, this.haptics = true, this.onHint});

  final PathPuzzle puzzle;
  final ValueChanged<bool> onResult;
  final bool locked;
  final bool haptics;

  /// Called each time a hint is used (the daily challenge reports them).
  final VoidCallback? onHint;

  @override
  State<PathPuzzleView> createState() => _PathPuzzleViewState();
}

class _PathPuzzleViewState extends State<PathPuzzleView> {
  final List<int> _path = [];
  bool _done = false;
  bool _revealed = false;
  static const _maxHints = 2;
  int _hintsLeft = _maxHints;

  PathPuzzle get p => widget.puzzle;

  @override
  void didUpdateWidget(PathPuzzleView old) {
    super.didUpdateWidget(old);
    if (old.puzzle != widget.puzzle) {
      _path.clear();
      _done = false;
      _revealed = false;
      _hintsLeft = _maxHints;
    }
  }

  int? _cellAt(Offset local, double cell) {
    final c = (local.dx / cell).floor(), r = (local.dy / cell).floor();
    if (c < 0 || r < 0 || c >= p.size || r >= p.size) return null;
    return r * p.size + c;
  }

  void _touch(int cell, {required bool start}) {
    if (widget.locked || _done) return;
    final i = _path.indexOf(cell);
    if (i >= 0) {
      // Rewind to an earlier cell (or step back one when dragging over the line).
      if (i < _path.length - 1) {
        setState(() => _path.removeRange(i + 1, _path.length));
        _tick();
      }
      return;
    }
    if (_path.isEmpty && !start) return;
    if (_path.isNotEmpty && !p.adjacent(_path.last, cell)) {
      _fillStraight(cell);
      return;
    }
    if (p.canStep(_path, cell)) {
      setState(() => _path.add(cell));
      _tick();
      _check();
    }
  }

  /// Fast drags can skip squares; walk the straight line in between.
  void _fillStraight(int target) {
    final last = _path.last;
    final lr = last ~/ p.size, lc = last % p.size, tr = target ~/ p.size, tc = target % p.size;
    if (lr != tr && lc != tc) return;
    final dr = (tr - lr).sign, dc = (tc - lc).sign;
    var r = lr, c = lc;
    while (r != tr || c != tc) {
      r += dr;
      c += dc;
      final cell = r * p.size + c;
      if (!p.canStep(_path, cell)) break;
      setState(() => _path.add(cell));
    }
    _tick();
    _check();
  }

  void _tick() {
    if (widget.haptics) HapticFeedback.selectionClick();
  }

  void _check() {
    if (p.isSolved(_path)) {
      _done = true;
      widget.onResult(true);
    }
  }

  /// Keeps the correct part of the line and adds a few squares of the solution. Never more
  /// than [_maxHints] times, and never the last stretch, so the puzzle is still yours to finish.
  void _hint() {
    if (_hintsLeft == 0) return;
    final sol = p.solution;
    var keep = 0;
    while (keep < _path.length && _path[keep] == sol[keep]) {
      keep++;
    }
    final int cap = p.cells - max<int>(3, (p.cells * 0.4).ceil());
    final int end = max(keep, min(keep + max(2, p.cells ~/ 5), cap));
    if (end == _path.length && end == keep) return; // already on track and past the hint limit
    setState(() {
      _hintsLeft--;
      _path
        ..clear()
        ..addAll(sol.sublist(0, end));
    });
    widget.onHint?.call();
  }

  @override
  Widget build(BuildContext context) {
    final lf = context.lf;
    final showSolution = widget.locked && !_done;
    if (showSolution && !_revealed) _revealed = true;
    final line = showSolution ? p.solution : _path;
    final filled = _path.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AspectRatio(
          aspectRatio: 1,
          child: LayoutBuilder(builder: (context, c) {
            final cell = c.maxWidth / p.size;
            return RawGestureDetector(
              behavior: HitTestBehavior.opaque,
              gestures: {
                _GridPan: GestureRecognizerFactoryWithHandlers<_GridPan>(
                  _GridPan.new,
                  (g) => g
                    ..dragStartBehavior = DragStartBehavior.down
                    ..onDown = (d) {
                      final x = _cellAt(d.localPosition, cell);
                      if (x != null) _touch(x, start: true);
                    }
                    ..onUpdate = (d) {
                      final x = _cellAt(d.localPosition, cell);
                      if (x != null && (_path.isEmpty || x != _path.last)) _touch(x, start: false);
                    },
                ),
              },
              child: CustomPaint(
                painter: _PathPainter(
                  puzzle: p,
                  line: line,
                  cell: cell,
                  lineColor: showSolution ? lf.muted : (_done ? lf.success : context.cs.primary),
                  gridColor: lf.border,
                  cellColor: lf.card,
                  visitedColor: (_done ? lf.success : context.cs.primary).withValues(alpha: 0.12),
                  numberBg: lf.text,
                  numberFg: lf.card,
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 10),
        Text(
          _done ? 'Solved!' : (showSolution ? 'Here’s one solution.' : '$filled / ${p.cells} squares'),
          textAlign: TextAlign.center,
          style: TextStyle(color: lf.muted, fontWeight: FontWeight.w600),
        ),
        if (!widget.locked && !_done) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _path.isEmpty ? null : () => setState(_path.clear),
                  icon: const Icon(Icons.restart_alt_rounded, size: 18),
                  label: const Text('Clear'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _hintsLeft == 0 ? null : _hint,
                  icon: const Icon(Icons.lightbulb_outline_rounded, size: 18),
                  label: Text('Hint ($_hintsLeft)'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          TextButton(
            onPressed: () => widget.onResult(false),
            child: Text('Show answer (counts as a miss)', style: TextStyle(color: lf.muted)),
          ),
        ],
      ],
    );
  }
}

class _PathPainter extends CustomPainter {
  _PathPainter({
    required this.puzzle,
    required this.line,
    required this.cell,
    required this.lineColor,
    required this.gridColor,
    required this.cellColor,
    required this.visitedColor,
    required this.numberBg,
    required this.numberFg,
  });

  final PathPuzzle puzzle;
  final List<int> line;
  final double cell;
  final Color lineColor, gridColor, cellColor, visitedColor, numberBg, numberFg;

  Offset _center(int i) => Offset((i % puzzle.size + 0.5) * cell, (i ~/ puzzle.size + 0.5) * cell);

  @override
  void paint(Canvas canvas, Size size) {
    final n = puzzle.size;
    final gap = cell * 0.06;
    final r = Radius.circular(cell * 0.18);
    final visited = line.toSet();
    for (var i = 0; i < n * n; i++) {
      final rect = Rect.fromLTWH((i % n) * cell + gap / 2, (i ~/ n) * cell + gap / 2, cell - gap, cell - gap);
      canvas.drawRRect(RRect.fromRectAndRadius(rect, r), Paint()..color = cellColor);
      if (visited.contains(i)) canvas.drawRRect(RRect.fromRectAndRadius(rect, r), Paint()..color = visitedColor);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, r),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = gridColor,
      );
    }
    if (line.length > 1) {
      final path = Path()..moveTo(_center(line.first).dx, _center(line.first).dy);
      for (final c in line.skip(1)) {
        path.lineTo(_center(c).dx, _center(c).dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = cell * 0.34
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = lineColor.withValues(alpha: 0.9),
      );
    } else if (line.length == 1) {
      canvas.drawCircle(_center(line.first), cell * 0.17, Paint()..color = lineColor);
    }
    for (final e in puzzle.numbers.entries) {
      final c = _center(e.key);
      canvas.drawCircle(c, cell * 0.27, Paint()..color = numberBg);
      final tp = TextPainter(
        text: TextSpan(
          text: '${e.value}',
          style: TextStyle(color: numberFg, fontSize: cell * 0.28, fontWeight: FontWeight.w800),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2));
    }
  }

  // The line list is edited in place, so always repaint; the painter is cheap.
  @override
  bool shouldRepaint(_PathPainter old) => true;
}

/// Claims the pointer immediately so the surrounding list doesn't scroll while drawing.
class _GridPan extends PanGestureRecognizer {
  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }
}
