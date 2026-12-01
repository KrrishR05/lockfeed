import 'dart:async';

import 'package:flutter/material.dart';

import '../app/scope.dart';
import '../app/theme.dart';
import '../data/categories.dart';
import '../data/models.dart';
import '../pro/paywall.dart';
import 'widgets.dart';

const kMockQuestions = 20;
const kMockMinutes = 15;

/// Topics a mock test can draw from: the ones answered by picking an option.
const _mockTopics = {'gk', 'upsc', 'state', 'jee', 'neet', 'maths', 'reasoning', 'english', 'tech', 'science', 'geo'};

/// Pro: a timed test from the user's exam syllabus (or their topics), marked only at the end.
Future<void> openMockTest(BuildContext context) async {
  if (!requirePro(context, 'Mock tests are a Pro feature')) return;
  await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MockTestScreen()));
}

class MockTestScreen extends StatefulWidget {
  const MockTestScreen({super.key});

  @override
  State<MockTestScreen> createState() => _MockTestScreenState();
}

class _MockTestScreenState extends State<MockTestScreen> {
  List<Question> _qs = const [];
  late List<int?> _picked;

  /// null = the exam's syllabus (or the user's topics); otherwise one topic id.
  String? _only;
  int _at = 0;
  int _left = kMockMinutes * 60;
  Timer? _timer;
  bool _done = false;

  /// Topics with questions that a mock test can use, for the picker.
  List<String> get _choices =>
      [for (final c in kCategories) if (_mockTopics.contains(c.id) && context.bank.hasContent(c.id)) c.id];

  String get _label => _only != null
      ? categoryById(_only!).name
      : (context.store.exam != null ? (context.store.examName.isNotEmpty ? context.store.examName : context.store.exam!.name) : 'Mixed');

  List<String> get _topics {
    final store = context.store;
    final bank = context.bank;
    if (_only != null) return [_only!];
    var t = (store.exam?.topics ?? const <String>[]).where(_mockTopics.contains).toList();
    if (t.isEmpty) t = store.allowedInterests.where(_mockTopics.contains).toList();
    t = t.where((c) => bank.hasContent(c)).toList();
    return t.isEmpty ? ['gk'] : t;
  }

  void _start() {
    final bank = context.bank;
    final topics = _topics;
    final seen = <String>{};
    final qs = <Question>[];
    var tries = 0;
    while (qs.length < kMockQuestions && tries < kMockQuestions * 8) {
      tries++;
      final q = bank.nextIn(topics[qs.length % topics.length], difficulty: 2, seen: seen);
      if (q.isInteractive || q.isStroop || q.options.length < 2 || seen.contains(q.id)) continue;
      seen.add(q.id);
      qs.add(q);
    }
    setState(() {
      _qs = qs;
      _picked = List.filled(qs.length, null);
      _at = 0;
      _left = kMockMinutes * 60;
      _done = false;
    });
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_left <= 1) {
        _finish();
      } else {
        setState(() => _left--);
      }
    });
  }

  int get _score {
    var s = 0;
    for (var i = 0; i < _qs.length; i++) {
      if (_picked[i] == _qs[i].answer) s++;
    }
    return s;
  }

  Future<void> _finish() async {
    if (_done) return;
    _timer?.cancel();
    final store = context.store;
    setState(() => _done = true);
    if (_qs.isNotEmpty) await store.saveMock(_score, _qs.length, topic: _label, secs: kMockMinutes * 60 - _left);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final running = _qs.isNotEmpty && !_done;
    return PopScope(
      canPop: !running,
      onPopInvokedWithResult: (popped, _) async {
        if (popped) return;
        final leave = await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            title: const Text('Leave the test?'),
            content: const Text('Your answers so far won’t be saved.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Keep going')),
              TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Leave')),
            ],
          ),
        );
        if (leave == true && context.mounted) {
          _timer?.cancel();
          setState(() => _qs = const []);
          Navigator.pop(context);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Mock test'),
          actions: [
            if (running)
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Center(
                  child: Pill(
                    '${_left ~/ 60}:${(_left % 60).toString().padLeft(2, '0')}',
                    icon: Icons.timer_outlined,
                    color: _left < 60 ? context.lf.danger : context.lf.text,
                  ),
                ),
              ),
          ],
        ),
        body: SafeArea(child: _qs.isEmpty ? _intro(context) : (_done ? _result(context) : _question(context))),
      ),
    );
  }

  Widget _intro(BuildContext context) {
    final lf = context.lf;
    final store = context.store;
    final (best, of) = store.mockBest;
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
      children: [
        Text('$kMockQuestions questions, $kMockMinutes minutes', style: context.tt.headlineSmall),
        const SizedBox(height: 8),
        Text(
          'Like the real paper: no hints, no answers until the end. Then you see your score and every question you missed.',
          style: TextStyle(color: lf.muted, height: 1.4),
        ),
        const SizedBox(height: 18),
        Text('Pick a test', style: context.tt.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: Text(store.exam != null ? 'My exam (${_labelFor(null)})' : 'Mixed (my topics)'),
              selected: _only == null,
              onSelected: (_) => setState(() => _only = null),
            ),
            for (final id in _choices)
              ChoiceChip(
                label: Text(categoryById(id).name),
                selected: _only == id,
                onSelected: (_) => setState(() => _only = id),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Text('Questions from: ${_topics.map((t) => categoryById(t).name).join(', ')}',
            style: TextStyle(color: lf.muted, fontSize: 12.5, height: 1.4)),
        if (of > 0) ...[
          const SizedBox(height: 10),
          Panel(
            color: lf.accentSoft,
            child: Row(
              children: [
                const Icon(Icons.emoji_events_rounded),
                const SizedBox(width: 10),
                Text('Your best: $best / $of', style: const TextStyle(fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ],
        const SizedBox(height: 20),
        FilledButton(onPressed: _start, child: const Text('Start the test')),
        if (store.mockHistory.isNotEmpty) ...[
          const SectionTitle('Your past tests'),
          Panel(
            child: Column(
              children: [
                for (final h in store.mockHistory.take(15))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${h['topic'] == '' ? 'Mock test' : h['topic']}',
                                  style: const TextStyle(fontWeight: FontWeight.w600)),
                              Text(_when(h['at'] as int), style: TextStyle(color: lf.muted, fontSize: 12)),
                            ],
                          ),
                        ),
                        Text('${h['score']} / ${h['of']}',
                            style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: (h['score'] as int) * 2 >= (h['of'] as int) ? lf.success : lf.danger)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  String _labelFor(String? only) {
    final store = context.store;
    if (only != null) return categoryById(only).name;
    return store.examName.isNotEmpty ? store.examName : (store.exam?.name ?? 'Mixed');
  }

  static const _mon = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

  String _when(int ms) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    final now = DateTime.now();
    final t = '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    if (d.year == now.year && d.month == now.month && d.day == now.day) return 'Today, $t';
    return '${d.day} ${_mon[d.month - 1]}, $t';
  }

  Widget _question(BuildContext context) {
    final lf = context.lf;
    final q = _qs[_at];
    final last = _at == _qs.length - 1;
    final answered = _picked.where((p) => p != null).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
          child: Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(value: (_at + 1) / _qs.length, minHeight: 6, backgroundColor: lf.border),
                ),
              ),
              const SizedBox(width: 10),
              Text('${_at + 1} / ${_qs.length}', style: TextStyle(color: lf.muted, fontWeight: FontWeight.w600, fontSize: 12.5)),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            children: [
              Text(categoryById(q.category).name, style: TextStyle(color: lf.muted, fontWeight: FontWeight.w600, fontSize: 12.5)),
              const SizedBox(height: 8),
              Text(q.prompt, style: context.tt.titleLarge?.copyWith(fontWeight: FontWeight.w600, height: 1.35)),
              if (q.code != null) ...[
                const SizedBox(height: 12),
                Panel(
                  flat: true,
                  child: Text(q.code!, style: const TextStyle(fontFamily: 'monospace', fontSize: 14, height: 1.45)),
                ),
              ],
              const SizedBox(height: 16),
              for (var i = 0; i < q.options.length; i++) ...[
                Panel(
                  flat: true,
                  radius: 14,
                  color: _picked[_at] == i ? lf.accentSoft : null,
                  borderColor: _picked[_at] == i ? context.cs.primary : null,
                  onTap: () => setState(() => _picked[_at] = i),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  child: Row(
                    children: [
                      Icon(_picked[_at] == i ? Icons.radio_button_checked_rounded : Icons.radio_button_unchecked_rounded,
                          color: _picked[_at] == i ? context.cs.primary : lf.muted),
                      const SizedBox(width: 12),
                      Expanded(child: Text(q.options[i], style: const TextStyle(fontSize: 15.5, height: 1.3))),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Row(
            children: [
              if (_at > 0) ...[
                Expanded(child: OutlinedButton(onPressed: () => setState(() => _at--), child: const Text('Back'))),
                const SizedBox(width: 10),
              ],
              Expanded(
                flex: 2,
                child: FilledButton(
                  onPressed: last ? _finish : () => setState(() => _at++),
                  child: Text(last ? 'Finish ($answered of ${_qs.length} answered)' : (_picked[_at] == null ? 'Skip' : 'Next')),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _result(BuildContext context) {
    final lf = context.lf;
    final score = _score;
    final pct = (score * 100 / _qs.length).round();
    final byTopic = <String, List<int>>{};
    for (var i = 0; i < _qs.length; i++) {
      final t = byTopic.putIfAbsent(_qs[i].category, () => [0, 0]);
      t[1]++;
      if (_picked[i] == _qs[i].answer) t[0]++;
    }
    final missed = [
      for (var i = 0; i < _qs.length; i++)
        if (_picked[i] != _qs[i].answer) i
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        Panel(
          color: lf.accentSoft,
          child: Column(
            children: [
              Text('$score / ${_qs.length}', style: TextStyle(fontFamily: kHand, fontSize: 64, height: 1, color: lf.text)),
              const SizedBox(height: 4),
              Text(
                pct >= 80 ? '$pct%. Strong. Keep this up.' : pct >= 50 ? '$pct%. Getting there.' : '$pct%. Review the misses below and try again.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
        const SectionTitle('By topic'),
        Panel(
          child: Column(
            children: [
              for (final e in byTopic.entries)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      Expanded(child: Text(categoryById(e.key).name, style: const TextStyle(fontWeight: FontWeight.w600))),
                      Text('${e.value[0]} / ${e.value[1]}',
                          style: TextStyle(
                              fontWeight: FontWeight.w700, color: e.value[0] * 2 >= e.value[1] ? lf.success : lf.danger)),
                    ],
                  ),
                ),
            ],
          ),
        ),
        if (missed.isNotEmpty) ...[
          SectionTitle('Missed (${missed.length})'),
          for (final i in missed)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Panel(
                flat: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_qs[i].prompt, style: const TextStyle(fontWeight: FontWeight.w700, height: 1.3)),
                    const SizedBox(height: 6),
                    if (_picked[i] != null)
                      Text('You: ${_qs[i].options[_picked[i]!]}', style: TextStyle(color: lf.danger))
                    else
                      Text('Not answered', style: TextStyle(color: lf.muted)),
                    Text('Answer: ${_qs[i].correctText}', style: TextStyle(color: lf.success, fontWeight: FontWeight.w600)),
                    if (_qs[i].explanation != null) ...[
                      const SizedBox(height: 4),
                      Text(_qs[i].explanation!, style: TextStyle(color: lf.muted, height: 1.35)),
                    ],
                  ],
                ),
              ),
            ),
        ],
        const SizedBox(height: 8),
        FilledButton(onPressed: _start, child: const Text('Take another test')),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Done')),
      ],
    );
  }
}
