import 'dart:math';

/// "Connect the path" puzzle: draw one line through every cell of the grid, passing the
/// numbered cells in order and finishing on the last number. Any valid path counts.
class PathPuzzle {
  const PathPuzzle({required this.size, required this.numbers, required this.solution});

  final int size;

  /// cell index → number (1-based, in path order).
  final Map<int, int> numbers;

  /// One known solution (cell indices), used for hints and to show the answer.
  final List<int> solution;

  int get cells => size * size;
  int get last => numbers.length;
  int cellOf(int number) => numbers.entries.firstWhere((e) => e.value == number).key;

  bool adjacent(int a, int b) {
    final ar = a ~/ size, ac = a % size, br = b ~/ size, bc = b % size;
    return (ar - br).abs() + (ac - bc).abs() == 1;
  }

  /// Can [path] be extended with [cell]? Enforces numbers-in-order and ending on the last.
  bool canStep(List<int> path, int cell) {
    if (path.isEmpty) return numbers[cell] == 1;
    if (path.contains(cell) || !adjacent(path.last, cell)) return false;
    final reached = path.fold<int>(0, (m, c) => max(m, numbers[c] ?? 0));
    if (reached == last) return false; // the line must end on the last number
    final n = numbers[cell];
    if (n != null && n != reached + 1) return false;
    if (n == last && path.length + 1 != cells) return false;
    return true;
  }

  bool isSolved(List<int> path) =>
      path.length == cells && numbers[path.first] == 1 && numbers[path.last] == last;

  /// Generate a puzzle. [level]: 1 easy (4×4), 2 medium (5×5), 3 hard (6×6); 0 = random.
  static PathPuzzle generate(int level, [Random? rng]) {
    final r = rng ?? Random();
    final l = level == 0 ? 1 + r.nextInt(3) : level;
    final size = l == 1 ? 4 : (l == 2 ? 5 : 6);
    final count = l == 1 ? 4 : (l == 2 ? 6 : 8);
    List<int>? path;
    while (path == null) {
      path = _hamiltonian(size, r);
    }
    final total = size * size;
    // Spread checkpoints along the path; always the first and last cell.
    final picks = <int>{0, total - 1};
    while (picks.length < count) {
      final i = 1 + r.nextInt(total - 2);
      if (picks.every((p) => (p - i).abs() >= 2)) picks.add(i);
    }
    final order = picks.toList()..sort();
    final numbers = <int, int>{for (var i = 0; i < order.length; i++) path[order[i]]: i + 1};
    return PathPuzzle(size: size, numbers: numbers, solution: path);
  }

  /// Random Hamiltonian path using Warnsdorff's rule with light backtracking.
  static List<int>? _hamiltonian(int n, Random r) {
    final total = n * n;
    final visited = List<bool>.filled(total, false);
    final path = <int>[];
    var budget = 4000;

    List<int> neighbours(int c) {
      final row = c ~/ n, col = c % n;
      return [
        if (row > 0) c - n,
        if (row < n - 1) c + n,
        if (col > 0) c - 1,
        if (col < n - 1) c + 1,
      ];
    }

    int onward(int c) => neighbours(c).where((x) => !visited[x]).length;

    bool dfs(int c) {
      if (--budget < 0) return false;
      visited[c] = true;
      path.add(c);
      if (path.length == total) return true;
      final next = neighbours(c).where((x) => !visited[x]).toList()..shuffle(r);
      next.sort((a, b) => onward(a).compareTo(onward(b)));
      for (final x in next) {
        if (dfs(x)) return true;
      }
      visited[c] = false;
      path.removeLast();
      return false;
    }

    return dfs(r.nextInt(total)) ? path : null;
  }
}
