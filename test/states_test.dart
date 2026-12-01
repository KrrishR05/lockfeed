import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lockfeed/data/bank.dart';
import 'package:lockfeed/data/states.dart';
import 'package:lockfeed/data/store.dart';
import 'package:lockfeed/pro/pro.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('every listed state has its own well-formed question set', () {
    final list = (jsonDecode(File('assets/q/states.json').readAsStringSync()) as List).cast<Map<String, dynamic>>();
    final byState = <String, int>{};
    final ids = <String>{};
    for (final q in list) {
      final opts = (q['o'] as List).cast<String>();
      expect(opts.length, 4, reason: q['id'] as String);
      expect(opts.toSet().length, 4, reason: 'duplicate option in ${q['id']}');
      expect(q['a'], inInclusiveRange(0, 3));
      expect((q['q'] as String).trim(), isNotEmpty);
      expect(ids.add(q['id'] as String), isTrue, reason: 'duplicate id ${q['id']}');
      byState[q['s'] as String] = (byState[q['s'] as String] ?? 0) + 1;
    }
    for (final (code, _) in kStates) {
      expect(byState[code] ?? 0, greaterThanOrEqualTo(50), reason: code);
    }
    expect(byState.keys.toSet(), kStates.map((s) => s.$1).toSet());
  });

  test('the bank serves questions about the chosen state only', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    QuestionBank.homeState = null;
    final bank = await QuestionBank.load();
    expect(bank.count('state'), 0);
    expect(bank.hasContent('state'), isFalse);
    QuestionBank.homeState = 'kl';
    expect(bank.count('state'), greaterThanOrEqualTo(30));
    for (var i = 0; i < 20; i++) {
      final q = bank.nextIn('state', difficulty: 0, seen: const {});
      expect(q.topic, 'Kerala');
      expect(q.category, 'state');
    }
    expect(bank.stateSets, kStates.length);
  });

  test('State PSC is an exam topic that can be the free pick', () {
    expect(categoryNeedsPro('state'), isTrue);
    expect(categoryFreeChoice('state'), isTrue);
  });

  test('grace period after Pro ends counts down and ends', () async {
    SharedPreferences.setMockInitialValues({});
    final s = await Store.load();
    expect(s.inGrace, isFalse);
    await s.setGraceUntil(DateTime.now().add(const Duration(days: kGraceDays)).millisecondsSinceEpoch);
    expect(s.inGrace, isTrue);
    expect(s.graceDaysLeft, kGraceDays);
    await s.setGraceUntil(DateTime.now().subtract(const Duration(minutes: 1)).millisecondsSinceEpoch);
    expect(s.inGrace, isFalse);
    expect(s.graceDaysLeft, 0);
    expect(kFreeAppLimit, 3);
  });
}
