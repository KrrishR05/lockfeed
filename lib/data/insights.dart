import 'package:flutter/material.dart';

/// Average length of one short video, used only for clearly-labelled estimates.
const kSecondsPerReel = 22;

/// One plain-language finding about the user's own habits. Every insight states a fact from their
/// data and, where it helps, what to do about it. Nothing here is a medical claim.
class Insight {
  const Insight(this.id, this.icon, this.title, this.body, {this.good = false});
  final String id;
  final IconData icon;
  final String title;
  final String body;

  /// A win worth celebrating (green) rather than a warning.
  final bool good;
}

/// What the insights are computed from. Built from what LockFeed recorded on the phone.
class InsightData {
  InsightData({
    required this.reelsByDay,
    required this.reelHours,
    required this.usageHours,
    required this.correctByDay,
    required this.exits,
    DateTime? now,
  }) : now = now ?? DateTime.now();

  /// day key (yyyy-mm-dd) -> Reels/Shorts counted that day (all apps).
  final Map<String, int> reelsByDay;

  /// 24 values: reels counted per hour of day, summed over recent days.
  final List<int> reelHours;

  /// 24 values: minutes in locked apps per hour of day, summed over recent days.
  final List<int> usageHours;

  /// day key -> right answers that day.
  final Map<String, int> correctByDay;

  /// Times the user closed an app instead of unlocking it.
  final int exits;
  final DateTime now;

  String key(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// Reels counted in the [n] days ending [offset] days ago (0 = up to and including today).
  int reelsIn(int n, {int offset = 0}) {
    var sum = 0;
    for (var i = offset; i < offset + n; i++) {
      sum += reelsByDay[key(now.subtract(Duration(days: i)))] ?? 0;
    }
    return sum;
  }
}

String _hour(int h) {
  final x = h % 24;
  if (x == 0) return '12 am';
  if (x == 12) return '12 pm';
  return x < 12 ? '$x am' : '${x - 12} pm';
}

String _hours(double minutes) {
  if (minutes < 90) return '${minutes.round()} minutes';
  final h = minutes / 60;
  return '${h.toStringAsFixed(h >= 10 ? 0 : 1)} hours';
}

const _weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

/// Every insight we can honestly back with the data so far, strongest first. Empty until there's
/// a few days of data.
List<Insight> buildInsights(InsightData d) {
  final out = <Insight>[];

  // 1. The hours that matter most.
  final byReels = d.reelHours.fold<int>(0, (a, b) => a + b) >= 20;
  final hourly = byReels ? d.reelHours : d.usageHours;
  final total = hourly.fold<int>(0, (a, b) => a + b);
  if (total >= (byReels ? 20 : 60)) {
    var bestStart = 0, best = -1;
    for (var h = 0; h < 24; h++) {
      final v = hourly[h] + hourly[(h + 1) % 24];
      if (v > best) {
        best = v;
        bestStart = h;
      }
    }
    final share = best / total;
    if (share >= 0.3) {
      out.add(Insight(
        'danger_hours',
        Icons.nights_stay_rounded,
        'Your danger zone is ${_hour(bestStart)} to ${_hour(bestStart + 2)}',
        '${(share * 100).round()}% of your ${byReels ? 'Reels and Shorts' : 'time in locked apps'} happens in these two hours. '
            'That is the best time to put a phone down, or turn on Detox.',
      ));
    }
  }

  // 2. Does learning replace scrolling for this person?
  final days = d.reelsByDay.entries.where((e) => e.value > 0).toList();
  if (days.length >= 6) {
    final hi = <int>[], lo = <int>[];
    for (final e in days) {
      ((d.correctByDay[e.key] ?? 0) >= 5 ? hi : lo).add(e.value);
    }
    if (hi.length >= 3 && lo.length >= 3) {
      final aHi = hi.reduce((a, b) => a + b) / hi.length;
      final aLo = lo.reduce((a, b) => a + b) / lo.length;
      if (aLo > 0 && aHi < aLo * 0.9) {
        final drop = ((1 - aHi / aLo) * 100).round();
        out.add(Insight(
          'learning_effect',
          Icons.school_rounded,
          'On days you answer 5+ questions, you scroll $drop% less',
          '${aHi.round()} reels on those days, against ${aLo.round()} on the others. Learning seems to replace scrolling for you.',
          good: true,
        ));
      }
    }
  }

  // 3. This week against last week.
  final cur = d.reelsIn(7), prev = d.reelsIn(7, offset: 7);
  if (prev >= 20) {
    final change = (cur - prev) / prev;
    if (change <= -0.1) {
      out.add(Insight(
        'week_down',
        Icons.trending_down_rounded,
        'Reels are down ${(-change * 100).round()}% on last week',
        '$cur this week, $prev the week before. That is ${_hours((prev - cur) * kSecondsPerReel / 60)} won back.',
        good: true,
      ));
    } else if (change >= 0.1) {
      out.add(Insight(
        'week_up',
        Icons.trending_up_rounded,
        'Reels are up ${(change * 100).round()}% on last week',
        '$cur this week, $prev the week before. A daily limit or an evening Detox can turn this around.',
      ));
    }
  }

  // 4. Where this is heading.
  final recent = [for (var i = 0; i < 14; i++) d.reelsByDay[d.key(d.now.subtract(Duration(days: i)))] ?? 0]
      .where((v) => v > 0)
      .toList();
  if (recent.length >= 3) {
    final avg = recent.reduce((a, b) => a + b) / recent.length;
    final perYear = avg * 365 * kSecondsPerReel / 86400;
    if (perYear >= 2) {
      out.add(Insight(
        'projection',
        Icons.hourglass_bottom_rounded,
        'At this pace: ${perYear.round()} days of the next year on Reels and Shorts',
        '${avg.round()} reels a day is about ${_hours(avg * kSecondsPerReel / 60 * 7)} a week. '
            'An estimate, at roughly $kSecondsPerReel seconds a video.',
      ));
    }
  }

  // 5. The heaviest day of the week.
  final sums = List<double>.filled(7, 0);
  final counts = List<int>.filled(7, 0);
  for (var i = 0; i < 28; i++) {
    final day = d.now.subtract(Duration(days: i));
    final v = d.reelsByDay[d.key(day)];
    if (v == null || v == 0) continue;
    sums[day.weekday - 1] += v;
    counts[day.weekday - 1]++;
  }
  if (counts.where((c) => c > 0).length >= 5 && counts.fold<int>(0, (a, b) => a + b) >= 10) {
    final avgs = [for (var i = 0; i < 7; i++) counts[i] == 0 ? 0.0 : sums[i] / counts[i]];
    final overall = sums.reduce((a, b) => a + b) / counts.reduce((a, b) => a + b);
    var top = 0;
    for (var i = 1; i < 7; i++) {
      if (avgs[i] > avgs[top]) top = i;
    }
    if (overall > 0 && avgs[top] >= overall * 1.4 && counts[top] >= 2) {
      out.add(Insight(
        'weekday',
        Icons.calendar_today_rounded,
        '${_weekdays[top]}s are your heaviest day',
        '${avgs[top].round()} reels on average, against ${overall.round()} across the week.',
      ));
    }
  }

  // 6. What choosing not to scroll added up to.
  if (d.exits >= 3) {
    final minutes = d.exits * 10;
    out.add(Insight(
      'won_back',
      Icons.self_improvement_rounded,
      'You have taken back about ${_hours(minutes.toDouble())}',
      '${d.exits} times you closed an app instead of unlocking it'
          '${minutes >= 120 ? '. That is ${(minutes / 120).toStringAsFixed(1)} films.' : '.'}',
      good: true,
    ));
  }

  return out;
}

/// The one shown on Home today. It changes daily so there's always something new, and is stable
/// within a day.
Insight? insightOfTheDay(List<Insight> all, DateTime now) {
  if (all.isEmpty) return null;
  final day = DateTime(now.year, now.month, now.day).difference(DateTime(2026, 1, 1)).inDays;
  return all[day % all.length];
}
