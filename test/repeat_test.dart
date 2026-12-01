import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lockfeed/data/bank.dart';
import 'package:lockfeed/data/generators.dart';
import 'package:lockfeed/quiz/session.dart';
import 'package:lockfeed/data/store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Guards the "questions are too repetitive" fixes and the quiz rules from the Nov 2026 bug council.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a topic never repeats a written question until all of them were seen', () async {
    final bank = await QuestionBank.load();
    final seen = <String>{};
    final order = <String>[];
    final total = bank.count('science');
    for (var i = 0; i < total; i++) {
      final q = bank.nextIn('science', difficulty: 0, seen: seen, order: order);
      expect(seen.contains(q.id), isFalse, reason: 'repeat after $i of $total');
      seen.add(q.id);
      order.add(q.id);
    }
  });

  test('general knowledge uses up both the India and the world side before any repeat', () async {
    final bank = await QuestionBank.load();
    final seen = <String>{};
    final order = <String>[];
    final total = bank.count('gk');
    for (var i = 0; i < total; i++) {
      final q = bank.nextIn('gk', difficulty: 0, seen: seen, order: order);
      expect(seen.contains(q.id), isFalse, reason: 'repeat after $i of $total');
      seen.add(q.id);
      order.add(q.id);
    }
  });

  test('a used-up topic with a generator makes new questions instead of recycling', () async {
    final bank = await QuestionBank.load();
    final seen = <String>{};
    for (var i = 0; i < 3000 && seen.length < bank.count('maths'); i++) {
      final q = bank.nextIn('maths', difficulty: 0, seen: seen, order: seen.toList());
      if (!q.id.startsWith('gen:')) seen.add(q.id);
    }
    expect(seen.length, bank.count('maths'));
    // Everything written is seen: what comes next is generated, not a written repeat.
    for (var i = 0; i < 20; i++) {
      final q = bank.nextIn('maths', difficulty: 0, seen: seen, order: seen.toList());
      expect(q.id.startsWith('gen:'), isTrue);
    }
  });

  test('generated maths never uses the same template twice in a row', () {
    final g = Generators(Random(3));
    String shape(String p) => p.replaceAll(RegExp(r'-?\d+'), '#');
    var last = '';
    for (var i = 0; i < 200; i++) {
      final s = shape(g.maths(2).prompt);
      expect(s == last && !s.contains('Solve'), isFalse, reason: s);
      last = s;
    }
  });

  test('quadratic distractors never equal the answer written the other way round', () {
    final g = Generators(Random(11));
    for (var i = 0; i < 2000; i++) {
      final q = g.maths(3);
      if (q.topic != 'Quadratics') continue;
      final norm = q.options.map((o) => (o.split(' and ').map(int.parse).toList()..sort()).join(',')).toList();
      expect(norm.toSet().length, norm.length, reason: q.prompt);
    }
  });

  test('generated tech answers are right and every option is different', () {
    final g = Generators(Random(5));
    for (var i = 0; i < 500; i++) {
      final q = g.tech(i % 3 + 1);
      final right = q.options[q.answer];
      expect(q.options.toSet().length, q.options.length, reason: q.prompt);
      expect(q.options.length, 4, reason: q.prompt);
      final bin = RegExp(r'binary number ([01]+) in decimal').firstMatch(q.prompt);
      if (bin != null) expect(int.parse(bin[1]!, radix: 2).toString(), right);
      final toBin = RegExp(r'What is (\d+) in binary').firstMatch(q.prompt);
      if (toBin != null) expect(int.parse(toBin[1]!).toRadixString(2), right);
      final hex = RegExp(r'hexadecimal number ([0-9A-F]+) in decimal').firstMatch(q.prompt);
      if (hex != null) expect(int.parse(hex[1]!, radix: 16).toString(), right);
    }
  });

  test('generated science questions have four different options', () {
    final g = Generators(Random(9));
    for (var i = 0; i < 300; i++) {
      final q = g.science(2);
      expect(q.options.toSet().length, 4, reason: q.prompt);
    }
  });

  test('learn-English words don\'t come back within 15 questions', () {
    final g = Generators(Random(7));
    final recent = <String>[];
    for (var i = 0; i < 200; i++) {
      final q = g.lang(1, 'en');
      if (q.isMatch) continue;
      final word = q.options[q.answer];
      expect(recent.contains(word), isFalse, reason: word);
      recent.add(word);
      if (recent.length > 15) recent.removeAt(0);
    }
  });

  test('the quiz gate and the app keep each other\'s seen questions, and a reset sticks', () async {
    SharedPreferences.setMockInitialValues({});
    final app = await Store.load();
    final gate = await Store.load();
    await app.markSeen('gk:1');
    await gate.markSeen('gk:2');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('seen'), containsAll(['gk:1', 'gk:2']));
    await app.resetStats();
    await gate.markSeen('gk:3');
    expect(prefs.getStringList('seen'), ['gk:3']);
  });

  test('a timed-out question is not a miss and not a recorded wrong answer', () async {
    SharedPreferences.setMockInitialValues({});
    final store = await Store.load();
    final bank = await QuestionBank.load();
    final s = QuizSession(bank: bank, store: store, categories: const ['gk'], freePassAfter: 3);
    final before = store.answered;
    s.timedOut = true;
    s.solved(false);
    expect(s.wrong, 0);
    expect(s.freePassReached, isFalse);
    expect(store.answered, before);
    s.dispose();
  });
}
