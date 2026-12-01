import 'package:flutter/material.dart';

import '../app/scope.dart';
import '../app/theme.dart';
import '../data/categories.dart';
import '../pro/paywall.dart';
import '../pro/topic_access.dart';
import '../data/states.dart';
import '../data/vocab.dart';
import 'custom_questions.dart';
import 'kids_and_language.dart';
import 'onboarding.dart';
import 'sources_screen.dart';
import 'widgets.dart';

class InterestsScreen extends StatefulWidget {
  const InterestsScreen({super.key});

  @override
  State<InterestsScreen> createState() => _InterestsScreenState();
}

class _InterestsScreenState extends State<InterestsScreen> {
  late final Set<String> _sel = context.store.interests.toSet();

  void _save() => context.store.setInterests(kCategories.map((c) => c.id).where(_sel.contains).toList());

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final bank = context.bank;
    return Scaffold(
      appBar: AppBar(title: const Text('Topics')),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: [
            Text('Unlock questions are picked from the topics you turn on.', style: TextStyle(color: context.lf.muted)),
            const SizedBox(height: 16),
            for (final c in kCategories.where((c) => c.listed)) ...[
              Panel(
                padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
                // The whole card opens the language / question editor for those two topics.
                onTap: c.id == 'lang'
                    ? () => pickLanguage(context)
                    : c.id == 'custom'
                        ? () => openCustomQuestions(context)
                        : c.id == 'state'
                            ? () => pickState(context)
                            : null,
                child: Row(
                  children: [
                    CategoryBadge(c),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(c.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                          const SizedBox(height: 2),
                          Text(_detail(c, bank.count(c.id), store.custom.length),
                              style: TextStyle(color: context.lf.muted, fontSize: 12.5)),
                          if (c.id == 'state') ...[
                            const SizedBox(height: 6),
                            _ActionChip(
                              icon: Icons.map_rounded,
                              label: store.homeState == null ? 'Pick your state' : 'Change state',
                              onTap: () => pickState(context),
                            ),
                          ],
                          if (c.id == 'lang' || c.id == 'custom') ...[
                            const SizedBox(height: 6),
                            _ActionChip(
                              icon: c.id == 'lang' ? Icons.translate_rounded : Icons.edit_rounded,
                              label: c.id == 'lang'
                                  ? 'Change language'
                                  : (store.custom.isEmpty ? 'Add questions' : 'Edit questions'),
                              onTap: c.id == 'lang' ? () => pickLanguage(context) : () => openCustomQuestions(context),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (!store.topicOpen(c.id))
                      const ProBadge(small: true)
                    else if (c.id == store.freeTopic && !store.hasPro)
                      Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: Text('Free pick', style: TextStyle(color: context.lf.success, fontWeight: FontWeight.w700, fontSize: 12)),
                      ),
                    Switch(
                      // A Pro topic the free plan can't use shows off, not "on but ignored".
                      value: _sel.contains(c.id) && store.topicOpen(c.id),
                      onChanged: c.id == 'custom' && store.custom.isEmpty
                          ? null
                          : (v) async {
                              // Pick the state first: closing that sheet must not use up the free exam pick.
                              if (v && c.id == 'state' && store.homeState == null) {
                                if (!await pickState(context)) return;
                              }
                              if (v && (!context.mounted || !await openTopic(context, c))) return;
                              if (!v && _sel.where(store.topicOpen).length <= 1) return;
                              setState(() => v ? _sel.add(c.id) : _sel.remove(c.id));
                              _save();
                              if (v && c.id == 'lang' && context.mounted) pickLanguage(context);
                            },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
            const SizedBox(height: 12),
            Text('Difficulty', style: context.tt.titleMedium),
            const SizedBox(height: 10),
            DifficultyPicker(value: store.difficulty, onChanged: store.setDifficulty),
            const SizedBox(height: 16),
            const DisclaimerLine(),
          ],
        ),
      ),
    );
  }

  String _detail(QuizCategory c, int count, int custom) {
    return switch (c.id) {
      'maths' => 'Unlimited generated questions${count > 0 ? ' + $count classics' : ''}',
      'reasoning' || 'music' || 'geo' => 'Unlimited generated + $count curated',
      'chess' => '$count puzzles • ${c.subtitle}',
      'path' => 'Unlimited new puzzles • 4×4 to 6×6',
      'piano' || 'focus' => 'Unlimited • ${c.subtitle}',
      'lang' => 'Learning ${languageByCode(context.store.learnLang).name}',
      'state' => context.store.homeState == null ? 'Pick your state to start' : '${stateName(context.store.homeState)} • $count questions',
      'custom' => custom == 0 ? 'Add your own questions first' : '$custom question${custom == 1 ? '' : 's'}',
      _ => '$count questions • ${c.subtitle}',
    };
  }
}

class _ActionChip extends StatelessWidget {
  const _ActionChip({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: kYellow,
        shape: StadiumBorder(side: BorderSide(color: context.lf.ink, width: 1.4)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 16, color: kInk),
                const SizedBox(width: 6),
                Text(label, style: const TextStyle(fontWeight: FontWeight.w700, color: kInk, fontSize: 13)),
              ],
            ),
          ),
        ),
      );
}
