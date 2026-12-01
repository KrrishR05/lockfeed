import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../data/bank.dart';
import '../data/models.dart';
import '../data/store.dart';

enum QuizPhase { asking, correct, wrong }

/// Drives one run of questions. Used by the unlock gate and by practice mode.
class QuizSession extends ChangeNotifier {
  QuizSession({
    required this.bank,
    required this.store,
    required List<String> categories,
    this.freePassAfter = 3,
    this.forcedCategory,
    this.pool,
    this.requiredStreak = 1,
    this.difficultyOverride,
  }) : _cats = categories {
    _load();
  }

  final QuestionBank bank;
  final Store store;
  final List<String> _cats;
  final int freePassAfter;
  String? forcedCategory;

  /// When set, questions come only from this list (e.g. reviewing mistakes).
  final List<Question>? pool;

  /// Right answers needed in a row (Ultra-strict = 2, challenges = 3).
  final int requiredStreak;
  int streak = 0;

  /// Force a difficulty (challenges use hard questions).
  final int? difficultyOverride;

  bool get streakDone => streak >= requiredStreak;
  int get difficulty => difficultyOverride ?? store.difficulty;

  late Question question;
  QuizPhase phase = QuizPhase.asking;
  int? picked;
  int wrong = 0;
  int right = 0;
  int asked = 0;
  bool timedOut = false;

  Timer? _timer;
  int secondsLeft = 0;
  int secondsTotal = 0;

  /// Kids get no countdown: a small child shouldn't lose a question to the clock.
  bool get useTimer => store.timer && forcedCategory != 'kids';

  /// Free pass earned after too many misses (gate only).
  bool get freePassReached => freePassAfter > 0 && wrong >= freePassAfter;

  int get attemptsLeft => freePassAfter == 0 ? -1 : (freePassAfter - wrong).clamp(0, freePassAfter);

  void _load() {
    final seen = store.seen.toSet();
    final fixed = pool;
    if (fixed != null && fixed.isNotEmpty) {
      final c = fixed.where((q) => q.id != _lastId).toList();
      final list = c.isEmpty ? fixed : c;
      question = bank.shuffleOptions(list[_rng.nextInt(list.length)]);
    } else {
      question = forcedCategory != null
        ? bank.nextIn(forcedCategory!, difficulty: difficulty, seen: seen, order: store.seen, custom: store.custom, avoidId: _lastId, lang: store.learnLang)
        : bank.next(cats: _cats, difficulty: difficulty, seen: seen, order: store.seen, custom: store.custom, avoidId: _lastId, lang: store.learnLang);
    }
    // Shown counts as seen (even if they leave or skip), so the next quiz brings something new.
    store.markSeen(question.id);
    _lastId = question.id;
    phase = QuizPhase.asking;
    picked = null;
    timedOut = false;
    asked++;
    _startTimer();
  }

  String? _lastId;
  final _rng = Random();

  void _startTimer() {
    _timer?.cancel();
    if (!useTimer) return;
    secondsTotal = question.isStroop
        ? 10
        : question.isMatch
        ? 60
        : question.isPiano
        ? 75
        : question.isPath
        ? 30 + question.path!.cells * 4
        : question.isChess
        ? (question.chess!.mateIn == 1 ? 90 : 180)
        : (question.code != null || question.prompt.length > 160 ? 75 : 45);
    secondsLeft = secondsTotal;
    _runTimer();
  }

  /// Continue the countdown where it stopped (the quiz was hidden for a while).
  void resumeTimer() {
    if (!useTimer || phase != QuizPhase.asking || secondsLeft <= 0) return;
    _runTimer();
  }

  void _runTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (phase != QuizPhase.asking) return t.cancel();
      secondsLeft--;
      if (secondsLeft <= 0) {
        t.cancel();
        timedOut = true;
        _resolve(false, null);
      } else {
        notifyListeners();
      }
    });
  }

  void pauseTimer() => _timer?.cancel();

  void answer(int index) {
    if (phase != QuizPhase.asking) return;
    _resolve(index == question.answer, index);
  }

  /// Result from an interactive puzzle (chess or path).
  void solved(bool ok) {
    if (phase != QuizPhase.asking) return;
    _resolve(ok, null);
  }

  void _resolve(bool ok, int? index) {
    _timer?.cancel();
    picked = index;
    phase = ok ? QuizPhase.correct : QuizPhase.wrong;
    if (ok) {
      right++;
      streak++;
    } else {
      // A timeout isn't a try: waiting out the clock three times must not earn the free pass.
      if (!timedOut) wrong++;
      streak = 0;
    }
    if (store.haptics) {
      if (ok) {
        // A little "da-dum" for a right answer.
        HapticFeedback.mediumImpact();
        Future.delayed(const Duration(milliseconds: 120), HapticFeedback.lightImpact);
      } else {
        HapticFeedback.heavyImpact();
      }
    }
    // Time running out (often with nobody looking) isn't a wrong answer: no mistake entry, no Scroll IQ loss.
    if (!timedOut) store.recordAnswer(question, ok);
    notifyListeners();
  }

  void next({String? category}) {
    if (category != null) forcedCategory = category;
    _load();
    notifyListeners();
  }

  /// Swap the question without penalty (used by "change quiz type").
  void swap(String? category) {
    forcedCategory = category;
    asked--;
    _load();
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
