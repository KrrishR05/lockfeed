import 'dart:math';

import 'models.dart';
import 'match.dart';
import 'path_puzzle.dart';
import 'piano.dart';
import 'vocab.dart';

/// Procedural question generators: they never run out and never repeat in practice.
class Generators {
  Generators([Random? rng]) : _r = rng ?? Random();

  final Random _r;
  int _n = 0;

  int _i(int min, int max) => min + _r.nextInt(max - min + 1);
  T _pick<T>(List<T> xs) => xs[_r.nextInt(xs.length)];

  /// The last template used per family, so two generated questions in a row don't use the same shape
  /// (the main reason generated quizzes feel repetitive).
  final Map<String, int> _lastMaker = {};

  /// Recently asked items per family (words, capitals), so the same one doesn't come back soon.
  final Map<String, List<String>> _recent = {};
  T _pickFresh<T>(String family, List<T> xs, String Function(T) key, {int keep = 15}) {
    final recent = _recent.putIfAbsent(family, () => []);
    final fresh = xs.where((x) => !recent.contains(key(x))).toList();
    final from = fresh.isEmpty ? xs : fresh;
    final pick = from[_r.nextInt(from.length)];
    recent.add(key(pick));
    while (recent.length > min(keep, xs.length - 1)) {
      recent.removeAt(0);
    }
    return pick;
  }
  T _pickMaker<T>(String family, List<T> makers) {
    if (makers.length < 2) return makers[0];
    final last = _lastMaker[family];
    int i;
    do {
      i = _r.nextInt(makers.length);
    } while (i == last);
    _lastMaker[family] = i;
    return makers[i];
  }

  Question _build(
    String cat,
    String topic,
    String prompt,
    String correct,
    Iterable<String> distractors, {
    String? explanation,
    int difficulty = 2,
    String? code,
  }) {
    final opts = <String>{correct};
    for (final d in distractors) {
      if (opts.length == 4) break;
      if (d.isNotEmpty) opts.add(d);
    }
    final list = opts.toList()..shuffle(_r);
    return Question(
      id: 'gen:$cat:${_n++}:${DateTime.now().microsecondsSinceEpoch}',
      category: cat,
      topic: topic,
      prompt: prompt,
      code: code,
      options: list,
      answer: list.indexOf(correct),
      explanation: explanation,
      difficulty: difficulty,
    );
  }

  List<String> _near(int ans, {int spread = 10, bool positive = true}) {
    final out = <String>[];
    final cands = <int>[
      ans + 1,
      ans - 1,
      ans + 10,
      ans - 10,
      ans + 2,
      ans - 2,
      ans + spread,
      ans - spread,
      ans + 100,
      ans * 2,
      if (ans > 10) int.tryParse(ans.toString().split('').reversed.join()) ?? ans + 3,
    ]..shuffle(_r);
    for (final c in cands) {
      if (c == ans || (positive && c < 0)) continue;
      final s = '$c';
      if (!out.contains(s)) out.add(s);
      if (out.length == 6) break;
    }
    return out;
  }

  // ───────────────────────────── Maths ─────────────────────────────

  Question maths(int level) {
    final l = level == 0 ? _i(1, 3) : level;
    final makers = switch (l) {
      1 => [_add, _sub, _mulSmall, _percentEasy, _halfDouble],
      2 => [_mul2, _square, _percent, _divide, _linear, _cube, _addLarge],
      _ => [_mul3, _squareBig, _root, _simpleInterest, _quadratic, _hcf, _lcm, _bodmas, _average, _percentChange],
    };
    return _pickMaker('maths$l', makers)(l);
  }

  Question _add(int d) {
    final a = _i(12, 89), b = _i(12, 89);
    return _build('maths', 'Addition', 'What is $a + $b?', '${a + b}', _near(a + b), difficulty: 1);
  }

  Question _addLarge(int d) {
    final a = _i(120, 899), b = _i(120, 899);
    return _build('maths', 'Addition', 'What is $a + $b?', '${a + b}', _near(a + b, spread: 100), difficulty: 2);
  }

  Question _sub(int d) {
    final a = _i(40, 99), b = _i(11, a - 5);
    return _build('maths', 'Subtraction', 'What is $a − $b?', '${a - b}', _near(a - b), difficulty: 1);
  }

  Question _mulSmall(int d) {
    final a = _i(3, 9), b = _i(11, 29);
    return _build('maths', 'Multiplication', 'What is $a × $b?', '${a * b}', _near(a * b, spread: a),
        difficulty: 1);
  }

  Question _halfDouble(int d) {
    if (_r.nextBool()) {
      final a = _i(13, 99) * 2;
      return _build('maths', 'Halving', 'What is half of $a?', '${a ~/ 2}', _near(a ~/ 2), difficulty: 1);
    }
    final a = _i(26, 249);
    return _build('maths', 'Doubling', 'What is double $a?', '${a * 2}', _near(a * 2), difficulty: 1);
  }

  Question _percentEasy(int d) {
    final p = _pick([10, 20, 25, 50]);
    final n = _i(2, 40) * 20;
    final ans = n * p ~/ 100;
    return _build('maths', 'Percentages', 'What is $p% of $n?', '$ans', _near(ans, spread: 5), difficulty: 1);
  }

  Question _mul2(int d) {
    final a = _i(12, 39), b = _i(11, 29);
    return _build('maths', 'Multiplication', 'What is $a × $b?', '${a * b}', _near(a * b, spread: a),
        difficulty: 2, explanation: '$a × $b = $a × ${b - b % 10} + $a × ${b % 10} = ${a * b}');
  }

  Question _square(int d) {
    final a = _i(13, 35);
    return _build('maths', 'Squares', 'What is $a²?', '${a * a}', _near(a * a, spread: 2 * a - 1),
        difficulty: 2, explanation: '$a × $a = ${a * a}');
  }

  Question _cube(int d) {
    final a = _i(4, 15);
    final c = a * a * a;
    return _build('maths', 'Cubes', 'What is $a³?', '$c', [
      '${(a - 1) * (a - 1) * (a - 1)}',
      '${(a + 1) * (a + 1) * (a + 1)}',
      '${a * a * 3}',
      '${c + 10}',
    ], difficulty: 2);
  }

  Question _percent(int d) {
    final p = _pick([5, 12, 15, 30, 35, 40, 45, 60, 75, 120]);
    final n = p.isOdd ? _i(2, 40) * 100 : _i(3, 60) * 50;
    final ans = n * p / 100;
    final s = ans == ans.roundToDouble() ? ans.toInt().toString() : ans.toString();
    final base = ans.round();
    return _build('maths', 'Percentages', 'What is $p% of $n?', s, _near(base, spread: 5), difficulty: 2);
  }

  Question _divide(int d) {
    final b = _i(6, 19), q = _i(7, 49);
    final a = b * q;
    return _build('maths', 'Division', 'What is $a ÷ $b?', '$q', _near(q), difficulty: 2);
  }

  Question _linear(int d) {
    final x = _i(-9, 15), a = _pick([2, 3, 4, 5, 6, 7]), b = _i(-20, 25);
    final c = a * x + b;
    final bs = b >= 0 ? '+ $b' : '− ${-b}';
    return _build('maths', 'Algebra', 'Solve for x:  ${a}x $bs = $c', '$x', [
      '${x + 1}',
      '${x - 1}',
      '${-x == x ? x + 2 : -x}',
      '${x + 2}',
    ], difficulty: 2, explanation: '${a}x = ${c - b}, so x = $x');
  }

  Question _mul3(int d) {
    final a = _i(112, 499), b = _i(12, 49);
    return _build('maths', 'Multiplication', 'What is $a × $b?', '${a * b}', _near(a * b, spread: a),
        difficulty: 3);
  }

  Question _squareBig(int d) {
    final a = _i(36, 99);
    return _build('maths', 'Squares', 'What is $a²?', '${a * a}', _near(a * a, spread: 2 * a - 1),
        difficulty: 3);
  }

  Question _root(int d) {
    final a = _i(14, 99);
    return _build('maths', 'Square roots', 'What is √${a * a}?', '$a', ['${a + 1}', '${a - 1}', '${a + 2}', '${a - 2}'],
        difficulty: 3);
  }

  Question _simpleInterest(int d) {
    final p = _i(2, 40) * 500, r = _pick([4, 5, 6, 8, 10, 12]), t = _i(2, 6);
    final si = p * r * t ~/ 100;
    return _build(
      'maths',
      'Interest',
      'Simple interest on ₹$p at $r% per annum for $t years?',
      '₹$si',
      ['₹${si + p * r ~/ 100}', '₹${si - p * r ~/ 100}', '₹${si * 2}', '₹${si + 100}'],
      difficulty: 3,
      explanation: 'SI = P × R × T / 100 = $p × $r × $t / 100 = $si',
    );
  }

  Question _quadratic(int d) {
    var a = _i(-9, 9), b = _i(-9, 9);
    if (a == b) b++;
    final s = -(a + b), p = a * b;
    String term(int v, String x) => v == 0 ? '' : (v > 0 ? ' + ${v == 1 && x.isNotEmpty ? '' : v}$x' : ' − ${v == -1 && x.isNotEmpty ? '' : -v}$x');
    final eq = 'x²${term(s, 'x')}${term(p, '')} = 0';
    final roots = [a, b]..sort();
    // Sorted, so a distractor like "3 and 2" can't be the right answer written the other way round.
    String fmt(List<int> r) {
      final s = [...r]..sort();
      return '${s[0]} and ${s[1]}';
    }
    final wrong = [
      fmt([-roots[1], -roots[0]]),
      fmt([roots[0] - 1, roots[1] + 1]),
      fmt([roots[0] + 1, roots[1] - 1]),
      fmt([roots[0], -roots[1]]),
      fmt([roots[0] - 2, roots[1] + 2]),
      fmt([roots[0] + 2, roots[1]]),
    ];
    return _build('maths', 'Quadratics', 'What are the roots of $eq?', fmt(roots), wrong,
        difficulty: 3, explanation: 'It factors as (x ${a >= 0 ? '− $a' : '+ ${-a}'})(x ${b >= 0 ? '− $b' : '+ ${-b}'}) = 0');
  }

  int _gcd(int a, int b) => b == 0 ? a : _gcd(b, a % b);

  Question _hcf(int d) {
    final g = _i(3, 18), a = g * _i(2, 9), b = g * _i(2, 9);
    final h = _gcd(a, b);
    return _build('maths', 'HCF', 'What is the HCF of $a and $b?', '$h', ['${h * 2}', '${h + 1}', '${max(1, h - 1)}', '${h * 3}'],
        difficulty: 3);
  }

  Question _lcm(int d) {
    final a = _i(4, 24), b = _i(4, 24);
    final l = a * b ~/ _gcd(a, b);
    return _build('maths', 'LCM', 'What is the LCM of $a and $b?', '$l', ['${a * b == l ? l * 2 : a * b}', '${l + a}', '${l - b > 0 ? l - b : l + 2 * b}', '${l * 2}'],
        difficulty: 3);
  }

  Question _bodmas(int d) {
    final a = _i(2, 20), b = _i(2, 9), c = _i(2, 9), e = _i(1, 15);
    final ans = a + b * c - e;
    return _build('maths', 'BODMAS', 'What is $a + $b × $c − $e?', '$ans', ['${(a + b) * c - e}', '${a + b * (c - e)}', '${ans + 1}', '${ans - 2}'],
        difficulty: 3, explanation: 'Multiply first: $b × $c = ${b * c}, then $a + ${b * c} − $e = $ans');
  }

  Question _average(int d) {
    final xs = List.generate(5, (_) => _i(10, 90));
    final sum = xs.reduce((a, b) => a + b);
    final adj = 5 - sum % 5;
    xs[4] += adj == 5 ? 0 : adj;
    final total = xs.reduce((a, b) => a + b);
    final avg = total ~/ 5;
    return _build('maths', 'Averages', 'What is the average of ${xs.join(', ')}?', '$avg', _near(avg, spread: 3),
        difficulty: 3, explanation: 'Sum = $total, divided by 5 = $avg');
  }

  Question _percentChange(int d) {
    final a = _pick([10, 20, 25, 50]), b = _pick([10, 20, 25, 50]);
    final net = a - b - a * b / 100;
    String f(num v) => v == v.roundToDouble() ? '${v.toInt()}%' : '${v.toStringAsFixed(1)}%';
    final sign = net >= 0 ? 'increase' : 'decrease';
    final ans = '${f(net.abs())} $sign';
    return _build(
      'maths',
      'Percentages',
      'A price rises by $a% and then falls by $b%. What is the net change?',
      ans,
      [
        net == 0 ? '${f(a / 2)} increase' : 'No change',
        '${f((a - b).abs() == 0 ? a : (a - b).abs())} ${a >= b ? 'increase' : 'decrease'}',
        '${f(net.abs() + 1)} $sign',
        '${f(net.abs())} ${net >= 0 ? 'decrease' : 'increase'}',
      ],
      difficulty: 3,
      explanation: 'Net = $a − $b − ($a × $b)/100 = ${net.toStringAsFixed(1)}%',
    );
  }

  // ─────────────────────────── Reasoning ───────────────────────────

  Question reasoning(int level) {
    final makers = [_series, _letterCode, _clock, _oddPrime, _letterSeries];
    return _pickMaker('reason', makers)(level == 0 ? _i(1, 3) : level);
  }

  Question _series(int l) {
    final kind = _i(0, l >= 3 ? 5 : (l == 2 ? 3 : 1));
    List<int> seq;
    String why;
    switch (kind) {
      case 0:
        final a = _i(2, 30), dd = _i(3, 12);
        seq = List.generate(6, (i) => a + dd * i);
        why = 'Add $dd each time.';
      case 1:
        final a = _i(1, 5), r = _pick([2, 3]);
        seq = List.generate(6, (i) => a * pow(r, i).toInt());
        why = 'Multiply by $r each time.';
      case 2:
        final s = _i(1, 6);
        seq = List.generate(6, (i) => (s + i) * (s + i) + 1);
        why = 'Squares plus one: n² + 1.';
      case 3:
        final a = _i(2, 10), dd = _i(1, 4);
        seq = [a];
        for (var i = 1; i < 6; i++) {
          seq.add(seq.last + dd * i);
        }
        why = 'Differences grow by $dd: +$dd, +${dd * 2}, +${dd * 3}…';
      case 4:
        final a = _i(1, 4), b = _i(2, 5);
        seq = [a, b];
        while (seq.length < 6) {
          seq.add(seq[seq.length - 1] + seq[seq.length - 2]);
        }
        why = 'Each term is the sum of the previous two.';
      default:
        final a = _i(2, 6);
        seq = [a];
        for (var i = 1; i < 6; i++) {
          seq.add(seq.last * 2 + (i.isOdd ? 1 : -1));
        }
        why = 'Double and alternately add 1 and subtract 1.';
    }
    final ans = seq.last;
    return _build('reasoning', 'Number series', 'What comes next?  ${seq.take(5).join(', ')}, ?', '$ans',
        _near(ans, spread: (seq[4] - seq[3]).abs() + 1), difficulty: l, explanation: why);
  }

  static const _abc = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
  static const _words = [
    'CAT', 'DOG', 'SUN', 'MOON', 'BOOK', 'TREE', 'FISH', 'RAIN', 'GOLD', 'LAMP', 'MILK', 'ROSE', 'KING', 'BIRD',
    'PEN', 'CUP', 'STAR', 'SHIP', 'WIND', 'FIRE', 'LEAF', 'CAKE', 'DESK', 'HAND',
  ];

  String _shift(String w, int k) =>
      w.split('').map((c) => _abc[(_abc.indexOf(c) + k) % 26]).join();

  Question _letterCode(int l) {
    final k = _pick(l == 1 ? [1, 2] : [1, 2, 3, -1, 4]);
    final ws = List.of(_words)..shuffle(_r);
    final a = ws[0], b = ws[1];
    final kk = (k + 26) % 26;
    final ans = _shift(b, kk);
    return _build(
      'reasoning',
      'Coding–decoding',
      'If $a is coded as ${_shift(a, kk)}, how is $b coded?',
      ans,
      [_shift(b, (kk + 1) % 26), _shift(b, (kk + 25) % 26), _shift(b, (26 - kk) % 26), _shift(b, (kk + 2) % 26)],
      difficulty: l,
      explanation: 'Each letter moves ${k.abs()} place${k.abs() == 1 ? '' : 's'} ${k > 0 ? 'forward' : 'back'}.',
    );
  }

  Question _letterSeries(int l) {
    final step = _i(2, 5), start = _i(0, 8);
    final letters = List.generate(5, (i) => _abc[(start + step * i) % 26]);
    final ans = letters.removeLast();
    final wrong = [1, -1, 2, 3].map((o) => _abc[(_abc.indexOf(ans) + o + 26) % 26]);
    return _build('reasoning', 'Letter series', 'What comes next?  ${letters.join(', ')}, ?', ans, wrong,
        difficulty: l, explanation: 'Skip ${step - 1} letter${step == 2 ? '' : 's'} each time.');
  }

  Question _clock(int l) {
    final h = _i(1, 12), m = _pick([0, 10, 15, 20, 30, 40, 45, 50]);
    var ang = (30 * h - 5.5 * m).abs();
    if (ang > 180) ang = 360 - ang;
    String f(double v) => v == v.roundToDouble() ? '${v.toInt()}°' : '${v.toStringAsFixed(1)}°';
    final mm = m.toString().padLeft(2, '0');
    return _build(
      'reasoning',
      'Clocks',
      'What is the smaller angle between the hands of a clock at $h:$mm?',
      f(ang),
      [f(ang + 5), f((ang - 7.5).abs()), f(360 - ang == ang ? ang + 30 : (ang + 30) % 180), f(ang + 15)],
      difficulty: 3,
      explanation: '|30 × $h − 5.5 × $m| = ${f((30 * h - 5.5 * m).abs())}${(30 * h - 5.5 * m).abs() > 180 ? ', so 360° minus that' : ''}.',
    );
  }

  bool _isPrime(int n) {
    if (n < 2) return false;
    for (var i = 2; i * i <= n; i++) {
      if (n % i == 0) return false;
    }
    return true;
  }

  Question _oddPrime(int l) {
    final primes = [for (var i = 11; i < 98; i++) if (_isPrime(i)) i]..shuffle(_r);
    final comps = [51, 57, 87, 91, 93, 77, 49, 63, 69, 81, 39, 33, 27, 21];
    final odd = _pick(comps);
    return _build('reasoning', 'Odd one out', 'Which one is NOT a prime number?', '$odd', primes.take(3).map((e) => '$e'),
        difficulty: 2, explanation: '$odd = ${_factor(odd)}');
  }

  String _factor(int n) {
    for (var i = 2; i < n; i++) {
      if (n % i == 0) return '$i × ${n ~/ i}';
    }
    return '$n';
  }

  // ─────────────────────────── Path puzzle ───────────────────────────

  Question path(int level) {
    final p = PathPuzzle.generate(level, _r);
    return Question(
      id: 'gen:path:${_n++}:${DateTime.now().microsecondsSinceEpoch}',
      category: 'path',
      topic: '${p.size} × ${p.size} grid',
      prompt: 'Connect 1 to ${p.last} through every square.',
      options: const [],
      answer: 0,
      difficulty: p.size - 3,
      path: p,
    );
  }

  // ─────────────────────────── Focus (Stroop) ───────────────────────────

  static const _inks = <(String, int)>[
    ('Red', 0xFFE5484D),
    ('Blue', 0xFF2F6FED),
    ('Green', 0xFF2E9E57),
    ('Orange', 0xFFF08C00),
    ('Purple', 0xFF8E4EC6),
    ('Pink', 0xFFE5469A),
  ];

  Question focus(int level) {
    final cols = List.of(_inks)..shuffle(_r);
    final word = cols[0];
    // About 1 in 5 are congruent, so you can't just answer "not the word".
    final ink = _r.nextInt(5) == 0 ? word : cols[1];
    final askWord = level >= 2 && _r.nextInt(4) == 0;
    final answer = askWord ? word.$1 : ink.$1;
    final opts = <String>{answer, word.$1, ink.$1};
    for (final c in cols) {
      if (opts.length >= 4) break;
      opts.add(c.$1);
    }
    final list = opts.toList()..shuffle(_r);
    return Question(
      id: 'gen:focus:${_n++}:${DateTime.now().microsecondsSinceEpoch}',
      category: 'focus',
      topic: askWord ? 'Read the word' : 'Name the ink',
      prompt: askWord ? 'Tap the colour the WORD says.' : 'Tap the INK colour, not the word.',
      options: list,
      answer: list.indexOf(answer),
      explanation: 'The word said ${word.$1.toUpperCase()} in ${ink.$1.toLowerCase()} ink.',
      difficulty: askWord ? 3 : 2,
      stroopWord: word.$1.toUpperCase(),
      stroopInk: ink.$2,
    );
  }

  // ─────────────────────────── Languages ───────────────────────────

  String _strip(String w) => w.contains(' (') ? w.substring(0, w.indexOf(' (')) : w;

  Question lang(int level, String code) {
    final l = languageByCode(code);
    final entries = l.words.entries.toList()..shuffle(_r);
    final e = _pickFresh('lang:$code', entries, (x) => x.key, keep: 20);
    entries
      ..remove(e)
      ..insert(0, e);
    final id = 'gen:lang:${_n++}:${DateTime.now().microsecondsSinceEpoch}';
    // Match-the-pairs now and then (more often on harder levels).
    if (entries.length >= 4 && _r.nextInt(level >= 2 ? 3 : 5) == 0) {
      final pairs = [
        for (final p in entries.take(4)) l.reverse ? (_strip(p.value), p.key) : (p.value, p.key),
      ];
      final left = List.generate(4, (i) => i)..shuffle(_r);
      final right = List.generate(4, (i) => i)..shuffle(_r);
      return Question(
        id: id,
        category: 'lang',
        topic: 'Match the pairs',
        prompt: l.reverse ? 'Match each Hindi word to its English meaning.' : 'Match each ${l.name} word to its meaning.',
        options: const [],
        answer: 0,
        difficulty: 2,
        match: MatchTask(pairs: pairs, leftOrder: left, rightOrder: right),
      );
    }
    final others = entries.skip(1).take(3).toList();
    final toEnglish = l.reverse || _r.nextBool();
    if (toEnglish) {
      final opts = [e.key, ...others.map((o) => o.key)]..shuffle(_r);
      return Question(
        id: id,
        category: 'lang',
        topic: l.reverse ? 'English words' : '${l.name} → English',
        prompt: l.reverse ? 'What is “${e.value}” in English?' : 'What does “${e.value}” mean?',
        options: opts,
        answer: opts.indexOf(e.key),
        explanation: '${e.value} = ${e.key}',
        difficulty: level == 0 ? 1 : level,
      );
    }
    final opts = [e.value, ...others.map((o) => o.value)]..shuffle(_r);
    return Question(
      id: id,
      category: 'lang',
      topic: 'English → ${l.name}',
      prompt: 'How do you say “${e.key}” in ${l.name}?',
      options: opts,
      answer: opts.indexOf(e.value),
      explanation: '${e.key} = ${e.value}',
      difficulty: level == 0 ? 1 : level,
    );
  }

  // ─────────────────────────── Kids pictures ───────────────────────────
  // For children who can't read yet (or don't read English): the answer is a picture, a colour or a
  // number. Pictures are emoji, so nothing is downloaded. [hindi] adds the question in Hindi.

  static const _kidThings = <(String, String, String)>[
    ('🐄', 'cow', 'गाय'), ('🐕', 'dog', 'कुत्ते'), ('🐈', 'cat', 'बिल्ली'), ('🐘', 'elephant', 'हाथी'),
    ('🐒', 'monkey', 'बंदर'), ('🐅', 'tiger', 'बाघ'), ('🐎', 'horse', 'घोड़े'), ('🐟', 'fish', 'मछली'),
    ('🐦', 'bird', 'चिड़िया'), ('🐇', 'rabbit', 'खरगोश'), ('🦁', 'lion', 'शेर'), ('🐐', 'goat', 'बकरी'),
    ('🍎', 'apple', 'सेब'), ('🍌', 'banana', 'केले'), ('🥭', 'mango', 'आम'), ('🍇', 'grapes', 'अंगूर'),
    ('🚗', 'car', 'गाड़ी'), ('🚌', 'bus', 'बस'), ('⚽', 'ball', 'गेंद'), ('🌞', 'sun', 'सूरज'),
    ('🌙', 'moon', 'चाँद'), ('⭐', 'star', 'तारे'), ('🌳', 'tree', 'पेड़'), ('🏠', 'house', 'घर'),
  ];
  static const _kidColours = <(String, String, String)>[
    ('🟥', 'red', 'लाल'), ('🟦', 'blue', 'नीले'), ('🟩', 'green', 'हरे'), ('🟨', 'yellow', 'पीले'),
    ('🟧', 'orange', 'नारंगी'), ('🟪', 'purple', 'बैंगनी'), ('⬛', 'black', 'काले'),
  ];
  static const _kidPairs = <(String, String)>[
    ('🐒', '🍌'), ('🐇', '🥕'), ('🐝', '🌸'), ('🐭', '🧀'), ('🐕', '🦴'), ('🐄', '🌿'), ('🐟', '🌊'), ('🐦', '🌳'),
  ];

  Question kidsPicture({bool hindi = false}) {
    final id = 'gen:kids:${_n++}:${DateTime.now().microsecondsSinceEpoch}';
    String ask(String en, String hi) => hindi ? '$en\n$hi' : en;
    Question pick(String topic, String prompt, List<String> opts, String right, String why) {
      opts.shuffle(_r);
      return Question(
        id: id,
        category: 'kids',
        topic: topic,
        prompt: prompt,
        options: opts,
        answer: opts.indexOf(right),
        explanation: why,
        difficulty: 1,
      );
    }

    switch (_r.nextInt(6)) {
      case 0:
        final c = [..._kidColours]..shuffle(_r);
        final t = c.first;
        return pick('Colours', ask('Tap the ${t.$2} one', '${t.$3} रंग पर टैप करो'),
            c.take(4).map((e) => e.$1).toList(), t.$1, '${t.$1} = ${t.$2}');
      case 1:
        final n = _i(1, 6);
        final thing = _kidThings[_r.nextInt(_kidThings.length)].$1;
        final opts = <int>{n};
        while (opts.length < 4) {
          opts.add(_i(1, 8));
        }
        return pick('Counting', '${ask('How many?', 'कितने हैं?')}\n${List.filled(n, thing).join(' ')}',
            opts.map((e) => '$e').toList(), '$n', '$n');
      case 2:
        final t = [..._kidThings]..shuffle(_r);
        return pick('Same picture', '${ask('Find the same one', 'ऐसा ही दूसरा ढूँढो')}\n${t.first.$1}',
            t.take(4).map((e) => e.$1).toList(), t.first.$1, '${t.first.$1} = ${t.first.$2}');
      case 3:
        final all = [..._kidPairs]..shuffle(_r);
        final pairs = all.take(3).toList();
        return Question(
          id: id,
          category: 'kids',
          topic: 'Match the pairs',
          prompt: ask('Who eats what? Match the pairs.', 'कौन क्या खाता है? जोड़ी मिलाओ।'),
          options: const [],
          answer: 0,
          difficulty: 1,
          match: MatchTask(pairs: pairs, leftOrder: [0, 1, 2]..shuffle(_r), rightOrder: [0, 1, 2]..shuffle(_r)),
        );
      default:
        final t = [..._kidThings]..shuffle(_r);
        final x = t.first;
        return pick('Pictures', ask('Tap the ${x.$2}', '${x.$3} पर टैप करो'),
            t.take(4).map((e) => e.$1).toList(), x.$1, '${x.$1} = ${x.$2}');
    }
  }

  // ─────────────────────────── Kids maths ───────────────────────────

  Question kids(int level, {bool hindi = false}) {
    final l = level >= 2 ? 2 : 1;
    // Ages 5 to 7: half the generated questions are pictures.
    if (l == 1 && _r.nextBool()) return kidsPicture(hindi: hindi);
    final id = 'gen:kids:${_n++}:${DateTime.now().microsecondsSinceEpoch}';
    Question q(String topic, String prompt, int ans, {String? why}) {
      final opts = <int>{ans};
      for (final d in [1, -1, 2, -2, 3, 10, -10, 5]..shuffle(_r)) {
        if (opts.length == 4) break;
        if (ans + d >= 0) opts.add(ans + d);
      }
      final list = opts.map((e) => '$e').toList()..shuffle(_r);
      return Question(
        id: id,
        category: 'kids',
        topic: topic,
        prompt: prompt,
        options: list,
        answer: list.indexOf('$ans'),
        explanation: why,
        difficulty: l,
      );
    }

    final kind = _r.nextInt(l == 1 ? 4 : 5);
    if (l == 1) {
      switch (kind) {
        case 0:
          final a = _i(1, 9), b = _i(1, 10 - a);
          return q('Adding', 'What is $a + $b?', a + b, why: '$a + $b = ${a + b}');
        case 1:
          final a = _i(3, 10), b = _i(1, a);
          return q('Taking away', 'What is $a − $b?', a - b, why: '$a − $b = ${a - b}');
        case 2:
          final n = _i(3, 9);
          return q('Counting', 'How many dots?\n${List.filled(n, '●').join(' ')}', n);
        default:
          final a = _i(1, 20);
          var b = _i(1, 20);
          if (b == a) b = a + 1;
          final opts = ['$a', '$b']..shuffle(_r);
          return Question(
            id: id,
            category: 'kids',
            topic: 'Bigger number',
            prompt: 'Which number is bigger?',
            options: opts,
            answer: opts.indexOf('${max(a, b)}'),
            difficulty: 1,
          );
      }
    }
    switch (kind) {
      case 0:
        final a = _i(10, 60), b = _i(5, 39);
        return q('Adding', 'What is $a + $b?', a + b);
      case 1:
        final a = _i(20, 99), b = _i(5, a - 5);
        return q('Taking away', 'What is $a − $b?', a - b);
      case 2:
        final a = _i(2, 10), b = _i(2, 10);
        return q('Times tables', 'What is $a × $b?', a * b, why: '$a × $b = ${a * b}');
      case 3:
        final a = _i(3, 20), c = _i(a + 2, a + 20);
        return q('Missing number', '$a + ? = $c', c - a, why: '$c − $a = ${c - a}');
      default:
        final b = _i(2, 9), ans = _i(2, 10);
        return q('Sharing', 'Share ${b * ans} sweets equally between $b friends. How many each?', ans);
    }
  }

  // ───────────────────────────── Piano ─────────────────────────────

  Question piano(int level) {
    final t = PianoTask.generate(level, _r);
    final prompt = switch (t.mode) {
      PianoMode.note => 'Tap any ${t.label} on the keyboard.',
      PianoMode.ear => 'Listen, then tap the note you heard.',
      PianoMode.chord => 'Play a ${t.label} chord (any 3 keys that make it).',
      PianoMode.melody => 'Watch the keys light up, then play the melody back.',
    };
    return Question(
      id: 'gen:piano:${_n++}:${DateTime.now().microsecondsSinceEpoch}',
      category: 'piano',
      topic: switch (t.mode) {
        PianoMode.note => 'Find the note',
        PianoMode.ear => 'Ear training',
        PianoMode.chord => 'Chords',
        PianoMode.melody => 'Melody memory',
      },
      prompt: prompt,
      options: const [],
      answer: 0,
      difficulty: level == 0 ? 2 : level,
      piano: t,
    );
  }

  // ───────────────────────────── Music ─────────────────────────────

  static const _sharps = ['C', 'C♯', 'D', 'D♯', 'E', 'F', 'F♯', 'G', 'G♯', 'A', 'A♯', 'B'];
  static const _letters = ['C', 'D', 'E', 'F', 'G', 'A', 'B'];
  static const _letterPc = [0, 2, 4, 5, 7, 9, 11];
  static const _strings = [('low E', 4), ('A', 9), ('D', 2), ('G', 7), ('B', 11), ('high E', 4)];
  static const _keys = ['C', 'G', 'D', 'A', 'E', 'B', 'F', 'B♭', 'E♭', 'A♭', 'D♭', 'F♯'];

  int _pc(String note) {
    final base = _letterPc[_letters.indexOf(note[0])];
    var acc = 0;
    for (final ch in note.substring(1).split('')) {
      if (ch == '♯') acc++;
      if (ch == '♭') acc--;
    }
    return (base + acc + 12) % 12;
  }

  /// Spell the note [letterSteps] letters and [semis] semitones above [root].
  String _spell(String root, int letterSteps, int semis) {
    final li = (_letters.indexOf(root[0]) + letterSteps) % 7;
    final letter = _letters[li];
    final target = (_pc(root) + semis) % 12;
    var diff = (target - _letterPc[li] + 12) % 12;
    if (diff > 6) diff -= 12;
    return letter + (diff > 0 ? '♯' * diff : '♭' * -diff);
  }

  List<String> _majorScale(String root) {
    const st = [0, 2, 4, 5, 7, 9, 11];
    return List.generate(7, (i) => _spell(root, i, st[i]));
  }

  Question music(int level) {
    final makers = [_fret, _interval, _triad, _scaleDegree, _keySig, _relMinor];
    return _pickMaker('music', makers)(level == 0 ? _i(1, 3) : level);
  }

  Question _fret(int l) {
    final s = _pick(_strings);
    final fret = _i(1, l == 1 ? 5 : 12);
    final pc = (s.$2 + fret) % 12;
    final ans = _sharps[pc];
    final wrong = [1, -1, 2, 5, -2].map((o) => _sharps[(pc + o + 12) % 12]);
    return _build('music', 'Fretboard', 'Standard tuning: which note is at fret $fret on the ${s.$1} string?', ans, wrong,
        difficulty: l, explanation: '${s.$1 == 'low E' || s.$1 == 'high E' ? 'E' : s.$1} + $fret semitones = $ans');
  }

  static const _intervals = [
    ('minor third', 2, 3),
    ('major third', 2, 4),
    ('perfect fourth', 3, 5),
    ('perfect fifth', 4, 7),
    ('major sixth', 5, 9),
    ('minor seventh', 6, 10),
    ('major second', 1, 2),
  ];

  Question _interval(int l) {
    final root = _pick(['C', 'D', 'E', 'F', 'G', 'A', 'B♭', 'E♭']);
    final iv = _pick(_intervals);
    final ans = _spell(root, iv.$2, iv.$3);
    final wrong = [
      _spell(root, iv.$2, iv.$3 + 1),
      _spell(root, iv.$2, iv.$3 - 1),
      _spell(root, (iv.$2 + 1) % 7, iv.$3 + 2),
      _spell(root, (iv.$2 + 6) % 7, iv.$3 - 2),
    ];
    return _build('music', 'Intervals', 'What note is a ${iv.$1} above $root?', ans, wrong, difficulty: 2);
  }

  Question _triad(int l) {
    final root = _pick(_keys);
    final minor = _r.nextBool();
    String chord(bool m) => [root, _spell(root, 2, m ? 3 : 4), _spell(root, 4, 7)].join(' – ');
    final ans = chord(minor);
    final other = chord(!minor);
    final aug = [root, _spell(root, 2, 4), _spell(root, 4, 8)].join(' – ');
    final sus = [root, _spell(root, 3, 5), _spell(root, 4, 7)].join(' – ');
    return _build('music', 'Chords', 'Which notes make a $root ${minor ? 'minor' : 'major'} chord?', ans, [other, aug, sus],
        difficulty: 2, explanation: minor ? 'Root, minor third, perfect fifth.' : 'Root, major third, perfect fifth.');
  }

  Question _scaleDegree(int l) {
    final root = _pick(_keys);
    final scale = _majorScale(root);
    final deg = _i(2, 7);
    final ans = scale[deg - 1];
    const ord = ['', '1st', '2nd', '3rd', '4th', '5th', '6th', '7th'];
    final wrong = [for (var i = 0; i < 7; i++) if (i != deg - 1) scale[i]]..shuffle(_r);
    return _build('music', 'Scales', 'What is the ${ord[deg]} note of the $root major scale?', ans, wrong,
        difficulty: 3, explanation: '$root major: ${scale.join(' ')}');
  }

  static const _sigs = {
    'C': '0', 'G': '1 sharp', 'D': '2 sharps', 'A': '3 sharps', 'E': '4 sharps', 'B': '5 sharps', 'F♯': '6 sharps',
    'F': '1 flat', 'B♭': '2 flats', 'E♭': '3 flats', 'A♭': '4 flats', 'D♭': '5 flats',
  };

  Question _keySig(int l) {
    final key = _pick(_sigs.keys.toList());
    final ans = _sigs[key]! == '0' ? 'No sharps or flats' : _sigs[key]!;
    final all = _sigs.values.map((v) => v == '0' ? 'No sharps or flats' : v).where((v) => v != ans).toList()..shuffle(_r);
    return _build('music', 'Key signatures', 'How many sharps or flats are in $key major?', ans, all,
        difficulty: 3, explanation: '$key major: ${_majorScale(key).join(' ')}');
  }

  Question _relMinor(int l) {
    final key = _pick(_keys);
    final ans = '${_spell(key, 5, 9)} minor';
    final wrong = ['${_spell(key, 2, 4)} minor', '${_spell(key, 3, 5)} minor', '${_spell(key, 4, 7)} minor', '${_spell(key, 1, 2)} minor'];
    return _build('music', 'Keys', 'What is the relative minor of $key major?', ans, wrong,
        difficulty: 2, explanation: 'The relative minor starts on the 6th degree of the major scale.');
  }

  // ─────────────────────────── Capitals ───────────────────────────

  static const _countries = <(String, String)>[
    ('Afghanistan', 'Kabul'), ('Argentina', 'Buenos Aires'), ('Australia', 'Canberra'), ('Austria', 'Vienna'),
    ('Bangladesh', 'Dhaka'), ('Belgium', 'Brussels'), ('Bhutan', 'Thimphu'), ('Brazil', 'Brasília'),
    ('Canada', 'Ottawa'), ('Chile', 'Santiago'), ('China', 'Beijing'), ('Colombia', 'Bogotá'), ('Cuba', 'Havana'),
    ('Denmark', 'Copenhagen'), ('Egypt', 'Cairo'), ('Ethiopia', 'Addis Ababa'), ('Finland', 'Helsinki'),
    ('France', 'Paris'), ('Germany', 'Berlin'), ('Greece', 'Athens'), ('Hungary', 'Budapest'),
    ('Iceland', 'Reykjavík'), ('India', 'New Delhi'), ('Iran', 'Tehran'), ('Iraq', 'Baghdad'),
    ('Ireland', 'Dublin'), ('Italy', 'Rome'), ('Japan', 'Tokyo'), ('Kenya', 'Nairobi'), ('Maldives', 'Malé'),
    ('Mexico', 'Mexico City'), ('Mongolia', 'Ulaanbaatar'), ('Morocco', 'Rabat'), ('Myanmar', 'Naypyidaw'),
    ('Nepal', 'Kathmandu'), ('New Zealand', 'Wellington'), ('Nigeria', 'Abuja'), ('North Korea', 'Pyongyang'),
    ('Norway', 'Oslo'), ('Pakistan', 'Islamabad'), ('Peru', 'Lima'), ('Philippines', 'Manila'),
    ('Poland', 'Warsaw'), ('Portugal', 'Lisbon'), ('Qatar', 'Doha'), ('Russia', 'Moscow'),
    ('Saudi Arabia', 'Riyadh'), ('South Korea', 'Seoul'), ('Spain', 'Madrid'),
    ('Sweden', 'Stockholm'), ('Switzerland', 'Bern'), ('Thailand', 'Bangkok'), ('Turkey', 'Ankara'),
    ('United Arab Emirates', 'Abu Dhabi'), ('Ukraine', 'Kyiv'), ('United Kingdom', 'London'),
    ('United States', 'Washington, D.C.'), ('Vietnam', 'Hanoi'), ('Zimbabwe', 'Harare'), ('Ghana', 'Accra'),
    ('Tanzania', 'Dodoma'), ('Uganda', 'Kampala'), ('Kazakhstan', 'Astana'), ('Uzbekistan', 'Tashkent'),
    ('Turkmenistan', 'Ashgabat'), ('Kyrgyzstan', 'Bishkek'), ('Tajikistan', 'Dushanbe'), ('Azerbaijan', 'Baku'),
    ('Armenia', 'Yerevan'), ('Georgia', 'Tbilisi'), ('Jordan', 'Amman'), ('Lebanon', 'Beirut'),
    ('Syria', 'Damascus'), ('Oman', 'Muscat'), ('Kuwait', 'Kuwait City'), ('Bahrain', 'Manama'),
    ('Libya', 'Tripoli'), ('Tunisia', 'Tunis'), ('Algeria', 'Algiers'), ('Sudan', 'Khartoum'),
    ('Senegal', 'Dakar'), ('Venezuela', 'Caracas'), ('Ecuador', 'Quito'), ('Paraguay', 'Asunción'),
    ('Uruguay', 'Montevideo'), ('Jamaica', 'Kingston'), ('Czechia', 'Prague'), ('Slovakia', 'Bratislava'),
    ('Romania', 'Bucharest'), ('Bulgaria', 'Sofia'), ('Serbia', 'Belgrade'), ('Croatia', 'Zagreb'),
    ('Slovenia', 'Ljubljana'), ('Albania', 'Tirana'), ('North Macedonia', 'Skopje'), ('Lithuania', 'Vilnius'),
    ('Latvia', 'Riga'), ('Estonia', 'Tallinn'), ('Belarus', 'Minsk'), ('Malta', 'Valletta'), ('Cyprus', 'Nicosia'),
    ('Laos', 'Vientiane'), ('Cambodia', 'Phnom Penh'), ('Brunei', 'Bandar Seri Begawan'),
    ('Papua New Guinea', 'Port Moresby'), ('Fiji', 'Suva'), ('Madagascar', 'Antananarivo'),
    ('Mauritius', 'Port Louis'), ('Angola', 'Luanda'), ('Mozambique', 'Maputo'), ('Zambia', 'Lusaka'),
    ('Botswana', 'Gaborone'), ('Namibia', 'Windhoek'), ('Rwanda', 'Kigali'), ('Somalia', 'Mogadishu'),
    ('Cameroon', 'Yaoundé'), ('Mali', 'Bamako'), ('Niger', 'Niamey'), ('Chad', 'N’Djamena'),
    ('Costa Rica', 'San José'), ('Panama', 'Panama City'), ('Guatemala', 'Guatemala City'),
    ('Honduras', 'Tegucigalpa'), ('Nicaragua', 'Managua'), ('Haiti', 'Port-au-Prince'),
    ('Dominican Republic', 'Santo Domingo'), ('Bahamas', 'Nassau'), ('Sri Lanka', 'Sri Jayawardenepura Kotte'),
    ('Malaysia', 'Kuala Lumpur'), ('Singapore', 'Singapore'), ('Netherlands', 'Amsterdam'),
  ];

  static const _states = <(String, String)>[
    ('Arunachal Pradesh', 'Itanagar'), ('Assam', 'Dispur'), ('Bihar', 'Patna'), ('Chhattisgarh', 'Raipur'),
    ('Goa', 'Panaji'), ('Gujarat', 'Gandhinagar'), ('Haryana', 'Chandigarh'), ('Himachal Pradesh', 'Shimla'),
    ('Jharkhand', 'Ranchi'), ('Karnataka', 'Bengaluru'), ('Kerala', 'Thiruvananthapuram'),
    ('Madhya Pradesh', 'Bhopal'), ('Maharashtra', 'Mumbai'), ('Manipur', 'Imphal'), ('Meghalaya', 'Shillong'),
    ('Mizoram', 'Aizawl'), ('Nagaland', 'Kohima'), ('Odisha', 'Bhubaneswar'), ('Punjab', 'Chandigarh'),
    ('Rajasthan', 'Jaipur'), ('Sikkim', 'Gangtok'), ('Tamil Nadu', 'Chennai'), ('Telangana', 'Hyderabad'),
    ('Tripura', 'Agartala'), ('Uttar Pradesh', 'Lucknow'), ('West Bengal', 'Kolkata'),
    ('Lakshadweep', 'Kavaratti'), ('Ladakh', 'Leh'),
  ];

  Question capitals(int level) {
    // Indian state capitals only for people on India time (and rarely for others), like the GK region mix.
    final onIndiaTime = DateTime.now().timeZoneOffset == const Duration(hours: 5, minutes: 30);
    final indian = _r.nextInt(onIndiaTime ? 3 : 12) == 0;
    final table = indian ? _states : _countries;
    final row = _pickFresh(indian ? 'cap-in' : 'cap', table, (e) => e.$1, keep: 20);
    final others = (List.of(table)..shuffle(_r)).where((e) => e.$2 != row.$2 && e.$1 != row.$1).toList();
    final reverse = !indian && _r.nextInt(3) == 0;
    if (reverse) {
      return _build('geo', 'Capitals', '${row.$2} is the capital of which country?', row.$1, others.map((e) => e.$1),
          difficulty: 2);
    }
    final kind = indian ? (row.$1 == 'Lakshadweep' || row.$1 == 'Ladakh' ? 'Union Territory' : 'state') : 'country';
    return _build('geo', 'Capitals', 'What is the capital of ${row.$1}${indian ? ' ($kind)' : ''}?', row.$2,
        others.map((e) => e.$2), difficulty: 2);
  }

  // ── Science: chemical elements ──

  static const _elements = [
    ('Hydrogen', 'H', 1), ('Helium', 'He', 2), ('Lithium', 'Li', 3), ('Carbon', 'C', 6), ('Nitrogen', 'N', 7),
    ('Oxygen', 'O', 8), ('Fluorine', 'F', 9), ('Neon', 'Ne', 10), ('Sodium', 'Na', 11), ('Magnesium', 'Mg', 12),
    ('Aluminium', 'Al', 13), ('Silicon', 'Si', 14), ('Phosphorus', 'P', 15), ('Sulfur', 'S', 16),
    ('Chlorine', 'Cl', 17), ('Argon', 'Ar', 18), ('Potassium', 'K', 19), ('Calcium', 'Ca', 20),
    ('Titanium', 'Ti', 22), ('Chromium', 'Cr', 24), ('Manganese', 'Mn', 25), ('Iron', 'Fe', 26),
    ('Cobalt', 'Co', 27), ('Nickel', 'Ni', 28), ('Copper', 'Cu', 29), ('Zinc', 'Zn', 30), ('Bromine', 'Br', 35),
    ('Silver', 'Ag', 47), ('Tin', 'Sn', 50), ('Iodine', 'I', 53), ('Platinum', 'Pt', 78), ('Gold', 'Au', 79),
    ('Mercury', 'Hg', 80), ('Lead', 'Pb', 82), ('Uranium', 'U', 92),
  ];

  /// Element symbols both ways, and atomic numbers for the first 20.
  Question science(int level) {
    final e = _pickFresh('elements', _elements, (x) => x.$1, keep: 20);
    final others = (List.of(_elements)..shuffle(_r)).where((x) => x.$1 != e.$1).toList();
    final ways = [0, 1, if (e.$3 <= 20) 2];
    return switch (ways[_r.nextInt(ways.length)]) {
      0 => _build('science', 'Elements', 'What is the chemical symbol for ${e.$1.toLowerCase()}?', e.$2,
          others.map((x) => x.$2), difficulty: e.$3 <= 20 ? 1 : 2),
      1 => _build('science', 'Elements', 'Which element has the symbol ${e.$2}?', e.$1, others.map((x) => x.$1),
          difficulty: e.$3 <= 20 ? 1 : 2),
      _ => _build('science', 'Elements', 'What is the atomic number of ${e.$1.toLowerCase()}?', '${e.$3}',
          {for (final d in [-2, -1, 1, 2, 3]) if (e.$3 + d > 0) '${e.$3 + d}'}.toList()..shuffle(_r),
          explanation: 'The atomic number is the number of protons.', difficulty: 2),
    };
  }

  // ── Tech: number bases and units ──

  /// Binary, hex and storage units: computed, so always correct and never run out.
  Question tech(int level) {
    final kind = _pickMaker('tech', [0, 1, 2, 3]);
    switch (kind) {
      case 0:
        final n = 3 + _r.nextInt(level >= 2 ? 60 : 28);
        final b = n.toRadixString(2);
        return _build('tech', 'Number systems', 'What is the binary number $b in decimal?', '$n',
            {for (final d in [-2, -1, 1, 2, 4, -4]) if (n + d > 0) '${n + d}'}.toList()..shuffle(_r), difficulty: 2);
      case 1:
        final n = 2 + _r.nextInt(level >= 2 ? 60 : 30);
        final right = n.toRadixString(2);
        final wrong = {for (final d in [-1, 1, 2, -2, 3]) if (n + d > 0 && n + d != n) (n + d).toRadixString(2)};
        return _build('tech', 'Number systems', 'What is $n in binary?', right, wrong.toList()..shuffle(_r),
            difficulty: 2);
      case 2:
        final n = 16 + _r.nextInt(240);
        final hex = n.toRadixString(16).toUpperCase();
        return _build('tech', 'Number systems', 'What is the hexadecimal number $hex in decimal?', '$n',
            {for (final d in [-16, 16, -1, 1, 10]) if (n + d > 0) '${n + d}'}.toList()..shuffle(_r),
            explanation: 'Each hex digit is worth 16 times the one to its right.', difficulty: 3);
      default:
        final facts = [
          ('How many bits are in a byte?', '8', ['4', '16', '10']),
          ('How many different values can one byte hold?', '256', ['255', '128', '512']),
          ('How many bytes are in a kibibyte (KiB)?', '1024', ['1000', '512', '2048']),
          ('What is the largest number 4 bits can hold?', '15', ['16', '8', '7']),
          ('How many values can 10 bits hold?', '1024', ['1000', '512', '100']),
          ('What is 2 to the power 8?', '256', ['128', '512', '64']),
        ];
        final f = _pickFresh('techfacts', facts, (x) => x.$1, keep: 4);
        return _build('tech', 'Number systems', f.$1, f.$2, f.$3, difficulty: 1);
    }
  }
}
