import 'dart:math';

import 'path_puzzle.dart';

/// An exam the user is preparing for. [topics] are the quiz categories that cover its
/// syllabus; empty means "keep my own topics".
class Exam {
  const Exam(this.id, this.name, this.topics);
  final String id;
  final String name;
  final List<String> topics;
}

/// Exam dates change every year, so the user always picks the date themselves.
const kExams = <Exam>[
  Exam('jee_main', 'JEE Main', ['jee', 'maths']),
  Exam('jee_adv', 'JEE Advanced', ['jee', 'maths']),
  Exam('neet', 'NEET UG', ['neet', 'science']),
  Exam('upsc', 'Civil services prelims', ['upsc', 'gk', 'geo']),
  Exam('mpsc', 'State PSC prelims (any state)', ['state', 'upsc', 'gk', 'geo']),
  Exam('ssc', 'SSC / bank exams', ['gk', 'reasoning', 'maths', 'english']),
  Exam('cat', 'CAT / aptitude tests', ['reasoning', 'maths', 'english']),
  Exam('boards', 'Board exams', ['science', 'maths', 'english']),
  Exam('other', 'Something else', []),
];

Exam examById(String id) => kExams.firstWhere((e) => e.id == id, orElse: () => kExams.last);

/// Right answers to aim for each day: steady early on, more in the last month.
int dailyTarget(int daysLeft) => daysLeft > 90 ? 15 : (daysLeft > 30 ? 25 : 35);

// ── Daily challenge ──

/// Daily #1 was the launch day.
final kDailyEpoch = DateTime(2026, 10, 23);

int dailyNumber(DateTime d) => DateTime(d.year, d.month, d.day).difference(kDailyEpoch).inDays + 1;

/// The same puzzle for everyone on a given day: 5×5 on weekdays, 6×6 at the weekend.
PathPuzzle dailyPuzzle(DateTime d) {
  final n = dailyNumber(d);
  return PathPuzzle.generate(d.weekday >= DateTime.saturday ? 3 : 2, Random(n * 7919 + 104729));
}

String fmtClock(int seconds) => '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
