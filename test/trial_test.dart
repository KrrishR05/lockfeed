import 'package:flutter_test/flutter_test.dart';
import 'package:lockfeed/data/store.dart';
import 'package:lockfeed/pro/pro.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<Store> fresh([Map<String, Object> values = const {}]) async {
    SharedPreferences.setMockInitialValues(values);
    return Store.load();
  }

  test('Pro is the Google Play subscription (its free month included)', () async {
    final s = await fresh();
    expect(s.hasPro, isFalse);
    await s.setPro(true, since: DateTime.now().millisecondsSinceEpoch, via: 'trial', renews: true);
    expect(s.hasPro, isTrue);
    expect(s.trialDay, 1);
  });

  test('the free plan keeps the first exam topic picked', () async {
    final s = await fresh({'interests': ['gk', 'neet', 'jee']});
    expect(s.allowedInterests, ['gk']);
    await s.ensureFreeTopic();
    expect(s.freeTopic, 'neet');
    expect(s.allowedInterests, ['gk', 'neet']);
    expect(s.topicOpen('neet'), isTrue);
    expect(s.topicOpen('jee'), isFalse);
    expect(s.topicOpen('piano'), isFalse);
    expect(s.topicOpen('chess'), isTrue);
  });

  test('only exam topics can be the free pick', () {
    expect(categoryFreeChoice('jee'), isTrue);
    expect(categoryFreeChoice('upsc'), isTrue);
    expect(categoryFreeChoice('tech'), isTrue);
    expect(categoryFreeChoice('piano'), isFalse);
    expect(categoryFreeChoice('kids'), isFalse);
  });

  test('switching the free topic waits a week', () async {
    final s = await fresh();
    await s.setFreeTopic('jee');
    expect(s.freeTopicSwitchIn, kFreeTopicSwitchDays);
    final old = DateTime.now().subtract(const Duration(days: kFreeTopicSwitchDays + 1)).millisecondsSinceEpoch;
    final t = await fresh({'free_topic': 'jee', 'free_topic_at': old});
    expect(t.freeTopicSwitchIn, 0);
    final auto = await fresh({'free_topic': 'jee', 'free_topic_at': 0});
    expect(auto.freeTopicSwitchIn, 0); // auto-assigned: may be changed right away
  });
}
