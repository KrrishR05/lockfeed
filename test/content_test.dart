import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lockfeed/app/native.dart';
import 'package:lockfeed/data/chess.dart';
import 'package:lockfeed/data/exams.dart';
import 'package:lockfeed/data/generators.dart';
import 'package:lockfeed/data/models.dart';
import 'package:lockfeed/data/path_puzzle.dart';
import 'package:lockfeed/data/piano.dart';
import 'package:lockfeed/data/vocab.dart';
import 'package:lockfeed/pro/pro.dart';

void _check(Question q) {
  expect(q.options.length, greaterThanOrEqualTo(3), reason: q.prompt);
  expect(q.options.toSet().length, q.options.length, reason: 'duplicate options: ${q.prompt} ${q.options}');
  expect(q.answer, inInclusiveRange(0, q.options.length - 1), reason: q.prompt);
}

String _boardFen(ChessBoard b) {
  final rows = <String>[];
  for (var r = 7; r >= 0; r--) {
    var row = '', empty = 0;
    for (var f = 0; f < 8; f++) {
      final p = b.squares[r * 8 + f];
      if (p == null) {
        empty++;
      } else {
        if (empty > 0) row += '$empty';
        empty = 0;
        row += p;
      }
    }
    if (empty > 0) row += '$empty';
    rows.add(row);
  }
  return rows.join('/');
}

void main() {
  test('app move logic matches python-chess for every puzzle line', () {
    final cases = jsonDecode(File('test/fixtures/chess_expect.json').readAsStringSync()) as List;
    for (final e in cases) {
      final b = ChessBoard.fromFen(e['f'] as String);
      for (final m in (e['moves'] as List).cast<String>()) {
        b.apply(m);
      }
      expect(_boardFen(b), e['after'], reason: '${e['f']} ${e['moves']}');
    }
  });

  test('path puzzles are always solvable under the app rules', () {
    final r = Random(7);
    for (var i = 0; i < 900; i++) {
      final p = PathPuzzle.generate(i % 4, r);
      expect(p.solution.toSet().length, p.cells);
      final walk = <int>[];
      for (final c in p.solution) {
        expect(p.canStep(walk, c), isTrue, reason: 'size ${p.size} step ${walk.length}');
        walk.add(c);
      }
      expect(p.isSolved(walk), isTrue);
      // Numbers 1..n appear exactly once.
      expect(p.numbers.values.toSet(), {for (var k = 1; k <= p.last; k++) k});
    }
  });

  test('path rules reject bad moves', () {
    final p = PathPuzzle.generate(1, Random(3));
    final one = p.cellOf(1);
    expect(p.canStep([], one), isTrue);
    expect(p.canStep([], p.cellOf(2)), isFalse);
    // Jumping to a non-adjacent cell is not allowed.
    final far = List.generate(p.cells, (i) => i).firstWhere((c) => c != one && !p.adjacent(one, c));
    expect(p.canStep([one], far), isFalse);
  });

  test('focus (Stroop) questions are well formed', () {
    final g = Generators(Random(5));
    for (var i = 0; i < 2000; i++) {
      final q = g.focus(i % 4);
      _check(q);
      expect(q.stroopWord, isNotNull);
      expect(q.stroopInk, isNotNull);
    }
  });

  test('language questions are valid for every language, incl. match-the-pairs', () {
    final g = Generators(Random(12));
    for (final l in kLanguages) {
      var matches = 0;
      for (var i = 0; i < 400; i++) {
        final q = g.lang(i % 4, l.code);
        if (q.isMatch) {
          matches++;
          final m = q.match!;
          expect(m.pairs.length, 4);
          expect(m.pairs.map((p) => p.$2).toSet().length, 4, reason: 'duplicate meanings in ${l.code}');
          expect(m.leftOrder.toSet(), {0, 1, 2, 3});
        } else {
          _check(q);
        }
      }
      expect(matches, greaterThan(20), reason: 'match-the-pairs should appear for ${l.code}');
    }
    // Every vocabulary list has unique translations so options never repeat.
    for (final l in kLanguages) {
      expect(l.words.values.toSet().length, l.words.length, reason: l.code);
    }
  });

  test('kids maths has a correct, non-negative answer', () {
    final g = Generators(Random(21));
    for (var i = 0; i < 3000; i++) {
      final q = g.kids(1 + i % 2);
      if (q.options.isEmpty) continue; // match-the-pairs picture task has no options
      expect(q.options.toSet().length, q.options.length);
      expect(q.answer, inInclusiveRange(0, q.options.length - 1));
      final n = int.tryParse(q.options[q.answer]);
      if (n != null) expect(n, greaterThanOrEqualTo(0)); // picture questions have emoji answers
    }
  });

  test('detox countdown never overflows', () {
    final until = DateTime.now().add(const Duration(hours: 1, minutes: 24)).millisecondsSinceEpoch;
    final left = LockConfig(detoxUntil: until).detoxLeft;
    expect(left.inMinutes, inInclusiveRange(83, 84));
    expect(const LockConfig(detoxUntil: 0).detoxLeft, Duration.zero);
  });

  test('piano tasks stay on the keyboard and are solvable', () {
    final r = Random(9);
    for (var i = 0; i < 3000; i++) {
      final t = PianoTask.generate(i % 4, r);
      expect(t.notes, isNotEmpty);
      for (final n in t.notes) {
        expect(n, inInclusiveRange(kPianoLow, kPianoHigh));
      }
      if (t.mode == PianoMode.chord) expect(t.pitchClasses.length, 3);
      if (t.mode == PianoMode.melody) expect(t.notes.length, greaterThanOrEqualTo(4));
    }
  });

  test('scratch card draw: ₹29, ₹39 or no prize, at the stated odds', () {
    final r = Random(1);
    final counts = <String, int>{};
    for (var i = 0; i < 20000; i++) {
      final g = drawGift(r);
      counts[g?.key ?? kNoPrizeKey] = (counts[g?.key ?? kNoPrizeKey] ?? 0) + 1;
    }
    expect(counts.keys.toSet(), {'29', '39', kNoPrizeKey});
    expect(counts['29']! / 20000, closeTo(0.2, 0.02));
    expect(counts['39']! / 20000, closeTo(0.4, 0.02));
    expect(counts[kNoPrizeKey]! / 20000, closeTo(0.4, 0.02));
    expect(giftOddsLine(), '₹29: 1 in 5 · ₹39: 2 in 5 · No prize: 2 in 5');
  });

  test('generators always produce valid questions', () {
    final g = Generators(Random(1));
    for (var i = 0; i < 4000; i++) {
      final level = i % 4;
      _check(g.maths(level));
      _check(g.reasoning(level));
      _check(g.music(level));
      _check(g.capitals(level));
    }
  });

  test('music spelling is enharmonically correct', () {
    final g = Generators(Random(3));
    for (var i = 0; i < 500; i++) {
      final q = g.music(3);
      if (q.topic == 'Scales') {
        final scale = q.explanation!.split(': ')[1].split(' ');
        // A major scale uses each letter exactly once.
        expect(scale.map((n) => n[0]).toSet().length, 7, reason: q.explanation);
      }
    }
  });

  test('authored banks parse and answers are in range', () {
    for (final f in Directory('assets/q').listSync().whereType<File>()) {
      final list = jsonDecode(f.readAsStringSync()) as List;
      expect(list, isNotEmpty);
      if (f.path.endsWith('chess.json')) {
        for (final e in list) {
          final p = ChessPuzzle.fromJson(e as Map<String, dynamic>);
          final b = ChessBoard.fromFen(p.fen);
          for (final s in p.steps) {
            expect(s.legal, containsAll(s.accepted));
            b.apply(s.accepted.first);
            if (s.reply != null) b.apply(s.reply!);
          }
        }
        continue;
      }
      for (final e in list) {
        final m = e as Map<String, dynamic>;
        expect((m['a'] as int) < (m['o'] as List).length, isTrue);
      }
    }
  });

  test('daily challenge: same solvable puzzle for everyone, size by weekday', () {
    final fri = DateTime(2026, 10, 30, 9), friLater = DateTime(2026, 10, 30, 23, 59), sat = DateTime(2026, 10, 31);
    expect(dailyNumber(DateTime(2026, 10, 23)), 1);
    final a = dailyPuzzle(fri), b = dailyPuzzle(friLater);
    expect(a.solution, b.solution);
    expect(a.numbers, b.numbers);
    expect(a.size, 5);
    expect(dailyPuzzle(sat).size, 6);
    expect(dailyPuzzle(sat).solution, isNot(a.solution));
    for (var d = 0; d < 30; d++) {
      final p = dailyPuzzle(DateTime(2026, 11, 1).add(Duration(days: d)));
      expect(p.isSolved(p.solution), isTrue);
    }
  });

  test('exam targets rise as the exam gets closer', () {
    expect(dailyTarget(200), 15);
    expect(dailyTarget(60), 25);
    expect(dailyTarget(5), 35);
    expect(examById('neet').topics, contains('neet'));
    expect(examById('missing').id, 'other');
  });

  test('gift draw only uses offers Play can honour', () {
    final only29 = kGiftOffers.where((g) => g.key == '29').toList();
    for (var i = 0; i < 200; i++) {
      expect(drawGift(Random(i), only29)?.key, isNot('39'));
    }
    // No offers in Play: always "Better luck next time", never a prize checkout can't honour.
    for (var i = 0; i < 50; i++) {
      expect(drawGift(Random(i), const []), isNull);
    }
    // The retired ₹49 result no longer resolves, so that person gets a fresh card.
    expect(giftByKey('49'), isNull);
    expect(giftByKey(kNoPrizeKey), isNull);
    expect(giftByKey('39')?.offerId, 'first-month-39');
    // Labels follow Play's real price (India charges ₹40 for the ₹39 offer).
    expect(giftPrice(kGiftOffers[1], '₹40.00'), '₹40');
    expect(giftPrice(kGiftOffers[1], null), '₹39');
  });}
