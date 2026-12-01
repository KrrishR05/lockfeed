import 'package:flutter_test/flutter_test.dart';
import 'package:lockfeed/data/insights.dart';

void main() {
  final now = DateTime(2026, 11, 4, 12); // a Wednesday
  String k(int ago) {
    final d = now.subtract(Duration(days: ago));
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  InsightData data({
    Map<String, int>? reels,
    List<int>? hours,
    Map<String, int>? correct,
    int exits = 0,
  }) =>
      InsightData(
        reelsByDay: reels ?? {},
        reelHours: hours ?? List.filled(24, 0),
        usageHours: List.filled(24, 0),
        correctByDay: correct ?? {},
        exits: exits,
        now: now,
      );

  test('no data, no insights (and nothing invented)', () {
    expect(buildInsights(data()), isEmpty);
    expect(insightOfTheDay(const [], now), isNull);
  });

  test('finds the danger hours', () {
    final h = List.filled(24, 1);
    h[23] = 30;
    h[0] = 25;
    final out = buildInsights(data(hours: h));
    final i = out.firstWhere((x) => x.id == 'danger_hours');
    expect(i.title, contains('11 pm to 1 am'));
  });

  test('says nothing about danger hours when scrolling is spread out', () {
    final out = buildInsights(data(hours: List.filled(24, 5)));
    expect(out.where((x) => x.id == 'danger_hours'), isEmpty);
  });

  test('learning effect only when it is really there', () {
    final reels = <String, int>{};
    final correct = <String, int>{};
    for (var i = 0; i < 8; i++) {
      final learned = i.isEven;
      reels[k(i)] = learned ? 12 : 30;
      correct[k(i)] = learned ? 9 : 1;
    }
    final i = buildInsights(data(reels: reels, correct: correct)).firstWhere((x) => x.id == 'learning_effect');
    expect(i.title, contains('60% less'));
    expect(i.good, isTrue);
    // Opposite pattern: no claim.
    final flipped = {for (final e in correct.entries) e.key: 10 - e.value};
    expect(buildInsights(data(reels: reels, correct: flipped)).where((x) => x.id == 'learning_effect'), isEmpty);
  });

  test('week over week, both directions', () {
    final down = <String, int>{for (var i = 0; i < 7; i++) k(i): 10, for (var i = 7; i < 14; i++) k(i): 20};
    expect(buildInsights(data(reels: down)).any((x) => x.id == 'week_down' && x.title.contains('50%')), isTrue);
    final up = <String, int>{for (var i = 0; i < 7; i++) k(i): 20, for (var i = 7; i < 14; i++) k(i): 10};
    expect(buildInsights(data(reels: up)).any((x) => x.id == 'week_up'), isTrue);
    // Too little last week to compare.
    final thin = <String, int>{for (var i = 0; i < 7; i++) k(i): 20, k(8): 3};
    expect(buildInsights(data(reels: thin)).where((x) => x.id.startsWith('week_')), isEmpty);
  });

  test('projection is labelled and sane', () {
    final reels = {for (var i = 0; i < 5; i++) k(i): 100};
    final p = buildInsights(data(reels: reels)).firstWhere((x) => x.id == 'projection');
    expect(p.title, contains('days of the next year'));
    expect(p.body, contains('An estimate'));
  });

  test('heaviest weekday needs a real pattern', () {
    final reels = <String, int>{};
    for (var i = 0; i < 28; i++) {
      final d = now.subtract(Duration(days: i));
      reels[k(i)] = d.weekday == DateTime.sunday ? 90 : 20;
    }
    final w = buildInsights(data(reels: reels)).firstWhere((x) => x.id == 'weekday');
    expect(w.title, startsWith('Sundays'));
  });

  test('exits turn into time won back', () {
    expect(buildInsights(data(exits: 2)).where((x) => x.id == 'won_back'), isEmpty);
    final w = buildInsights(data(exits: 14)).firstWhere((x) => x.id == 'won_back');
    expect(w.title, contains('2.3 hours'));
    expect(w.body, contains('films'));
  });

  test('insight of the day is stable within a day and rotates across days', () {
    final all = buildInsights(data(exits: 14, reels: {for (var i = 0; i < 5; i++) k(i): 100}));
    expect(all.length, greaterThanOrEqualTo(2));
    final a = insightOfTheDay(all, now)!;
    expect(insightOfTheDay(all, now.add(const Duration(hours: 5)))!.id, a.id);
    final seen = {for (var i = 0; i < all.length; i++) insightOfTheDay(all, now.add(Duration(days: i)))!.id};
    expect(seen.length, all.length);
  });
}
