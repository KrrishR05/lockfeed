import 'package:flutter/material.dart';

import '../app/scope.dart';
import '../app/theme.dart';
import '../data/categories.dart';
import '../data/exams.dart';
import '../pro/paywall.dart';
import 'practice.dart';
import 'widgets.dart';
import 'kids_and_language.dart';

Future<void> openExamSetup(BuildContext context) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => const ExamSetupScreen()));

/// Home card: days left, today's target and how far along it is.
class ExamCard extends StatelessWidget {
  const ExamCard({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final lf = context.lf;
    final e = store.exam;
    final left = store.examDaysLeft;
    if (e == null || left == null) {
      return Panel(
        onTap: () => openExamSetup(context),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Icon(Icons.event_rounded, color: lf.text),
            const SizedBox(width: 12),
            const Expanded(
              child: Text('Preparing for an exam? Start a countdown', style: TextStyle(fontWeight: FontWeight.w600)),
            ),
            Icon(Icons.chevron_right_rounded, color: lf.muted),
          ],
        ),
      );
    }
    final name = store.examName.isNotEmpty ? store.examName : e.name;
    if (left < 0) {
      return Panel(
        onTap: () => openExamSetup(context),
        child: Row(
          children: [
            Expanded(
              child: Text('$name is done. Hope it went well! Set your next goal.',
                  style: const TextStyle(fontWeight: FontWeight.w600, height: 1.3)),
            ),
            Icon(Icons.chevron_right_rounded, color: lf.muted),
          ],
        ),
      );
    }
    final target = store.examTarget;
    final done = store.today.correct;
    final missing = e.topics.where((t) => !store.topicOpen(t)).toList();
    return Panel(
      onTap: () => openExamSetup(context),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(left == 0 ? 'Today' : '$left', style: TextStyle(fontFamily: kHand, fontSize: 46, height: 0.9, color: lf.text)),
              const SizedBox(width: 8),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(left == 0 ? 'is $name. You’ve got this.' : '${left == 1 ? 'day' : 'days'} to $name',
                      maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: (done / target).clamp(0, 1).toDouble(),
                    minHeight: 10,
                    backgroundColor: lf.border,
                    color: done >= target ? lf.success : kYellow,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text('$done / $target today', style: TextStyle(color: lf.muted, fontSize: 12.5, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  done >= target ? 'Today’s target done. Well played!' : 'Today’s target: ${target - done} more right answers',
                  style: TextStyle(fontWeight: FontWeight.w700, color: done >= target ? lf.success : lf.text),
                ),
              ),
              if (done < target)
                FilledButton(
                  style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 40), padding: const EdgeInsets.symmetric(horizontal: 16)),
                  onPressed: () => openPractice(context),
                  child: const Text('Practise now'),
                ),
            ],
          ),
          if (missing.isNotEmpty) ...[
            const SizedBox(height: 10),
            GestureDetector(
              onTap: () => openPro(context),
              child: Row(
                children: [
                  const ProBadge(small: true),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text('Add ${missing.map((t) => categoryById(t).name).join(' & ')} questions to your lock',
                        style: TextStyle(fontSize: 12.5, color: lf.text, fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class ExamSetupScreen extends StatefulWidget {
  const ExamSetupScreen({super.key});

  @override
  State<ExamSetupScreen> createState() => _ExamSetupScreenState();
}

class _ExamSetupScreenState extends State<ExamSetupScreen> {
  late String _id = context.store.examId ?? kExams.first.id;
  late DateTime? _date = context.store.examDate;
  late final _name = TextEditingController(text: context.store.examName);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _date != null && !_date!.isBefore(now) ? _date! : now.add(const Duration(days: 60)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 730)),
      helpText: 'Exam date',
    );
    if (d != null) setState(() => _date = d);
  }

  Future<void> _save() async {
    final store = context.store;
    // A state exam needs the state, so its questions are about the right state.
    if (_id == 'mpsc' && store.homeState == null && !await pickState(context)) return;
    await store.setExam(_id, _id == 'other' ? _name.text : '', _date!);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final lf = context.lf;
    final e = examById(_id);
    final canSave = _date != null && (_id != 'other' || _name.text.trim().isNotEmpty);
    return Scaffold(
      appBar: AppBar(title: const Text('Exam countdown')),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: [
            Text('LockFeed counts down to your exam, sets a daily goal that grows as the day gets closer, '
                'and can ask questions from that syllabus before your apps open.',
                style: TextStyle(color: lf.muted, height: 1.4)),
            const SectionTitle('Which exam?'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final x in kExams)
                  ChoiceChip(
                    label: Text(x.name),
                    selected: _id == x.id,
                    onSelected: (_) => setState(() => _id = x.id),
                  ),
              ],
            ),
            if (_id == 'other') ...[
              const SizedBox(height: 12),
              TextField(
                controller: _name,
                maxLength: 30,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(labelText: 'Exam name', hintText: 'e.g. Semester finals'),
              ),
            ],
            const SectionTitle('When is it?'),
            Panel(
              onTap: _pickDate,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  const Icon(Icons.calendar_month_rounded),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _date == null ? 'Pick the date' : MaterialLocalizations.of(context).formatFullDate(_date!),
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  Icon(Icons.edit_rounded, size: 18, color: lf.muted),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text('Check the official notice for the exact date.', style: TextStyle(color: lf.muted, fontSize: 12)),
            if (e.topics.isNotEmpty) ...[
              const SizedBox(height: 16),
              Panel(
                padding: const EdgeInsets.fromLTRB(16, 6, 8, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: store.examFocus,
                      onChanged: store.setExamFocus,
                      title: const Text('Exam focus', style: TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text('Lock questions come from: ${e.topics.map((t) => categoryById(t).name).join(', ')}'),
                    ),
                    if (e.topics.any((t) => !store.topicOpen(t)))
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Row(
                          children: [
                            const ProBadge(small: true),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${e.topics.where((t) => !store.topicOpen(t)).map((t) => categoryById(t).name).join(' & ')} '
                                'need Pro. Until then you get the free topics.',
                                style: TextStyle(fontSize: 12.5, color: lf.muted),
                              ),
                            ),
                            TextButton(onPressed: () => openPro(context), child: const Text('See Pro')),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),
            FilledButton(onPressed: canSave ? _save : null, child: const Text('Start countdown')),
            if (store.exam != null)
              TextButton(
                onPressed: () async {
                  await store.clearExam();
                  if (context.mounted) Navigator.pop(context);
                },
                child: Text('Remove countdown', style: TextStyle(color: lf.danger)),
              ),
          ],
        ),
      ),
    );
  }
}
