import 'package:flutter/material.dart';

import '../app/scope.dart';
import '../app/theme.dart';
import '../data/categories.dart';
import '../data/models.dart';
import '../quiz/quiz_view.dart';
import '../quiz/session.dart';
import '../pro/paywall.dart';
import '../pro/topic_access.dart';
import 'custom_questions.dart';
import 'exam.dart';
import 'kids_and_language.dart';
import 'daily.dart';
import 'mock_test.dart';
import 'widgets.dart';

Future<void> openPractice(BuildContext context, {String? category, List<Question>? pool, String? title}) {
  return Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => PracticeScreen(category: category, pool: pool, title: title)),
  );
}

class PracticeHub extends StatelessWidget {
  const PracticeHub({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final bank = context.bank;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final lf = context.lf;
        return SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              Text('Practice', style: context.tt.headlineMedium),
              const SizedBox(height: 4),
              Text('Learn freely — nothing gets locked or unlocked here.', style: TextStyle(color: lf.muted)),
              const SizedBox(height: 16),
              Panel(
                color: kYellow,
                onTap: () => openPractice(context),
                child: Row(
                  children: [
                    const Icon(Icons.shuffle_rounded, color: kInk, size: 28),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Quick mix', style: TextStyle(color: kInk, fontWeight: FontWeight.w700, fontSize: 16)),
                          SizedBox(height: 2),
                          Text('Random questions from your topics', style: TextStyle(color: Color(0xFF4A4336), fontSize: 13)),
                        ],
                      ),
                    ),
                    const Icon(Icons.play_arrow_rounded, color: kInk),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Panel(
                onTap: () => openMockTest(context),
                child: Row(
                  children: [
                    Icon(Icons.assignment_turned_in_rounded, color: lf.text, size: 28),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Mock test', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                          Text(
                            store.mockBest.$2 == 0
                                ? '$kMockQuestions questions in $kMockMinutes minutes, scored at the end'
                                : 'Best ${store.mockBest.$1} / ${store.mockBest.$2}. Beat it?',
                            style: TextStyle(color: lf.muted, fontSize: 12.5),
                          ),
                        ],
                      ),
                    ),
                    if (!store.hasPro) const ProBadge(small: true) else Icon(Icons.chevron_right_rounded, color: lf.muted),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Panel(
                      onTap: store.mistakes.isEmpty
                          ? null
                          : () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MistakesScreen())),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.replay_circle_filled_rounded, color: lf.danger),
                          const SizedBox(height: 8),
                          const Text('Review mistakes', style: TextStyle(fontWeight: FontWeight.w700)),
                          Text(store.mistakes.isEmpty ? 'All clear' : '${store.mistakes.length} to revisit',
                              style: TextStyle(color: lf.muted, fontSize: 12.5)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Panel(
                      onTap: () => openCustomQuestions(context),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.edit_note_rounded, color: context.cs.primary),
                          const SizedBox(height: 8),
                          const Text('My questions', style: TextStyle(fontWeight: FontWeight.w700)),
                          Text('${store.custom.length} written', style: TextStyle(color: lf.muted, fontSize: 12.5)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Panel(
                      onTap: () => openExamSetup(context),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.event_rounded, color: lf.text),
                          const SizedBox(height: 8),
                          const Text('Exam countdown', style: TextStyle(fontWeight: FontWeight.w700)),
                          Text(store.exam == null ? 'Set your exam date' : '${store.examDaysLeft ?? 0} days left',
                              style: TextStyle(color: lf.muted, fontSize: 12.5)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Panel(
                      onTap: () => openDaily(context),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.route_rounded, color: lf.text),
                          const SizedBox(height: 8),
                          const Text('Daily puzzle', style: TextStyle(fontWeight: FontWeight.w700)),
                          Text(store.dailyToday == null ? 'New one today' : 'Done today',
                              style: TextStyle(color: lf.muted, fontSize: 12.5)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SectionTitle('All topics'),
              for (final c in kCategories.where((c) => c.listed && (bank.hasContent(c.id, custom: store.custom) || c.id == 'state'))) ...[
                Panel(
                  padding: const EdgeInsets.all(12),
                  onTap: () async {
                    if (!await openTopic(context, c)) return;
                    if (c.id == 'state' && store.homeState == null) {
                      if (!context.mounted || !await pickState(context)) return;
                    }
                    if (context.mounted) openPractice(context, category: c.id);
                  },
                  child: Row(
                    children: [
                      CategoryBadge(c),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(c.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                            Text(c.blurb, style: TextStyle(color: lf.muted, fontSize: 12.5)),
                          ],
                        ),
                      ),
                      if (!store.topicOpen(c.id))
                        const ProBadge(small: true)
                      else
                        _Accuracy(stat: store.catStats[c.id]),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _Accuracy extends StatelessWidget {
  const _Accuracy({this.stat});
  final List<int>? stat;

  @override
  Widget build(BuildContext context) {
    final s = stat;
    if (s == null || s[0] == 0) return Icon(Icons.chevron_right_rounded, color: context.lf.muted);
    final pct = (s[1] * 100 / s[0]).round();
    return SizedBox(
      width: 40,
      height: 40,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CircularProgressIndicator(
            value: pct / 100,
            strokeWidth: 4,
            backgroundColor: context.lf.border,
            color: pct >= 70 ? context.lf.success : (pct >= 40 ? context.lf.warm : context.lf.danger),
          ),
          Text('$pct', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class PracticeScreen extends StatefulWidget {
  const PracticeScreen({super.key, this.category, this.pool, this.title});
  final String? category;
  final List<Question>? pool;
  final String? title;

  @override
  State<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends State<PracticeScreen> {
  late final QuizSession _s = QuizSession(
    bank: context.bank,
    store: context.store,
    categories: context.store.allowedInterests,
    forcedCategory: widget.category,
    pool: widget.pool,
    freePassAfter: 0,
  );

  @override
  void dispose() {
    _s.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.title ?? (widget.category == null ? 'Quick mix' : categoryById(widget.category!).name);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: _s,
          builder: (context, _) => QuizView(
            session: _s,
            title: title,
            onBack: () => Navigator.pop(context),
            progress: _s.asked == 0 ? 0 : _s.right / (_s.right + _s.wrong == 0 ? 1 : _s.right + _s.wrong),
            progressLabel: '${_s.right}/${_s.right + _s.wrong} correct',
            footer: (context) {
              if (_s.phase == QuizPhase.asking) {
                return TextButton.icon(
                  onPressed: () => _s.swap(widget.category),
                  icon: const Icon(Icons.skip_next_rounded),
                  label: const Text('Skip'),
                );
              }
              return FilledButton(
                onPressed: () {
                  _s.next();
                  final store = context.store;
                  if (store.coffeeDue) showProNudge(context, store);
                },
                child: const Text('Next question'),
              );
            },
          ),
        ),
      ),
    );
  }
}

class MistakesScreen extends StatelessWidget {
  const MistakesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    return Scaffold(
      appBar: AppBar(title: const Text('Review mistakes')),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final items = store.mistakes;
          if (items.isEmpty) {
            return const Center(
              child: EmptyState(icon: Icons.verified_rounded, title: 'All clear!', body: 'Questions you miss will show up here.'),
            );
          }
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                child: FilledButton.icon(
                  onPressed: () => openPractice(context, pool: List.of(items), title: 'Mistake review'),
                  icon: const Icon(Icons.replay_rounded),
                  label: Text('Retry ${items.length} question${items.length == 1 ? '' : 's'}'),
                ),
              ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final q = items[i];
                    final c = categoryById(q.category);
                    return Dismissible(
                      key: ValueKey(q.id),
                      direction: DismissDirection.endToStart,
                      onDismissed: (_) => store.clearMistake(q.id),
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        child: Icon(Icons.check_rounded, color: context.lf.success),
                      ),
                      child: Panel(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Pill(q.topic ?? c.name, color: c.color),
                            const SizedBox(height: 8),
                            Text(q.prompt, style: const TextStyle(fontWeight: FontWeight.w600, height: 1.35)),
                            if (q.code != null) ...[
                              const SizedBox(height: 6),
                              Text(q.code!, style: TextStyle(fontFamily: 'monospace', fontSize: 12.5, color: context.lf.muted)),
                            ],
                            const SizedBox(height: 8),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(Icons.check_circle_rounded, size: 18, color: context.lf.success),
                                const SizedBox(width: 6),
                                Expanded(child: Text(q.correctText, style: const TextStyle(fontWeight: FontWeight.w600))),
                              ],
                            ),
                            if (q.explanation != null) ...[
                              const SizedBox(height: 6),
                              Text(q.explanation!, style: TextStyle(color: context.lf.muted, height: 1.35)),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
