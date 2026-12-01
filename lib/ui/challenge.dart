import 'package:flutter/material.dart';

import '../app/scope.dart';
import '../app/theme.dart';
import '../quiz/quiz_view.dart';
import '../quiz/session.dart';

/// "Prove you mean it": [needed] right answers in a row on hard questions.
/// Used to pause LockFeed or switch off Ultra-strict mode. Returns true on success.
Future<bool> runChallenge(BuildContext context, {int needed = 3, required String title}) async {
  final ok = await Navigator.of(context).push<bool>(
    MaterialPageRoute(fullscreenDialog: true, builder: (_) => _ChallengeScreen(needed: needed, title: title)),
  );
  return ok ?? false;
}

class _ChallengeScreen extends StatefulWidget {
  const _ChallengeScreen({required this.needed, required this.title});
  final int needed;
  final String title;

  @override
  State<_ChallengeScreen> createState() => _ChallengeScreenState();
}

class _ChallengeScreenState extends State<_ChallengeScreen> {
  late final QuizSession _s = QuizSession(
    bank: context.bank,
    store: context.store,
    categories: context.store.allowedInterests,
    freePassAfter: 0,
    requiredStreak: widget.needed,
    difficultyOverride: 3,
  );

  @override
  void dispose() {
    _s.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: _s,
          builder: (context, _) => QuizView(
            session: _s,
            title: widget.title,
            onBack: () => Navigator.pop(context, false),
            progress: _s.streak / widget.needed,
            progressLabel: '${_s.streak}/${widget.needed} in a row',
            footer: (context) {
              if (_s.phase == QuizPhase.asking) {
                return Text('A wrong answer resets the count.',
                    textAlign: TextAlign.center, style: TextStyle(color: context.lf.muted, fontSize: 13));
              }
              if (_s.streakDone) {
                return FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Done'));
              }
              return FilledButton(
                onPressed: _s.next,
                child: Text(_s.phase == QuizPhase.correct ? 'Next (${_s.streak}/${widget.needed})' : 'Start again'),
              );
            },
          ),
        ),
      ),
    );
  }
}
