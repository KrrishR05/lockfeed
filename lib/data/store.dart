import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app/native.dart';
import '../pro/pro.dart';
import 'bank.dart';
import 'categories.dart';
import 'exams.dart';
import 'models.dart';

String dayKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

class DayStat {
  DayStat([this.answered = 0, this.correct = 0, this.unlocks = 0, this.exits = 0, this.opens = 0]);
  int answered, correct, unlocks, exits, opens;
  List<int> toJson() => [answered, correct, unlocks, exits, opens];
  factory DayStat.fromJson(List l) =>
      DayStat(l[0] as int, l[1] as int, l[2] as int, l[3] as int, l.length > 4 ? l[4] as int : 0);
}

class AppStat {
  AppStat(this.label, [this.unlocks = 0, this.exits = 0]);
  String label;
  int unlocks, exits;
  Map<String, dynamic> toJson() => {'l': label, 'u': unlocks, 'x': exits};
  factory AppStat.fromJson(Map m) => AppStat(m['l'] as String, m['u'] as int, m['x'] as int);
}

/// All persisted user data. Both the main app and the gate (a separate Dart isolate)
/// use this, so every write re-reads from disk first to avoid clobbering.
class Store extends ChangeNotifier {
  Store._(this._p) {
    _read();
  }

  final SharedPreferences _p;

  static Future<Store> load() async {
    final p = await SharedPreferences.getInstance();
    // First launch ever: remember when, for timing things like the review request.
    if (!p.containsKey('installed_at')) await p.setInt('installed_at', DateTime.now().millisecondsSinceEpoch);
    return Store._(p);
  }

  // ── Growth prompts (what's new, update, review) ──
  String lastSeenVersion = '';
  int installAt = 0;
  int lastUpdatePromptAt = 0;
  int lastReviewPromptAt = 0;
  int reviewPrompts = 0;

  Future<void> setLastSeenVersion(String v) async {
    lastSeenVersion = v;
    await _p.setString('last_seen_version', v);
  }

  Future<void> setLastUpdatePromptAt(int ms) async {
    lastUpdatePromptAt = ms;
    await _p.setInt('last_update_prompt_at', ms);
  }

  Future<void> markReviewPrompted() async {
    lastReviewPromptAt = DateTime.now().millisecondsSinceEpoch;
    reviewPrompts++;
    await Future.wait([
      _p.setInt('last_review_prompt_at', lastReviewPromptAt),
      _p.setInt('review_prompts', reviewPrompts),
    ]);
  }

  // ── Settings ──
  bool onboarded = false;
  String name = '';
  List<String> interests = List.of(kDefaultInterests);
  int difficulty = 0; // 0 mixed, 1 easy, 2 medium, 3 hard
  int freePassAfter = 3; // 0 = never
  bool timer = true;
  bool haptics = true;
  bool showExplanations = true;
  ThemeMode themeMode = ThemeMode.system;

  // ── Stats ──
  int answered = 0, correct = 0, earnedUnlocks = 0, freePasses = 0, exits = 0;
  int streak = 0, bestStreak = 0;
  int coffeeNext = 30;

  // ── Pro ──
  /// Paid subscription (kept in sync with Google Play by Billing).
  bool pro = false;

  /// After Pro ends: until this time (ms) every lock keeps working while the user picks which apps to keep.
  int graceUntil = 0;

  bool get inGrace => !hasPro && graceUntil > DateTime.now().millisecondsSinceEpoch;

  int get graceDaysLeft {
    final left = graceUntil - DateTime.now().millisecondsSinceEpoch;
    return left <= 0 ? 0 : (left / Duration.millisecondsPerDay).ceil();
  }

  /// When we last told the user their plan changed (so an on-off payment hold can't spam them).
  int get planNoticeAt => _p.getInt('plan_notice_at') ?? 0;
  Future<void> setPlanNoticeAt(int v) => _p.setInt('plan_notice_at', v);

  /// Last time the gate double-checked the subscription with Google Play.
  int get entitlementCheckedAt => _p.getInt('entitlement_checked_at') ?? 0;
  Future<void> setEntitlementCheckedAt(int v) => _p.setInt('entitlement_checked_at', v);

  Future<void> setGraceUntil(int v) async {
    graceUntil = v;
    await _p.setInt('grace_until', v);
    notifyListeners();
  }

  /// The one exam topic a free user keeps (their choice) and when it was picked (0 = auto-assigned).
  String? freeTopic;
  int freeTopicAt = 0;

  /// "State PSC" topic: which state (see states.dart). Null until picked.
  String? homeState;

  Future<void> setHomeState(String code) async {
    homeState = code;
    QuestionBank.homeState = code;
    await _p.setString('home_state', code);
    notifyListeners();
  }

  /// "Learn a Language" topic: which language (see vocab.dart).
  String learnLang = 'es';

  /// Kids mode: these apps always ask a kids' maths puzzle. Level 1 simple, 2 intermediate.
  Set<String> kidApps = {};
  int kidLevel = 1;

  /// Topics the user picked that their plan allows (Pro topics drop out when Pro ends).
  List<String> get allowedInterests {
    final ok = (examTopics ?? interests).where(topicOpen).toList();
    return ok.isEmpty ? List.of(kDefaultInterests) : ok;
  }

  /// What features check. The free month is a Google Play trial, so Play enforces "once per Google
  /// account" and renews it automatically unless the user cancels.
  bool get hasPro => pro;

  // ── Setup steps (on this phone only; shared only if the user sends feedback) ──
  // Where new users get stuck: opened -> apps locked -> both switches on -> first quiz -> still locking a week later.
  static const setupStepNames = {
    'opened': 'Opened LockFeed',
    'apps': 'Locked apps',
    'perms': 'Both switches on',
    'gate': 'First quiz on a locked app',
    'week': 'Still locking after 7 days',
  };

  int get firstOpenedAt => _p.getInt('step_opened') ?? 0;

  Future<void> markStep(String key) async {
    if (_p.getInt('step_$key') != null) return;
    await _p.setInt('step_$key', DateTime.now().millisecondsSinceEpoch);
  }

  /// "Locked apps: after 2 min" lines for the feedback email. No names, no app list.
  String setupSummary() {
    final start = _p.getInt('step_opened');
    final lines = <String>[];
    for (final e in setupStepNames.entries) {
      final t = _p.getInt('step_${e.key}');
      if (t == null) {
        lines.add('${e.value}: not yet');
      } else if (start == null || e.key == 'opened') {
        lines.add('${e.value}: yes');
      } else {
        final m = ((t - start) / 60000).round();
        lines.add('${e.value}: after ${m < 120 ? '$m min' : '${(m / 1440).toStringAsFixed(1)} days'}');
      }
    }
    return lines.join('\n');
  }

  /// Still in the Play free month (not a paying subscriber whose first purchase was a trial).
  bool get onFreeTrial =>
      proVia == 'trial' && DateTime.now().millisecondsSinceEpoch - proSince < Duration(days: kTrialDays + 3).inMilliseconds;

  /// Can this topic be used right now? Free topics, the free pick, or everything with Pro.
  bool topicOpen(String id) => hasPro || !categoryNeedsPro(id) || id == freeTopic;

  /// First exam topic they picked becomes the free one, unless they already chose.
  Future<void> ensureFreeTopic() async {
    if (freeTopic != null && (freeTopicAt != 0 || interests.contains(freeTopic))) return;
    final pick = interests.where(categoryFreeChoice).firstOrNull;
    if (pick == null) return;
    freeTopic = pick;
    freeTopicAt = 0;
    await Future.wait([_p.setString('free_topic', pick), _p.setInt('free_topic_at', 0)]);
    notifyListeners();
  }

  Future<void> setFreeTopic(String id) async {
    freeTopic = id;
    freeTopicAt = DateTime.now().millisecondsSinceEpoch;
    await Future.wait([_p.setString('free_topic', id), _p.setInt('free_topic_at', freeTopicAt)]);
    notifyListeners();
  }

  /// Days until the free topic may be switched (0 = now).
  int get freeTopicSwitchIn {
    if (freeTopicAt == 0) return 0;
    final end = freeTopicAt + kFreeTopicSwitchDays * Duration.millisecondsPerDay;
    final left = end - DateTime.now().millisecondsSinceEpoch;
    return left <= 0 ? 0 : (left / Duration.millisecondsPerDay).ceil();
  }

  // ── Exam countdown ──
  String? examId;
  String examName = '';
  DateTime? examDate;

  /// Ask questions only from the exam's syllabus while the countdown runs.
  bool examFocus = true;

  Exam? get exam => examId == null ? null : examById(examId!);

  /// Whole days until the exam (0 = today), or null when none is set.
  int? get examDaysLeft {
    final d = examDate;
    if (d == null) return null;
    final now = DateTime.now();
    return d.difference(DateTime(now.year, now.month, now.day)).inDays;
  }

  bool get examActive => exam != null && (examDaysLeft ?? -1) >= 0;

  /// Topics for exam focus, or null to use the user's own picks.
  List<String>? get examTopics {
    final e = exam;
    if (!examActive || !examFocus || e == null || e.topics.isEmpty) return null;
    return e.topics;
  }

  /// Right answers to aim for today; rises as the exam gets closer.
  int get examTarget => dailyTarget(examDaysLeft ?? 999);

  Future<void> setExam(String id, String name, DateTime date) async {
    examId = id;
    examName = name.trim();
    examDate = DateTime(date.year, date.month, date.day);
    await Future.wait([
      _p.setString('exam_id', id),
      _p.setString('exam_name', examName),
      _p.setString('exam_date', dayKey(examDate!)),
    ]);
    notifyListeners();
  }

  Future<void> clearExam() async {
    examId = null;
    examDate = null;
    examName = '';
    await Future.wait([_p.remove('exam_id'), _p.remove('exam_name'), _p.remove('exam_date')]);
    notifyListeners();
  }

  Future<void> setExamFocus(bool v) async {
    examFocus = v;
    await _p.setBool('exam_focus', v);
    notifyListeners();
  }

  // ── Daily challenge: day -> [seconds, hints, solved 1/0] ──
  Map<String, List<int>> daily = {};

  List<int>? get dailyToday => daily[dayKey(DateTime.now())];

  /// Days in a row with a solved daily challenge (today or yesterday counts as current).
  int get dailyStreak {
    var d = DateTime.now();
    if (daily[dayKey(d)]?[2] != 1) d = d.subtract(const Duration(days: 1));
    var n = 0;
    while (daily[dayKey(d)]?[2] == 1) {
      n++;
      d = d.subtract(const Duration(days: 1));
    }
    return n;
  }

  Future<void> recordDaily({required int seconds, required int hints, required bool solved}) async {
    await _p.reload();
    _read();
    final key = dayKey(DateTime.now());
    if (daily.containsKey(key)) return; // one attempt a day
    daily[key] = [seconds, hints, solved ? 1 : 0];
    if (solved) _brain(hints == 0 ? 2.0 : 1.0);
    if (daily.length > 120) {
      final keys = daily.keys.toList()..sort();
      for (final k in keys.take(daily.length - 120)) {
        daily.remove(k);
      }
    }
    await Future.wait([_p.setString('daily', jsonEncode(daily)), _saveBrain()]);
    Native.updateWidget();
    notifyListeners();
  }

  /// When the current Pro subscription was bought (ms), how it started ('trial', '29', '49',
  /// 'regular') and whether it will renew. From Google Play; shown to the user, never trusted
  /// for access (access is `pro`).
  int proSince = 0;
  String proVia = '';
  bool proRenews = true;

  /// Had Pro at some point (drives the win-back card) and whether the "Pro ended" recap is due.
  bool proEver = false;
  bool proEndedPending = false;

  /// Apps that were locked under Pro beyond the free limit. They are paused (not asking a quiz)
  /// while on Free and switch back on when Pro returns.
  List<String> pausedApps = [];

  /// Pro-only things done while Pro, for the "what you'd miss" recap.
  int proQuestions = 0;
  int proDetoxMin = 0;

  /// When Google Play first charges after the free month (null if this isn't a free month).
  DateTime? get trialChargeDate => (proVia == 'trial' && proSince > 0)
      ? DateTime.fromMillisecondsSinceEpoch(proSince).add(const Duration(days: kTrialDays))
      : null;

  /// Free strict mode: no "Not now" and no opening after wrong answers (Home still leaves).
  bool get hardLock => _p.getBool('hard_lock') ?? false;
  Future<void> setHardLock(bool v) async {
    await _p.setBool('hard_lock', v);
    notifyListeners();
  }

  /// Bedtime strict (Pro): from 11 pm to 6 am there is no free pass after wrong answers.
  bool get bedtimeStrict => _p.getBool('bedtime_strict') ?? false;
  Future<void> setBedtimeStrict(bool v) async {
    await _p.setBool('bedtime_strict', v);
    notifyListeners();
  }

  static bool isBedtime([DateTime? now]) {
    final h = (now ?? DateTime.now()).hour;
    return h >= 23 || h < 6;
  }

  bool get bedtimeNow => hasPro && bedtimeStrict && isBedtime();

  /// Parent PIN, stored hashed. Empty = no PIN. Asked before Settings, removing locks and pausing,
  /// and (natively) before Android Settings and uninstall screens.
  bool get hasPin => (_p.getString('parent_pin') ?? '').isNotEmpty && !pinResetDue;

  /// "Lost the PIN and the code": the PIN is removed at this time (epoch ms, 0 = no reset pending).
  int get pinResetAt => _p.getInt('pin_reset_at') ?? 0;
  bool get pinResetDue => pinResetAt > 0 && DateTime.now().millisecondsSinceEpoch >= pinResetAt;

  Future<void> setPinResetAt(int at) async {
    if (at == 0) {
      await _p.remove('pin_reset_at');
    } else {
      await _p.setInt('pin_reset_at', at);
    }
    notifyListeners();
  }
  bool checkPin(String pin) => hasPin && _pinHash(pin) == _p.getString('parent_pin');
  bool checkPinRecovery(String code) =>
      hasPin && _pinHash(code.trim().toUpperCase()) == _p.getString('parent_pin_recovery');

  /// [pin] null removes the PIN. [recovery] is the code shown once to the parent.
  Future<void> setPin(String? pin, {String? recovery}) async {
    await _p.remove('pin_reset_at');
    if (pin == null) {
      await _p.remove('parent_pin');
      await _p.remove('parent_pin_recovery');
    } else {
      await _p.setString('parent_pin', _pinHash(pin));
      if (recovery != null) await _p.setString('parent_pin_recovery', _pinHash(recovery.toUpperCase()));
    }
    notifyListeners();
  }

  /// FNV-1a with a fixed salt: keeps the PIN out of plain text in the app's private storage.
  static String _pinHash(String s) {
    var h = 0xcbf29ce484222325;
    for (final c in 'lockfeed-parent:$s'.codeUnits) {
      h ^= c;
      h = (h * 0x100000001b3) & 0xFFFFFFFFFFFFFFFF;
    }
    return h.toRadixString(16);
  }

  /// The "lock your browser too" tip was dismissed.
  bool get browserTipDone => _p.getBool('browser_tip_done') ?? false;
  Future<void> setBrowserTipDone() async {
    await _p.setBool('browser_tip_done', true);
    notifyListeners();
  }

  /// Day of the free month (1-based), or null when this isn't a counted trial.
  int? get trialDay {
    if (!pro || proVia != 'trial' || proSince == 0) return null;
    final d = DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(proSince)).inDays + 1;
    return d <= kTrialDays ? d : null;
  }

  /// Scratch card result: '29', '39' or 'none' (null until scratched).
  String? giftOffer;

  // ── Brain Score (stored in tenths; for fun, not an IQ test) ──
  int brain10 = 1000;
  Map<String, int> brainHist = {};
  String lastActive = '';
  Map<String, DayStat> days = {};
  Map<String, List<int>> catStats = {};
  Map<String, AppStat> appStats = {};
  List<Question> mistakes = [];
  List<String> seen = [];
  int _seenReset = 0;
  List<Question> custom = [];

  /// Time for the occasional support prompt (every 30 right answers).
  bool get coffeeDue => correct >= coffeeNext;

  /// [supported]: they tapped through, so ask much less often.
  Future<void> coffeeShown({bool supported = false}) async {
    coffeeNext = correct + (supported ? 150 : 30);
    await _p.setInt('coffee_next', coffeeNext);
  }

  double get brain => brain10 / 10;

  /// Change since the end of the previous recorded day.
  double get brainDelta {
    final today = dayKey(DateTime.now());
    final prev = brainHist.keys.where((k) => k.compareTo(today) < 0).toList()..sort();
    final base = prev.isEmpty ? 1000 : brainHist[prev.last]!;
    return (brain10 - base) / 10;
  }

  /// Adjust Brain Score and snapshot today's value. Caller persists.
  void _brain(double delta) {
    brain10 = (brain10 + (delta * 10).round()).clamp(500, 1600);
    brainHist[dayKey(DateTime.now())] = brain10;
    if (brainHist.length > 120) {
      final keys = brainHist.keys.toList()..sort();
      for (final k in keys.take(brainHist.length - 120)) {
        brainHist.remove(k);
      }
    }
  }

  Future<void> _saveBrain() => Future.wait([
        _p.setInt('brain10', brain10),
        _p.setString('brain_hist', jsonEncode(brainHist)),
      ]);

  Future<void> setPro(bool v, {int? since, String? via, bool? renews}) async {
    final was = pro;
    pro = v;
    if (v) {
      proEver = true;
      proEndedPending = false;
      if (since != null && since > 0) proSince = since;
      if (via != null && via.isNotEmpty) proVia = via;
      if (renews != null) proRenews = renews;
    } else if (was) {
      proEndedPending = true;
    }
    await Future.wait([
      _p.setBool('pro', v),
      _p.setBool('pro_ever', proEver),
      _p.setBool('pro_ended_pending', proEndedPending),
      _p.setInt('pro_since', proSince),
      _p.setString('pro_via', proVia),
      _p.setBool('pro_renews', proRenews),
    ]);
    notifyListeners();
  }

  Future<void> setPausedApps(List<String> v) async {
    pausedApps = v;
    await _p.setStringList('paused_apps', v);
    notifyListeners();
  }

  Future<void> ackProEnded() async {
    proEndedPending = false;
    await _p.setBool('pro_ended_pending', false);
    notifyListeners();
  }

  Future<void> setLearnLang(String v) async {
    learnLang = v;
    await _p.setString('learn_lang', v);
    notifyListeners();
  }

  Future<void> setKidApps(Set<String> v) async {
    kidApps = v;
    await _p.setStringList('kid_apps', v.toList());
    notifyListeners();
  }

  /// 0 = pictures only (ages 3 to 4, no reading), 1 = ages 5 to 7, 2 = ages 8 to 11.
  Future<void> setKidLevel(int v) async {
    kidLevel = v;
    QuestionBank.kidPictures = v == 0;
    await _p.setInt('kid_level', v);
    notifyListeners();
  }

  /// Show picture questions in Hindi as well.
  bool get kidHindi => _p.getBool('kid_hindi') ?? false;

  Future<void> setKidHindi(bool v) async {
    QuestionBank.kidHindi = v;
    await _p.setBool('kid_hindi', v);
    notifyListeners();
  }

  /// Best mock test so far: (score, out of). (0, 0) before the first one.
  (int, int) get mockBest => (_p.getInt('mock_best') ?? 0, _p.getInt('mock_of') ?? 0);

  /// Past mock tests, newest first: {at (ms), topic (label), score, of, secs}.
  List<Map<String, dynamic>> get mockHistory {
    try {
      return (jsonDecode(_p.getString('mock_history') ?? '[]') as List).cast<Map<String, dynamic>>();
    } catch (_) {
      return [];
    }
  }

  Future<void> saveMock(int score, int of, {String topic = '', int secs = 0}) async {
    final (best, was) = mockBest;
    if (was == 0 || score * was >= best * of) {
      await _p.setInt('mock_best', score);
      await _p.setInt('mock_of', of);
    }
    final h = [
      {'at': DateTime.now().millisecondsSinceEpoch, 'topic': topic, 'score': score, 'of': of, 'secs': secs},
      ...mockHistory,
    ];
    await _p.setString('mock_history', jsonEncode(h.take(30).toList()));
    notifyListeners();
  }

  /// How long a kids' app stays open after a right answer, separate from the parent's own unlock time.
  int get kidMinutes => _p.getInt('kid_minutes') ?? 10;

  Future<void> setKidMinutes(int v) async {
    await _p.setInt('kid_minutes', v);
    notifyListeners();
  }

  /// The user chose to keep the exact Reels counter (Accessibility) on; don't suggest turning it off again.
  bool get exactCounterKept => _p.getBool('exact_counter_kept') ?? false;

  Future<void> setExactCounterKept(bool v) async {
    await _p.setBool('exact_counter_kept', v);
    notifyListeners();
  }

  /// The child's first name, used to greet them on the quiz ("Hi Aarav!"). Empty if not set.
  String get kidName => _p.getString('kid_name') ?? '';

  Future<void> setKidName(String v) async {
    await _p.setString('kid_name', v.trim());
    notifyListeners();
  }

  /// Kids' questions today: (tried, right). Shown to the parent on Home.
  (int, int) get kidToday {
    if (_p.getString('kid_day') != dayKey(DateTime.now())) return (0, 0);
    return (_p.getInt('kid_tries') ?? 0, _p.getInt('kid_right') ?? 0);
  }

  Future<void> _countKid(bool ok) async {
    final (t, r) = kidToday;
    await _p.setString('kid_day', dayKey(DateTime.now()));
    await _p.setInt('kid_tries', t + 1);
    await _p.setInt('kid_right', r + (ok ? 1 : 0));
  }

  /// null clears it, so a fresh scratch card can be drawn.
  Future<void> setGiftOffer(String? v) async {
    giftOffer = v;
    if (v == null) {
      await _p.remove('gift_offer');
    } else {
      await _p.setString('gift_offer', v);
    }
    notifyListeners();
  }

  /// The gate was shown for a locked app. Lots of opens in a day cost a little score.
  Future<void> recordOpen() async {
    await _p.reload();
    _read();
    final d = days.putIfAbsent(dayKey(DateTime.now()), DayStat.new);
    d.opens++;
    if (d.opens > 8) _brain(-0.4);
    await Future.wait([
      _p.setString('days', jsonEncode(days.map((k, v) => MapEntry(k, v.toJson())))),
      _saveBrain(),
    ]);
    Native.updateWidget();
    notifyListeners();
  }

  /// Start/length of the current detox, so a completed one can be rewarded once.
  int get detoxStart => _p.getInt('detox_start') ?? 0;
  int get detoxLen => _p.getInt('detox_len') ?? 0;

  Future<void> markDetox(int startMs, int lengthMs) async {
    await _p.setInt('detox_start', startMs);
    await _p.setInt('detox_len', lengthMs);
  }

  /// Call when the app resumes: rewards a detox that ran its full length.
  Future<bool> claimDetoxReward() async {
    await _p.reload();
    final start = detoxStart, len = detoxLen;
    if (len <= 0 || DateTime.now().millisecondsSinceEpoch < start + len) return false;
    await markDetox(0, 0);
    await recordDetoxDone(Duration(milliseconds: len));
    return true;
  }

  /// A detox ran to the end: +2 points per hour.
  Future<void> recordDetoxDone(Duration length) async {
    await _p.reload();
    _read();
    _brain(2.0 * length.inMinutes / 60);
    if (hasPro) {
      proDetoxMin += length.inMinutes;
      await _p.setInt('pro_detox_min', proDetoxMin);
    }
    await _saveBrain();
    Native.updateWidget();
    notifyListeners();
  }

  int get accuracy => answered == 0 ? 0 : (correct * 100 / answered).round();

  /// Estimated minutes not spent scrolling: each mindful exit ≈ 10 minutes.
  int get minutesSaved => exits * 10;

  int get liveStreak {
    if (lastActive.isEmpty) return 0;
    final today = dayKey(DateTime.now());
    final yday = dayKey(DateTime.now().subtract(const Duration(days: 1)));
    return lastActive == today || lastActive == yday ? streak : 0;
  }

  DayStat get today => days[dayKey(DateTime.now())] ?? DayStat();

  T _json<T>(String key, T fallback, T Function(dynamic) map) {
    final s = _p.getString(key);
    if (s == null) return fallback;
    try {
      return map(jsonDecode(s));
    } catch (_) {
      return fallback;
    }
  }

  void _read() {
    onboarded = _p.getBool('onboarded') ?? false;
    name = _p.getString('name') ?? '';
    interests = _p.getStringList('interests') ?? List.of(kDefaultInterests);
    difficulty = _p.getInt('difficulty') ?? 0;
    freePassAfter = _p.getInt('free_pass_after') ?? 3;
    timer = _p.getBool('timer') ?? true;
    haptics = _p.getBool('haptics') ?? true;
    showExplanations = _p.getBool('explanations') ?? true;
    themeMode = ThemeMode.values[(_p.getInt('theme') ?? 0).clamp(0, 2)];

    answered = _p.getInt('answered') ?? 0;
    correct = _p.getInt('correct') ?? 0;
    earnedUnlocks = _p.getInt('earned') ?? 0;
    freePasses = _p.getInt('free_passes') ?? 0;
    exits = _p.getInt('exits') ?? 0;
    streak = _p.getInt('streak') ?? 0;
    bestStreak = _p.getInt('best_streak') ?? 0;
    coffeeNext = _p.getInt('coffee_next') ?? 30;
    pro = _p.getBool('pro') ?? false;
    graceUntil = _p.getInt('grace_until') ?? 0;
    freeTopic = _p.getString('free_topic');
    freeTopicAt = _p.getInt('free_topic_at') ?? 0;
    learnLang = _p.getString('learn_lang') ?? 'es';
    homeState = _p.getString('home_state');
    QuestionBank.homeState = homeState;
    kidApps = (_p.getStringList('kid_apps') ?? const []).toSet();
    kidLevel = _p.getInt('kid_level') ?? 1;
    QuestionBank.kidPictures = kidLevel == 0;
    QuestionBank.kidHindi = _p.getBool('kid_hindi') ?? false;
    giftOffer = _p.getString('gift_offer');
    lastSeenVersion = _p.getString('last_seen_version') ?? '';
    installAt = _p.getInt('installed_at') ?? DateTime.now().millisecondsSinceEpoch;
    lastUpdatePromptAt = _p.getInt('last_update_prompt_at') ?? 0;
    lastReviewPromptAt = _p.getInt('last_review_prompt_at') ?? 0;
    reviewPrompts = _p.getInt('review_prompts') ?? 0;
    proSince = _p.getInt('pro_since') ?? 0;
    proVia = _p.getString('pro_via') ?? '';
    proRenews = _p.getBool('pro_renews') ?? true;
    proEver = _p.getBool('pro_ever') ?? false;
    proEndedPending = _p.getBool('pro_ended_pending') ?? false;
    pausedApps = _p.getStringList('paused_apps') ?? [];
    proQuestions = _p.getInt('pro_questions') ?? 0;
    proDetoxMin = _p.getInt('pro_detox_min') ?? 0;
    examId = _p.getString('exam_id');
    examName = _p.getString('exam_name') ?? '';
    examDate = DateTime.tryParse(_p.getString('exam_date') ?? '');
    examFocus = _p.getBool('exam_focus') ?? true;
    daily = _json('daily', <String, List<int>>{}, (j) => (j as Map).map((k, v) => MapEntry(k as String, (v as List).cast<int>())));
    brain10 = _p.getInt('brain10') ?? 1000;
    brainHist = _json('brain_hist', <String, int>{}, (j) => (j as Map).map((k, v) => MapEntry(k as String, v as int)));
    lastActive = _p.getString('last_active') ?? '';
    days = _json('days', <String, DayStat>{}, (j) => (j as Map).map((k, v) => MapEntry(k as String, DayStat.fromJson(v as List))));
    catStats = _json('cat_stats', <String, List<int>>{}, (j) => (j as Map).map((k, v) => MapEntry(k as String, (v as List).cast<int>())));
    appStats = _json('app_stats', <String, AppStat>{}, (j) => (j as Map).map((k, v) => MapEntry(k as String, AppStat.fromJson(v as Map))));
    mistakes = _json('mistakes', <Question>[], (j) => (j as List).map((e) => Question.fromJson(e as Map<String, dynamic>)).toList());
    seen = _p.getStringList('seen') ?? [];
    _seenReset = _p.getInt('seen_reset') ?? 0;
    custom = _json('custom', <Question>[], (j) => (j as List).map((e) => Question.fromJson(e as Map<String, dynamic>)).toList());
  }

  Future<void> reload() async {
    await _p.reload();
    _read();
    notifyListeners();
  }

  // ── Settings writes ──

  Future<void> setName(String v) async {
    name = v.trim();
    await _p.setString('name', name);
    notifyListeners();
  }

  Future<void> setOnboarded() async {
    onboarded = true;
    await _p.setBool('onboarded', true);
    notifyListeners();
  }

  Future<void> setInterests(List<String> v) async {
    interests = v.isEmpty ? List.of(kDefaultInterests) : v;
    await _p.setStringList('interests', interests);
    notifyListeners();
  }

  Future<void> setDifficulty(int v) async {
    difficulty = v;
    await _p.setInt('difficulty', v);
    notifyListeners();
  }

  Future<void> setFreePassAfter(int v) async {
    freePassAfter = v;
    await _p.setInt('free_pass_after', v);
    notifyListeners();
  }

  Future<void> setTimer(bool v) async {
    timer = v;
    await _p.setBool('timer', v);
    notifyListeners();
  }

  Future<void> setHaptics(bool v) async {
    haptics = v;
    await _p.setBool('haptics', v);
    notifyListeners();
  }

  Future<void> setExplanations(bool v) async {
    showExplanations = v;
    await _p.setBool('explanations', v);
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode m) async {
    themeMode = m;
    await _p.setInt('theme', m.index);
    notifyListeners();
  }

  // ── Stats writes ──

  Future<void> recordAnswer(Question q, bool ok) async {
    await _p.reload();
    _read();
    final now = DateTime.now();
    final key = dayKey(now);
    answered++;
    final day = days.putIfAbsent(key, DayStat.new);
    day.answered++;
    final cs = catStats.putIfAbsent(q.category, () => [0, 0]);
    cs[0]++;
    if (q.category == 'kids') await _countKid(ok);
    if (ok) {
      correct++;
      day.correct++;
      cs[1]++;
      if (hasPro && categoryNeedsPro(q.category)) {
        proQuestions++;
        await _p.setInt('pro_questions', proQuestions);
      }
      if (lastActive != key) {
        final yday = dayKey(now.subtract(const Duration(days: 1)));
        streak = lastActive == yday ? streak + 1 : 1;
        if (streak > bestStreak) bestStreak = streak;
        lastActive = key;
      }
      mistakes.removeWhere((m) => m.id == q.id);
      _brain(0.6);
    } else if (!q.isInteractive && !q.isStroop) {
      mistakes.removeWhere((m) => m.id == q.id);
      mistakes.insert(0, q);
      if (mistakes.length > 80) mistakes = mistakes.sublist(0, 80);
    }
    if (!ok) _brain(-0.2);
    await markSeen(q.id);
    _pruneDays();
    await Future.wait([
      _p.setInt('answered', answered),
      _p.setInt('correct', correct),
      _p.setInt('streak', streak),
      _p.setInt('best_streak', bestStreak),
      _p.setString('last_active', lastActive),
      _p.setString('days', jsonEncode(days.map((k, v) => MapEntry(k, v.toJson())))),
      _p.setString('cat_stats', jsonEncode(catStats)),
      _p.setString('mistakes', jsonEncode(mistakes.map((e) => e.toJson()).toList())),
      _saveBrain(),
    ]);
    Native.updateWidget();
    notifyListeners();
  }

  Future<void> recordUnlock(String pkg, String label, {required bool earned}) async {
    await _p.reload();
    _read();
    if (earned) {
      earnedUnlocks++;
    } else {
      freePasses++;
      _brain(-1.0);
    }
    days.putIfAbsent(dayKey(DateTime.now()), DayStat.new).unlocks++;
    (appStats[pkg] ??= AppStat(label))
      ..label = label
      ..unlocks += 1;
    await Future.wait([
      _p.setInt('earned', earnedUnlocks),
      _p.setInt('free_passes', freePasses),
      _p.setString('days', jsonEncode(days.map((k, v) => MapEntry(k, v.toJson())))),
      _p.setString('app_stats', jsonEncode(appStats.map((k, v) => MapEntry(k, v.toJson())))),
      _saveBrain(),
    ]);
    Native.updateWidget();
    notifyListeners();
  }

  /// Returns false for a quick repeat, which earns nothing.
  Future<bool> recordExit(String pkg, String label) async {
    await _p.reload();
    _read();
    // Flicking in and out of the same app isn't a win: no reward within 3 minutes of the last one.
    final now = DateTime.now().millisecondsSinceEpoch;
    final repeat = _p.getString('last_exit_pkg') == pkg && now - (_p.getInt('last_exit_at') ?? 0) < 3 * 60000;
    await Future.wait([_p.setString('last_exit_pkg', pkg), _p.setInt('last_exit_at', now)]);
    if (repeat) return false;
    exits++;
    days.putIfAbsent(dayKey(DateTime.now()), DayStat.new).exits++;
    _brain(1.5);
    (appStats[pkg] ??= AppStat(label))
      ..label = label
      ..exits += 1;
    await Future.wait([
      _p.setInt('exits', exits),
      _p.setString('days', jsonEncode(days.map((k, v) => MapEntry(k, v.toJson())))),
      _p.setString('app_stats', jsonEncode(appStats.map((k, v) => MapEntry(k, v.toJson())))),
      _saveBrain(),
    ]);
    Native.updateWidget();
    notifyListeners();
    return true;
  }

  /// Remember a question as seen (most recent last). Generated questions are always new, so they're skipped.
  Future<void> markSeen(String id) async {
    if (id.startsWith('gen:')) return;
    // The quiz gate and the app run in separate engines: merge what the other one saved instead of overwriting it.
    try {
      await _p.reload();
    } catch (e) {
      // Best effort: the app works without it.
      debugPrint('LockFeed: prefs reload failed: $e');
    }
    // "Reset stats" in the other engine: drop what this one still holds in memory instead of merging it back.
    final reset = _p.getInt('seen_reset') ?? 0;
    if (reset != _seenReset) {
      _seenReset = reset;
      seen = [];
    }
    final disk = _p.getStringList('seen') ?? const <String>[];
    final onDisk = disk.toSet();
    seen = [...disk, ...seen.where((s) => !onDisk.contains(s))];
    seen.remove(id);
    seen.add(id);
    if (seen.length > 3000) seen = seen.sublist(seen.length - 3000);
    await _p.setStringList('seen', seen);
  }

  void _pruneDays() {
    if (days.length <= 120) return;
    final keys = days.keys.toList()..sort();
    for (final k in keys.take(days.length - 120)) {
      days.remove(k);
    }
  }

  Future<void> clearMistake(String id) async {
    mistakes.removeWhere((m) => m.id == id);
    await _p.setString('mistakes', jsonEncode(mistakes.map((e) => e.toJson()).toList()));
    notifyListeners();
  }

  Future<void> saveCustom(List<Question> qs) async {
    custom = qs;
    await _p.setString('custom', jsonEncode(qs.map((e) => e.toJson()).toList()));
    notifyListeners();
  }

  Future<void> resetStats() async {
    for (final k in [
      'answered', 'correct', 'earned', 'free_passes', 'exits', 'streak', 'best_streak', 'last_active', 'days',
      'cat_stats', 'app_stats', 'mistakes', 'seen', 'brain10', 'brain_hist', 'daily',
    ]) {
      await _p.remove(k);
    }
    await _p.setInt('seen_reset', DateTime.now().millisecondsSinceEpoch);
    _read();
    notifyListeners();
  }
}
