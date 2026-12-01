/// Minimal chess model for puzzles. Legality is precomputed offline (python-chess),
/// so the app only needs to draw positions and apply known-legal moves.
class ChessStep {
  const ChessStep({required this.legal, required this.accepted, this.reply});

  /// Every legal move for the solver in UCI form (e2e4, e7e8q).
  final List<String> legal;

  /// Moves that count as correct at this step.
  final List<String> accepted;

  /// The opponent's answer after a correct move (for multi-move puzzles).
  final String? reply;
}

class ChessPuzzle {
  const ChessPuzzle({required this.fen, required this.mateIn, required this.steps, this.solution});

  final String fen;
  final String? solution;
  final int mateIn;
  final List<ChessStep> steps;

  bool get whiteToMove => fen.split(' ')[1] == 'w';

  String get title => mateIn == 1 ? 'Mate in 1' : 'Mate in $mateIn';
  String get subtitle => '${whiteToMove ? 'White' : 'Black'} to move and win';

  String get solutionText {
    if (solution != null) return solution!;
    final b = ChessBoard.fromFen(fen);
    final parts = <String>[];
    for (final s in steps) {
      final m = s.accepted.first;
      parts.add(b.san(m));
      b.apply(m);
      if (s.reply != null) {
        parts.add(b.san(s.reply!));
        b.apply(s.reply!);
      }
    }
    return parts.join('  ');
  }

  factory ChessPuzzle.fromJson(Map<String, dynamic> j) => ChessPuzzle(
        fen: j['f'] as String,
        mateIn: j['n'] as int,
        solution: j['x'] as String?,
        steps: (j['s'] as List).map((s) {
          final m = s as Map<String, dynamic>;
          return ChessStep(
            legal: (m['l'] as String).split(' '),
            accepted: (m['k'] as String).split(' '),
            reply: m['r'] as String?,
          );
        }).toList(growable: false),
      );
}

class ChessBoard {
  ChessBoard._(this.squares, this.whiteToMove);

  /// Index = rank * 8 + file, rank 0 is rank "1". Upper case = white.
  final List<String?> squares;
  bool whiteToMove;
  int? lastFrom, lastTo;

  factory ChessBoard.fromFen(String fen) {
    final parts = fen.split(' ');
    final sq = List<String?>.filled(64, null);
    final rows = parts[0].split('/');
    for (var r = 0; r < 8; r++) {
      var f = 0;
      for (final ch in rows[r].split('')) {
        final n = int.tryParse(ch);
        if (n != null) {
          f += n;
        } else {
          sq[(7 - r) * 8 + f] = ch;
          f++;
        }
      }
    }
    return ChessBoard._(sq, parts.length < 2 || parts[1] == 'w');
  }

  ChessBoard copy() => ChessBoard._(List.of(squares), whiteToMove)
    ..lastFrom = lastFrom
    ..lastTo = lastTo;

  static int sq(String s) => (s.codeUnitAt(1) - 49) * 8 + (s.codeUnitAt(0) - 97);
  static String name(int i) => '${String.fromCharCode(97 + i % 8)}${i ~/ 8 + 1}';

  static bool isWhite(String p) => p.toUpperCase() == p;

  void apply(String uci) {
    final from = sq(uci.substring(0, 2));
    final to = sq(uci.substring(2, 4));
    final piece = squares[from];
    if (piece == null) return;
    final lower = piece.toLowerCase();
    // En passant: pawn moves diagonally onto an empty square.
    if (lower == 'p' && from % 8 != to % 8 && squares[to] == null) {
      squares[(from ~/ 8) * 8 + to % 8] = null;
    }
    // Castling: king moves two files, bring the rook across.
    if (lower == 'k' && (from % 8 - to % 8).abs() == 2) {
      final rank = from ~/ 8;
      if (to % 8 == 6) {
        squares[rank * 8 + 5] = squares[rank * 8 + 7];
        squares[rank * 8 + 7] = null;
      } else {
        squares[rank * 8 + 3] = squares[rank * 8];
        squares[rank * 8] = null;
      }
    }
    var placed = piece;
    if (uci.length == 5) {
      final promo = uci[4];
      placed = isWhite(piece) ? promo.toUpperCase() : promo;
    }
    squares[to] = placed;
    squares[from] = null;
    lastFrom = from;
    lastTo = to;
    whiteToMove = !whiteToMove;
  }

  /// Short algebraic-ish notation, good enough for showing a solution.
  String san(String uci) {
    final from = sq(uci.substring(0, 2));
    final to = sq(uci.substring(2, 4));
    final piece = squares[from] ?? '';
    final lower = piece.toLowerCase();
    final capture = squares[to] != null || (lower == 'p' && from % 8 != to % 8);
    if (lower == 'k' && (from % 8 - to % 8).abs() == 2) return to % 8 == 6 ? 'O-O' : 'O-O-O';
    final dest = name(to);
    if (lower == 'p') {
      final promo = uci.length == 5 ? '=${uci[4].toUpperCase()}' : '';
      return capture ? '${name(from)[0]}x$dest$promo' : '$dest$promo';
    }
    return '${piece.toUpperCase()}${capture ? 'x' : ''}$dest';
  }
}
