import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/theme.dart';
import '../data/chess.dart';

const _light = Color(0xFFEEEED2);
const _dark = Color(0xFF769656);
const _glyph = {'k': '♚', 'q': '♛', 'r': '♜', 'b': '♝', 'n': '♞', 'p': '♟'};

/// Interactive puzzle board: tap a piece, tap a square, then submit.
class ChessPuzzleView extends StatefulWidget {
  const ChessPuzzleView({super.key, required this.puzzle, required this.onResult, this.locked = false, this.haptics = true});

  final ChessPuzzle puzzle;
  final ValueChanged<bool> onResult;
  final bool locked;
  final bool haptics;

  @override
  State<ChessPuzzleView> createState() => _ChessPuzzleViewState();
}

class _ChessPuzzleViewState extends State<ChessPuzzleView> {
  late ChessBoard _board;
  late ChessBoard _base;
  int _step = 0;
  int? _sel;
  String? _pending;
  bool _hint = false;
  bool _busy = false;
  String? _status;

  ChessStep get _cur => widget.puzzle.steps[_step];
  bool get _flip => !widget.puzzle.whiteToMove;

  @override
  void initState() {
    super.initState();
    _reset();
  }

  @override
  void didUpdateWidget(ChessPuzzleView old) {
    super.didUpdateWidget(old);
    if (old.puzzle != widget.puzzle) _reset();
  }

  void _reset() {
    _base = ChessBoard.fromFen(widget.puzzle.fen);
    _board = _base.copy();
    _step = 0;
    _sel = null;
    _pending = null;
    _hint = false;
    _busy = false;
    _status = null;
  }

  Iterable<String> _movesFrom(int sq) {
    final name = ChessBoard.name(sq);
    return _cur.legal.where((m) => m.startsWith(name));
  }

  void _tap(int sq) {
    if (widget.locked || _busy) return;
    final from = _sel;
    if (from != null) {
      final moves = _movesFrom(from).where((m) => ChessBoard.sq(m.substring(2, 4)) == sq).toList();
      if (moves.isNotEmpty) {
        // Prefer a queen promotion unless the solution is an underpromotion.
        final move = moves.firstWhere((m) => _cur.accepted.contains(m),
            orElse: () => moves.firstWhere((m) => m.length == 4 || m.endsWith('q'), orElse: () => moves.first));
        // Keep the piece selected so another tap can move it somewhere else.
        setState(() {
          _pending = move;
          _board = _base.copy()..apply(move);
          _status = null;
        });
        if (widget.haptics) HapticFeedback.selectionClick();
        return;
      }
    }
    final piece = _base.squares[sq];
    final mine = piece != null && ChessBoard.isWhite(piece) == widget.puzzle.whiteToMove;
    setState(() {
      _pending = null;
      _board = _base.copy();
      _sel = mine && _movesFrom(sq).isNotEmpty && _sel != sq ? sq : null;
    });
    if (_sel != null && widget.haptics) HapticFeedback.selectionClick();
  }

  Future<void> _submit() async {
    final move = _pending;
    if (move == null || _busy) return;
    if (!_cur.accepted.contains(move)) {
      setState(() => _status = 'Not the winning move.');
      widget.onResult(false);
      return;
    }
    final reply = _cur.reply;
    if (reply == null || _step == widget.puzzle.steps.length - 1) {
      setState(() => _status = 'Checkmate!');
      widget.onResult(true);
      return;
    }
    setState(() {
      _busy = true;
      _status = 'Good move. Opponent is thinking…';
      _base = _board.copy();
    });
    await Future.delayed(const Duration(milliseconds: 650));
    if (!mounted) return;
    setState(() {
      _base.apply(reply);
      _board = _base.copy();
      _step++;
      _pending = null;
      _busy = false;
      _hint = false;
      _status = 'Now finish it.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final lf = context.lf;
    final hintSq = _hint ? ChessBoard.sq(_cur.accepted.first.substring(0, 2)) : null;
    final targets = _sel == null ? const <int>{} : _movesFrom(_sel!).map((m) => ChessBoard.sq(m.substring(2, 4))).toSet();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AspectRatio(
          aspectRatio: 1,
          child: LayoutBuilder(builder: (context, c) {
            final cell = c.maxWidth / 8;
            return ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Stack(
                children: [
                  for (var r = 0; r < 8; r++)
                    for (var f = 0; f < 8; f++)
                      _square(context, r, f, cell, targets, hintSq),
                ],
              ),
            );
          }),
        ),
        const SizedBox(height: 6),
        if (_status != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(_status!, textAlign: TextAlign.center, style: TextStyle(color: lf.muted, fontWeight: FontWeight.w600)),
          ),
        if (!widget.locked) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _hint ? null : () => setState(() => _hint = true),
                  icon: const Icon(Icons.lightbulb_outline_rounded, size: 18),
                  label: Text(_hint ? 'Piece highlighted' : 'Hint'),
                ),
              ),
              if (_pending != null) ...[
                const SizedBox(width: 10),
                IconButton.outlined(
                  tooltip: 'Undo',
                  onPressed: () => setState(() {
                    _pending = null;
                    _sel = null;
                    _board = _base.copy();
                  }),
                  icon: const Icon(Icons.undo_rounded),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          FilledButton(
            onPressed: _pending == null || _busy ? null : _submit,
            child: Text(_pending == null ? 'Make your move' : 'Submit ${_base.san(_pending!)}'),
          ),
        ],
      ],
    );
  }

  Widget _square(BuildContext context, int r, int f, double cell, Set<int> targets, int? hintSq) {
    // Screen row 0 is the top of the board.
    final rank = _flip ? r : 7 - r;
    final file = _flip ? 7 - f : f;
    final sq = rank * 8 + file;
    final isLight = (rank + file) % 2 == 1;
    final piece = _board.squares[sq];
    final last = _board.lastFrom == sq || _board.lastTo == sq;
    final selected = _sel == sq;
    final hinted = hintSq == sq;
    Color bg = isLight ? _light : _dark;
    if (last) bg = Color.alphaBlend(const Color(0x66F6E05E), bg);
    if (selected) bg = Color.alphaBlend(const Color(0x8858A6FF), bg);
    if (hinted) bg = Color.alphaBlend(const Color(0xAAFBBF24), bg);
    final labelColor = isLight ? _dark : _light;

    return Positioned(
      left: f * cell,
      top: r * cell,
      width: cell,
      height: cell,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _tap(sq),
        child: Container(
          color: bg,
          child: Stack(
            children: [
              if (f == 0)
                Positioned(
                  left: 2,
                  top: 1,
                  child: Text('${rank + 1}', style: TextStyle(fontSize: cell * 0.2, fontWeight: FontWeight.w700, color: labelColor)),
                ),
              if (r == 7)
                Positioned(
                  right: 3,
                  bottom: 0,
                  child: Text(String.fromCharCode(97 + file),
                      style: TextStyle(fontSize: cell * 0.2, fontWeight: FontWeight.w700, color: labelColor)),
                ),
              if (piece != null) Center(child: _Piece(piece, cell)),
              if (targets.contains(sq))
                Center(
                  child: piece == null
                      ? Container(
                          width: cell * 0.3,
                          height: cell * 0.3,
                          decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0x55000000)),
                        )
                      : Container(
                          width: cell * 0.92,
                          height: cell * 0.92,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: const Color(0x66000000), width: cell * 0.08),
                          ),
                        ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Piece extends StatelessWidget {
  const _Piece(this.piece, this.cell);
  final String piece;
  final double cell;

  @override
  Widget build(BuildContext context) {
    final white = ChessBoard.isWhite(piece);
    final g = _glyph[piece.toLowerCase()]!;
    final size = cell * 0.8;
    return Stack(
      alignment: Alignment.center,
      children: [
        Text(
          g,
          style: TextStyle(
            fontSize: size,
            height: 1.0,
            fontFamily: 'ChessPieces',
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = size * 0.07
              ..strokeJoin = StrokeJoin.round
              ..color = white ? const Color(0xFF1F2937) : const Color(0xFF0B0B0B),
          ),
        ),
        Text(
          g,
          style: TextStyle(
            fontSize: size,
            height: 1.0,
            fontFamily: 'ChessPieces',
            color: white ? Colors.white : const Color(0xFF1B1B1B),
          ),
        ),
      ],
    );
  }
}
