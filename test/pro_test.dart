import 'package:flutter_test/flutter_test.dart';
import 'package:lockfeed/data/store.dart';
import 'package:lockfeed/pro/pro.dart';
import 'package:lockfeed/pro/pro_status.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<Store> fresh([Map<String, Object> values = const {}]) async {
    SharedPreferences.setMockInitialValues(values);
    return Store.load();
  }

  test('starting Pro marks it, ending Pro queues the recap once', () async {
    final s = await fresh();
    expect(s.proEver, isFalse);
    await s.setPro(true, since: DateTime.now().millisecondsSinceEpoch, via: 'trial', renews: true);
    expect(s.pro, isTrue);
    expect(s.proEver, isTrue);
    expect(s.trialDay, 1);
    await s.setPro(false);
    expect(s.pro, isFalse);
    expect(s.proEndedPending, isTrue);
    await s.ackProEnded();
    expect(s.proEndedPending, isFalse);
    // Setting Pro off again (already off) must not re-queue the recap.
    await s.setPro(false);
    expect(s.proEndedPending, isFalse);
  });

  test('free-month day counter', () async {
    final day10 = DateTime.now().subtract(const Duration(days: 9)).millisecondsSinceEpoch;
    final s = await fresh({'pro': true, 'pro_via': 'trial', 'pro_since': day10});
    expect(s.trialDay, 10);
    final over = DateTime.now().subtract(const Duration(days: kTrialDays + 3)).millisecondsSinceEpoch;
    final t = await fresh({'pro': true, 'pro_via': 'trial', 'pro_since': over});
    expect(t.trialDay, isNull); // past the free month: now a paying subscriber
    final u = await fresh({'pro': true, 'pro_via': '49', 'pro_since': day10});
    expect(u.trialDay, isNull); // a paid first month isn't "free month"
  });

  test('recap lists only what Pro really did', () async {
    final s = await fresh({'pro_questions': 1, 'pro_detox_min': 90, 'paused_apps': ['a', 'b']});
    expect(proRecap(s), ['1 Pro question answered', '1.5 hours of detox', '2 more apps protected']);
    final empty = await fresh();
    expect(proRecap(empty), isEmpty);
  });

  test('Pro topics drop out for free users but the choice is kept', () async {
    final s = await fresh({'interests': ['jee', 'gk', 'neet']});
    expect(s.allowedInterests, ['gk']);
    await s.setPro(true);
    expect(s.allowedInterests, ['jee', 'gk', 'neet']);
  });
}
