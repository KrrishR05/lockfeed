import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import 'buddy_wait.dart';
import '../ui/parent_pin.dart';
import '../app/native.dart';
import '../app/theme.dart';
import '../data/bank.dart';
import '../data/categories.dart';
import '../data/store.dart';
import '../quiz/quiz_view.dart';
import '../quiz/session.dart';
import '../ui/buddy.dart';
import '../ui/widgets.dart';
import '../pro/billing.dart';
import '../pro/lifecycle.dart';
import '../pro/pro.dart';

enum _Stage { intro, quiz, success, freePass, detox, limit, goodCall }

/// The full unlock experience: intro → quiz → result. Used by the real gate and
/// by "preview" inside the app ([demo] = true, nothing is unlocked).
class GateFlow extends StatefulWidget {
  const GateFlow({
    super.key,
    required this.app,
    required this.store,
    required this.bank,
    required this.onClose,
    this.demo = false,
  });

  final AppInfo app;
  final Store store;
  final QuestionBank bank;
  final bool demo;

  /// Called when the flow ends. [openApp] is true when the user earned access.
  final void Function(bool openApp) onClose;

  @override
  State<GateFlow> createState() => _GateFlowState();
}

class _GateFlowState extends State<GateFlow> with WidgetsBindingObserver {
  _Stage _stage = _Stage.intro;
  late String _category;

  /// The user chose a topic with the switcher. Until then the bank picks one, weighted towards topics with
  /// unseen questions (a fixed random topic made small topics repeat).
  bool _picked = false;
  QuizSession? _session;
  int _minutes = 0;
  bool _closing = false;
  bool _rewarded = true;
  LockConfig _cfg = const LockConfig();
  int _todayMs = 0, _todayOpens = 0;

  /// The visit was already counted as a choice not to scroll (Home pressed on the quiz).
  bool _exitRecorded = false;

  /// Emergency unlock during a detox: 3 hard answers in a row, no free pass.
  bool _emergency = false;

  /// The app's daily limit is used up (Pro); {limit, extra, usedMin}.
  Map _limit = const {};
  bool get _overLimit => _limit['reached'] == true;

  bool get _strict => _cfg.strict && !widget.demo && store.hasPro && !_kid;

  /// A game picked in Kids mode: always a kids' maths puzzle.
  bool get _kid => store.hasPro && store.kidApps.contains(widget.app.package);
  int get _freePass =>
      (_strict || _emergency || (store.hardLock && !widget.demo) || (store.bedtimeNow && !widget.demo && !_kid))
          ? 0
          : store.freePassAfter;
  int get _needed => _emergency ? 3 : (_strict ? 2 : 1);

  Store get store => widget.store;

  List<String> get _pool {
    final p = store.allowedInterests.where((c) => widget.bank.hasContent(c, custom: store.custom)).toList();
    return p.isEmpty ? List.of(kDefaultInterests) : p;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The quiz went behind Home or another app: stop the clock, or it runs out and counts as a wrong answer.
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      _session?.pauseTimer();
      // Pressing Home on the quiz is choosing not to scroll, same as "Not now": it counts as time saved.
      if (state == AppLifecycleState.paused && !_exitRecorded && !_finishing && !_closing && !widget.demo &&
          _stage == _Stage.quiz) {
        _exitRecorded = true;
        store.recordExit(widget.app.package, widget.app.label);
      }
    } else if (state == AppLifecycleState.resumed) {
      _session?.resumeTimer();
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final pool = _pool;
    _category = _kid ? 'kids' : pool[Random().nextInt(pool.length)];
    Future.wait([Native.config(), if (!widget.demo) Native.limitInfo(widget.app.package)]).then((r) {
      if (!mounted) return;
      final c = r[0] as LockConfig;
      _cfg = c;
      if (r.length > 1) _limit = r[1] as Map;
      _minutes = _kid ? store.kidMinutes : c.unlockMinutes;
      if (c.inDetox && !widget.demo) {
        setState(() => _stage = _Stage.detox);
      } else if (_overLimit) {
        setState(() => _stage = _Stage.limit);
      } else {
        _start();
      }
    });
    if (!widget.demo) {
      _checkPlan();
      store.markStep('gate');
      final opened = store.firstOpenedAt;
      if (opened > 0 && DateTime.now().millisecondsSinceEpoch - opened > const Duration(days: 7).inMilliseconds) {
        store.markStep('week');
      }
      store.recordOpen();
      Native.usage(1).then((u) {
        final v = u.isEmpty ? null : u.values.last[widget.app.package];
        if (mounted && v != null) {
          setState(() {
            _todayMs = v[0];
            _todayOpens = v[1];
          });
        }
      });
    }
  }

  /// The grace period may run out while the app itself is never opened: handle it here too.
  Future<void> _checkPlan() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (store.pro && now - store.entitlementCheckedAt > const Duration(days: 1).inMilliseconds) {
      await store.setEntitlementCheckedAt(now);
      try {
        await Billing.instance.init(store).timeout(const Duration(seconds: 8));
        await Billing.instance.refreshEntitlement().timeout(const Duration(seconds: 8));
      } catch (e) {
        // Best effort: the app works without it.
        debugPrint('LockFeed: entitlement check failed: $e');
      }
    }
    await ProLifecycle.applyGraceIfDue(store);
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _session?.dispose();
    super.dispose();
  }

  void _start() {
    _session?.dispose();
    _session = QuizSession(
      bank: widget.bank,
      store: store,
      categories: _pool,
      forcedCategory: _emergency ? null : (_kid || _picked ? _category : null),
      freePassAfter: _freePass,
      requiredStreak: _needed,
      // "Mixed" includes very hard puzzles (a chess mate-in-2 can take minutes). A gate should be quick,
      // so mixed means easy-to-medium here; pick Hard in settings to get everything.
      difficultyOverride: _emergency ? 3 : (_kid ? max(1, store.kidLevel) : (store.difficulty == 0 ? 2 : null)),
    );
    setState(() => _stage = _Stage.quiz);
  }

  bool _finishing = false;

  Future<void> _finish(bool earned) async {
    // A double tap must not unlock (and count) twice.
    if (_finishing) return;
    _finishing = true;
    _session?.pauseTimer();
    if (!widget.demo) {
      // Over the daily limit: the hard challenge buys 10 more minutes today.
      if (_overLimit && _emergency) await Native.addLimitExtra(widget.app.package, 10);
      // A detox emergency unlock lasts until you leave the app, and forfeits the detox bonus.
      await Native.grantUnlock(widget.app.package, _emergency ? 0 : _minutes);
      if (_emergency && !_overLimit) await store.markDetox(0, 0);
      store.recordUnlock(widget.app.package, widget.app.label, earned: earned);
    }
    if (widget.demo) {
      setState(() => _stage = earned ? _Stage.success : _Stage.freePass);
    } else {
      await _exit(open: true);
    }
  }

  Future<void> _exit({required bool open}) async {
    if (_closing) return;
    _closing = true;
    _session?.pauseTimer();
    // Leaving the detox screen isn't a "skip": the app was blocked anyway.
    if (!open &&
        !widget.demo &&
        _stage != _Stage.success &&
        _stage != _Stage.freePass &&
        _stage != _Stage.detox &&
        _stage != _Stage.limit &&
        !_exitRecorded) {
      _exitRecorded = true;
      _rewarded = await store.recordExit(widget.app.package, widget.app.label);
      // A moment of recognition for choosing not to scroll.
      if (mounted) {
        setState(() => _stage = _Stage.goodCall);
        await Future.delayed(const Duration(milliseconds: 1300));
        if (!mounted) return;
      }
    }
    widget.onClose(open);
  }

  /// A topic change swaps the question for free, so it's allowed once per unlock.
  /// (Otherwise you could keep swapping until an easy one shows up.)
  int _swaps = 0;

  void _changeTopic(QuizSession s) {
    if (s.phase != QuizPhase.asking) return;
    if (_swaps >= 1) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('One topic change per unlock. Give this one a go.')));
      return;
    }
    _changeType();
  }

  void _changeType() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _TypeSheet(
        current: _session?.question.category ?? _category,
        options: kCategories
            .where((c) => c.listed && widget.bank.hasContent(c.id, custom: store.custom))
            .where((c) => store.topicOpen(c.id))
            .toList(),
        interests: store.interests,
      ),
    );
    if (picked != null && mounted) {
      // Choosing the topic already on screen is not a swap (it used to give free rerolls).
      if (picked == (_session?.question.category ?? _category)) return;
      _swaps++;
      setState(() {
        _category = picked;
        _picked = true;
      });
      final s = _session;
      if (s != null && s.phase == QuizPhase.asking) s.swap(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (store.hardLock && !widget.demo && _stage == _Stage.quiz) return;
        if (_stage == _Stage.quiz && _session?.phase == QuizPhase.asking) {
          _confirmLeave();
        } else {
          _exit(open: false);
        }
      },
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            child: switch (_stage) {
              _Stage.intro => Column(
                  key: const ValueKey('loading'),
                  children: [_header(context), const Expanded(child: SizedBox())],
                ),
              _Stage.quiz => _quiz(context),
              _Stage.success => _result(context, earned: true),
              _Stage.freePass => _result(context, earned: false),
              _Stage.detox => _detox(context),
              _Stage.limit => _limitScreen(context),
              _Stage.goodCall => _goodCall(context),
            },
          ),
        ),
      ),
    );
  }

  Future<void> _confirmLeave() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Leave without unlocking?'),
        content: Text('${widget.app.label} stays locked. That’s a win for your focus.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep solving')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
    if (leave == true) _exit(open: false);
  }

  Widget _goodCall(BuildContext context) {
    final lf = context.lf;
    return Center(
      key: const ValueKey('good'),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const LockBuddy(mood: BuddyMood.proud, size: 110),
            const SizedBox(height: 14),
            Text('Good call.', style: context.tt.headlineLarge),
            const SizedBox(height: 6),
            Text(_rewarded ? 'About 10 minutes back in your day. Scroll IQ +1.5' : 'Locked apps stay locked until you answer.',
                textAlign: TextAlign.center, style: TextStyle(color: lf.muted, fontSize: 15)),
          ],
        ),
      ),
    );
  }

  /// Parent PIN: 15 more minutes today, then straight in.
  Future<void> _pinExtra() async {
    final ok = await askPin(context, reason: 'Parent PIN for 15 more minutes', always: true, store: store);
    if (!ok || !mounted) return;
    await Native.addLimitExtra(widget.app.package, 15);
    await Native.grantUnlock(widget.app.package, 0);
    await _exit(open: true);
  }

  Widget _limitScreen(BuildContext context) {
    final limit = (_limit['limit'] as num? ?? 0).toInt() + (_limit['extra'] as num? ?? 0).toInt();
    final t = limit < 60 ? '$limit min' : (limit % 60 == 0 ? '${limit ~/ 60} h' : '${limit ~/ 60} h ${limit % 60} min');
    final now = DateTime.now();
    final midnight = DateTime(now.year, now.month, now.day + 1);
    return BuddyWait(
      key: const ValueKey('limit'),
      kid: _kid,
      start: DateTime(now.year, now.month, now.day),
      until: midnight,
      title: 'Time’s up for today',
      subtitle: 'You used your $t of ${widget.app.label}. It opens again at midnight.',
      actions: [
        FilledButton(onPressed: () => _exit(open: false), child: const Text('Back to home')),
        if (store.hasPin)
          TextButton(
            onPressed: _pinExtra,
            child: const Text('Parent: 15 more minutes', style: TextStyle(color: Color(0xFFB0A68E))),
          )
        else if (!_kid)
          TextButton(
            onPressed: () {
              setState(() => _emergency = true);
              _start();
            },
            child: const Text('10 more minutes (3 hard answers in a row)', style: TextStyle(color: Color(0xFFB0A68E))),
          ),
      ],
    );
  }

  Widget _detox(BuildContext context) {
    final ultra = _cfg.inUltraLock;
    final until = DateTime.fromMillisecondsSinceEpoch(_cfg.detoxUntil);
    final startMs = store.detoxStart;
    final start = startMs > 0 && startMs < _cfg.detoxUntil ? DateTime.fromMillisecondsSinceEpoch(startMs) : DateTime.now();
    return BuddyWait(
      key: const ValueKey('detox'),
      kid: _kid,
      start: start,
      until: until,
      title: ultra ? 'Ultra lock is on' : 'Detox in progress',
      subtitle: '${widget.app.label} stays closed until ${lockEndText(context, until)}.',
      actions: [
        FilledButton(onPressed: () => _exit(open: false), child: const Text('Back to home')),
        if (!ultra && !_kid)
          TextButton(
            onPressed: () {
              setState(() => _emergency = true);
              _start();
            },
            child: const Text('Emergency unlock (3 hard answers in a row)', style: TextStyle(color: Color(0xFFB0A68E))),
          ),
      ],
    );
  }

  String _awareness() {
    final mins = _todayMs ~/ 60000;
    if (_kid) {
      final n = store.kidName;
      return n.isEmpty ? 'Answer one to play!' : 'Hi $n! Answer one to play';
    }
    if (widget.demo) return 'Answer one question to open it';
    if (_todayOpens <= 1 && mins < 1) return 'First open today';
    final t = mins < 60 ? '$mins min' : '${mins ~/ 60}h ${mins % 60}m';
    return 'Today: $t · ${_ordinal(_todayOpens)} open';
  }

  String _ordinal(int n) {
    final suffix = (n % 100 >= 11 && n % 100 <= 13)
        ? 'th'
        : switch (n % 10) {
            1 => 'st',
            2 => 'nd',
            3 => 'rd',
            _ => 'th',
          };
    return '$n$suffix';
  }

  Widget _header(BuildContext context) {
    final lf = context.lf;
    final heavy = _todayMs >= 60 * 60000 && !_kid;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppIcon(widget.app.package, size: 38, label: widget.app.label),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.app.label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                    if (!heavy)
                      Text(_awareness(), style: TextStyle(color: lf.muted, fontSize: 14.5, fontWeight: FontWeight.w500)),
                  ],
                ),
              ),
              // Strict mode: no way round the question here (Home still leaves the app).
              if (!store.hardLock || widget.demo)
                TextButton(
                  onPressed: () => _exit(open: false),
                  child: Text('Not now', style: TextStyle(color: lf.muted)),
                ),
            ],
          ),
          // Over an hour today: the moment to stop and think, so it gets the whole line.
          if (heavy)
            Padding(
              padding: const EdgeInsets.fromLTRB(0, 8, 8, 4),
              child: Text(
                '${_awareness()}\nWorth it?',
                style: TextStyle(color: lf.danger, fontSize: 19, fontWeight: FontWeight.w800, height: 1.25),
              ),
            ),
        ],
      ),
    );
  }

  /// Pro ended: locks keep working for a few days; say so plainly and say what to do.
  Widget _graceNotice(BuildContext context) {
    final lf = context.lf;
    final days = store.graceDaysLeft;
    final trialOnly = store.proVia == 'trial';
    return Container(
      width: double.infinity,
      color: lf.accentSoft,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Text(
        '${trialOnly ? 'Your free month of Pro' : 'Your Pro'} has ended. The free plan locks $kFreeAppLimit apps: '
        'open LockFeed to choose which to keep. In $days day${days == 1 ? '' : 's'} we keep your $kFreeAppLimit most-used.',
        style: TextStyle(fontSize: 12.5, height: 1.3, color: lf.text),
      ),
    );
  }

  Widget _quiz(BuildContext context) {
    final s = _session!;
    return Column(
      key: const ValueKey('quiz'),
      children: [
        _header(context),
        if (store.inGrace && !widget.demo) _graceNotice(context),
        Divider(color: context.lf.border, height: 1),
        Expanded(child: _quizBody(context, s)),
      ],
    );
  }

  Widget _quizBody(BuildContext context, QuizSession s) {
    final n = _freePass;
    return QuizView(
      session: s,
      title: categoryById(_kid || _picked ? _category : s.question.category).name,
      onBack: _confirmLeave,
      onTitleTap: _emergency || _kid ? null : () => _changeTopic(s),
      progress: _needed > 1 ? s.streak / _needed : (n == 0 ? null : (s.wrong / n).clamp(0.0, 1.0)),
      progressLabel: _needed > 1 ? '${s.streak}/$_needed in a row' : (n == 0 ? null : '${s.wrong}/$n missed'),
      footer: (context) {
        switch (s.phase) {
          case QuizPhase.asking:
            return Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                s.question.isChess
                    ? 'Tap a piece, then a square.'
                    : s.question.isPath
                        ? 'Drag from 1 through every square.'
                        : s.question.isPiano
                            ? 'Tap the keys. Turn your sound on.'
                            : 'Pick one answer.',
                textAlign: TextAlign.center,
                style: TextStyle(color: context.lf.muted, fontSize: 13),
              ),
            );
          case QuizPhase.correct:
            if (!s.streakDone) {
              return FilledButton(
                onPressed: s.next,
                child: Text('Right! ${s.streak} of $_needed in a row. Next'),
              );
            }
            return FilledButton(
              onPressed: () => _finish(true),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(widget.demo ? 'Continue' : 'Open ${widget.app.label}'),
                  const SizedBox(width: 8),
                  const Icon(Icons.arrow_forward_rounded, size: 20),
                ],
              ),
            );
          case QuizPhase.wrong:
            // A short pause after a miss: read the answer instead of tapping through.
            if (s.freePassReached) {
              return _Cooldown(
                key: ValueKey('w${s.asked}'),
                seconds: widget.demo ? 0 : 2,
                label: widget.demo ? 'Continue' : 'Open ${widget.app.label} anyway',
                onPressed: () => _finish(false),
              );
            }
            return _Cooldown(
              key: ValueKey('w${s.asked}'),
              seconds: widget.demo ? 0 : 3,
              label: n == 0 ? 'Try another question' : 'Try another (${s.attemptsLeft} left)',
              onPressed: () => s.next(),
            );
        }
      },
    );
  }

  Widget _result(BuildContext context, {required bool earned}) {
    final lf = context.lf;
    final s = _session;
    return SafeArea(
      key: ValueKey('result$earned'),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          children: [
            const Spacer(flex: 2),
            SuccessBurst(
              color: earned ? lf.success : lf.warm,
              icon: earned ? Icons.check_rounded : Icons.lock_open_rounded,
              size: 104,
            ),
            const SizedBox(height: 8),
            Text(earned ? 'Correct!' : 'Unlocked anyway', style: context.tt.headlineLarge),
            const SizedBox(height: 8),
            Text(
              earned
                  ? (widget.demo ? 'Nice! That’s how unlocking works.' : (_minutes == 0
                          ? '${widget.app.label} is open until you leave it.'
                          : 'You earned $_minutes minutes on ${widget.app.label}.'))
                  : 'Tough ones! You still learned ${s?.wrong ?? 0} new answers.',
              textAlign: TextAlign.center,
              style: TextStyle(color: lf.muted, fontSize: 15),
            ),
            const SizedBox(height: 24),
            if (s != null && s.question.isChess && earned)
              Panel(
                child: Row(
                  children: [
                    Text('Solution', style: TextStyle(color: lf.muted, fontWeight: FontWeight.w600)),
                    const Spacer(),
                    Text(s.question.correctText, style: const TextStyle(fontWeight: FontWeight.w700)),
                  ],
                ),
              )
            else if (s != null)
              Panel(
                child: Row(
                  children: [
                    Icon(Icons.local_fire_department_rounded, color: lf.warm),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        store.liveStreak > 0 ? '${store.liveStreak}-day learning streak' : 'Start a streak with a correct answer',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    Text('${store.today.correct} today', style: TextStyle(color: lf.muted)),
                  ],
                ),
              ),
            const Spacer(flex: 3),
            FilledButton(
              onPressed: () => _exit(open: true),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(widget.demo ? 'Done' : 'Open ${widget.app.label}'),
                  const SizedBox(width: 8),
                  const Icon(Icons.arrow_forward_rounded, size: 20),
                ],
              ),
            ),
            if (!widget.demo)
              TextButton(
                onPressed: () => _exit(open: false),
                child: Text('Back to home', style: TextStyle(color: lf.muted)),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

/// A button that stays disabled for a few seconds ("Read the answer · 3"), then enables.
class _Cooldown extends StatefulWidget {
  const _Cooldown({super.key, required this.seconds, required this.label, required this.onPressed});
  final int seconds;
  final String label;
  final VoidCallback onPressed;

  @override
  State<_Cooldown> createState() => _CooldownState();
}

class _CooldownState extends State<_Cooldown> {
  late int _left = widget.seconds;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    if (_left > 0) {
      _t = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted) return t.cancel();
        setState(() => _left--);
        if (_left <= 0) t.cancel();
      });
    }
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FilledButton(
        onPressed: _left > 0 ? null : widget.onPressed,
        child: Text(_left > 0 ? 'Read the answer · $_left' : widget.label),
      );
}

class _TypeSheet extends StatelessWidget {
  const _TypeSheet({required this.current, required this.options, required this.interests});
  final String current;
  final List<QuizCategory> options;
  final List<String> interests;

  @override
  Widget build(BuildContext context) {
    final sorted = [...options.where((c) => interests.contains(c.id)), ...options.where((c) => !interests.contains(c.id))];
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      maxChildSize: 0.9,
      builder: (context, ctrl) => ListView(
        controller: ctrl,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
            child: Text('Choose a topic', style: context.tt.titleLarge),
          ),
          for (final c in sorted)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Panel(
                onTap: () => Navigator.pop(context, c.id),
                borderColor: c.id == current ? context.cs.primary : null,
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    CategoryBadge(c),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(c.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                          Text(c.subtitle, style: TextStyle(color: context.lf.muted, fontSize: 12.5)),
                        ],
                      ),
                    ),
                    if (c.id == current) Icon(Icons.check_circle_rounded, color: context.cs.primary),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
