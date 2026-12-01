import 'package:flutter/material.dart';

import '../app/scope.dart';
import '../app/theme.dart';
import '../pro/paywall.dart';
import '../data/models.dart';
import 'widgets.dart';

/// Writing your own questions is a Pro feature.
void openCustomQuestions(BuildContext context) {
  if (!requirePro(context, 'Your own questions are a Pro feature')) return;
  Navigator.push(context, MaterialPageRoute(builder: (_) => const CustomQuestionsScreen()));
}

class CustomQuestionsScreen extends StatelessWidget {
  const CustomQuestionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    return Scaffold(
      appBar: AppBar(title: const Text('My questions')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(context, null),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add question'),
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final items = store.custom;
          if (items.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const EmptyState(
                    icon: Icons.edit_note_rounded,
                    title: 'Write your own flashcards',
                    body: 'Studying for something specific? Add questions here. They show up when “My Questions” is on in Topics.',
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () => _edit(context, null),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Add your first question'),
                  ),
                ],
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              final q = items[i];
              return Dismissible(
                key: ValueKey(q.id),
                direction: DismissDirection.endToStart,
                onDismissed: (_) => _delete(context, i),
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 20),
                  child: Icon(Icons.delete_outline_rounded, color: context.lf.danger),
                ),
                child: Panel(
                  onTap: () => _edit(context, q),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(q.prompt, style: const TextStyle(fontWeight: FontWeight.w600)),
                            const SizedBox(height: 4),
                            Text('Answer: ${q.options[q.answer]}', style: TextStyle(color: context.lf.success, fontSize: 13)),
                            const SizedBox(height: 2),
                            Text('Tap to edit · swipe left to delete', style: TextStyle(color: context.lf.muted, fontSize: 11.5)),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Delete',
                        icon: Icon(Icons.delete_outline_rounded, color: context.lf.danger),
                        onPressed: () => _delete(context, i),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  /// Deletes with an Undo, so a mis-tap never loses a question.
  Future<void> _delete(BuildContext context, int i) async {
    final store = context.store;
    final list = List.of(store.custom);
    final removed = list.removeAt(i);
    await store.saveCustom(list);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: const Text('Question deleted'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () {
            final now = List.of(store.custom);
            now.insert(i.clamp(0, now.length), removed);
            store.saveCustom(now);
          },
        ),
      ));
  }

  Future<void> _edit(BuildContext context, Question? q) {
    final store = context.store;
    // The editor saves directly, so "Save & add another" can keep going without leaving.
    return Navigator.push<void>(
      context,
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => _Editor(
          initial: q,
          onSave: (result) {
            final list = List.of(store.custom);
            final i = list.indexWhere((e) => e.id == result.id);
            i >= 0 ? list[i] = result : list.add(result);
            return store.saveCustom(list);
          },
        ),
      ),
    );
  }
}

class _Editor extends StatefulWidget {
  const _Editor({this.initial, required this.onSave});
  final Question? initial;
  final Future<void> Function(Question) onSave;

  @override
  State<_Editor> createState() => _EditorState();
}

class _EditorState extends State<_Editor> {
  late Question? _initial = widget.initial;
  late final _q = TextEditingController(text: widget.initial?.prompt);
  late final _opts = List.generate(4, (i) {
    final o = widget.initial?.options;
    return TextEditingController(text: o != null && i < o.length ? o[i] : '');
  });
  late final _exp = TextEditingController(text: widget.initial?.explanation);
  late int _answer = widget.initial?.answer ?? 0;
  int _added = 0;

  @override
  void dispose() {
    _q.dispose();
    _exp.dispose();
    for (final c in _opts) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save({bool another = false}) async {
    final opts = _opts.map((c) => c.text.trim()).toList();
    final filled = [for (var i = 0; i < 4; i++) if (opts[i].isNotEmpty) i];
    final problem = _q.text.trim().isEmpty
        ? 'Write the question first.'
        : filled.length < 2
            ? 'Add at least two answers.'
            : !filled.contains(_answer)
                ? 'The answer marked as correct is empty. Tap the circle next to the right one.'
                : null;
    if (problem != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(problem)));
      return;
    }
    await widget.onSave(
      Question(
        id: _initial?.id ?? 'custom:${DateTime.now().microsecondsSinceEpoch}',
        category: 'custom',
        topic: 'My question',
        prompt: _q.text.trim(),
        options: [for (final i in filled) opts[i]],
        answer: filled.indexOf(_answer),
        explanation: _exp.text.trim().isEmpty ? null : _exp.text.trim(),
        difficulty: 2,
      ),
    );
    if (!mounted) return;
    if (!another) {
      Navigator.pop(context);
      return;
    }
    setState(() {
      _added++;
      _initial = null;
      _answer = 0;
      _q.clear();
      _exp.clear();
      for (final c in _opts) {
        c.clear();
      }
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('Saved. $_added added so far.'), duration: const Duration(seconds: 1)));
  }

  @override
  Widget build(BuildContext context) {
    final lf = context.lf;
    return Scaffold(
      appBar: AppBar(
        title: Text(_initial == null ? 'New question' : 'Edit question'),
        actions: [TextButton(onPressed: _save, child: const Text('Save')), const SizedBox(width: 8)],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: Row(
            children: [
              if (_initial == null) ...[
                Expanded(child: OutlinedButton(onPressed: () => _save(another: true), child: const Text('Save & add another'))),
                const SizedBox(width: 10),
              ],
              Expanded(child: FilledButton(onPressed: _save, child: const Text('Save question'))),
            ],
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          TextField(
            controller: _q,
            maxLines: null,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Question'),
          ),
          const SizedBox(height: 18),
          Text('Answers: tap the circle next to the right one', style: TextStyle(color: lf.muted, fontSize: 13)),
          const SizedBox(height: 10),
          for (var i = 0; i < 4; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(24),
                    onTap: () => setState(() => _answer = i),
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Icon(
                        _answer == i ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                        size: 28,
                        color: _answer == i ? lf.success : lf.muted,
                      ),
                    ),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _opts[i],
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText: 'Answer ${String.fromCharCode(65 + i)}${i >= 2 ? ' (optional)' : ''}',
                        helperText: _answer == i ? 'Correct answer' : null,
                        helperStyle: TextStyle(color: lf.success, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          TextField(
            controller: _exp,
            maxLines: null,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Explanation (optional)'),
          ),
        ],
      ),
    );
  }
}
