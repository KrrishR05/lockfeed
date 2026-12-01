import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'categories.dart';
import 'chess.dart';
import 'generators.dart';
import 'models.dart';

const _authored = ['gk', 'upsc', 'jee', 'neet', 'maths', 'reasoning', 'english', 'tech', 'science', 'geo', 'music', 'kids'];

/// Fraction of questions in a category that come from a generator instead of the bank.
const _generatedShare = {'science': 0.2, 'tech': 0.2, 'maths': 0.7, 'reasoning': 0.5, 'music': 0.55, 'geo': 0.45, 'path': 1.0, 'focus': 1.0, 'piano': 1.0, 'lang': 1.0, 'kids': 0.5};

Map<String, List<Question>> _parse(Map<String, String> raw) {
  final out = <String, List<Question>>{};
  raw.forEach((cat, text) {
    final list = jsonDecode(text) as List;
    if (cat == 'chess') {
      var i = 0;
      out[cat] = list.map((e) {
        final p = ChessPuzzle.fromJson(e as Map<String, dynamic>);
        return Question(
          id: 'chess:${i++}',
          category: 'chess',
          topic: p.title,
          prompt: p.subtitle,
          options: const [],
          answer: 0,
          difficulty: p.mateIn == 1 ? (e['d'] as int? ?? 1) : 3,
          chess: p,
        );
      }).toList(growable: false);
    } else if (cat == 'states') {
      // One set per state, served as the "state" category for the state the user picked.
      for (final e in list) {
        final m = e as Map<String, dynamic>;
        (out['state:${m['s']}'] ??= []).add(Question(
          id: m['id'] as String,
          category: 'state',
          topic: m['t'] as String?,
          prompt: m['q'] as String,
          options: (m['o'] as List).cast<String>(),
          answer: m['a'] as int,
          explanation: m['e'] as String?,
          difficulty: m['d'] as int? ?? 2,
        ));
      }
    } else {
      out[cat] = list.map((e) {
        final m = e as Map<String, dynamic>;
        return Question(
          id: m['id'] as String,
          category: cat,
          topic: m['t'] as String?,
          prompt: m['q'] as String,
          code: m['k'] as String?,
          options: (m['o'] as List).cast<String>(),
          answer: m['a'] as int,
          explanation: m['e'] as String?,
          difficulty: m['d'] as int? ?? 2,
        );
      }).toList(growable: false);
    }
  });
  return out;
}

/// Questions whose options must stay in their written order.
final _fixedOrder = RegExp(r'\b(only|both|neither|all of the above|none of the above|1 and 2|2 and 3)\b', caseSensitive: false);

class QuestionBank {
  QuestionBank._(this._data);

  final Map<String, List<Question>> _data;
  final _rng = Random();
  late final _gen = Generators(_rng);

  static QuestionBank? _instance;
  static Future<QuestionBank>? _loading;

  static Future<QuestionBank> load() {
    if (_instance != null) return Future.value(_instance);
    return _loading ??= () async {
      final raw = <String, String>{};
      for (final c in [..._authored, 'chess', 'states']) {
        try {
          raw[c] = await rootBundle.loadString('assets/q/$c.json');
        } catch (e) {
          // Best effort: the app works without it.
          debugPrint('LockFeed: load questions $c failed: $e');
        }
      }
      final data = await compute(_parse, raw);
      return _instance = QuestionBank._(data);
    }();
  }

  /// The user's state for the "State PSC" topic (set by Store in each isolate).
  static String? homeState;

  /// Kids mode options (set by Store in each isolate): pictures only for children who can't read yet,
  /// and a Hindi line under each picture question.
  static bool kidPictures = false;
  static bool kidHindi = false;

  String _key(String cat) => cat == 'state' ? 'state:${homeState ?? ''}' : cat;

  int count(String cat) => _data[_key(cat)]?.length ?? 0;

  /// How many states have their own set.
  int get stateSets => _data.keys.where((k) => k.startsWith('state:')).length;

  int get totalAuthored => _data.values.fold(0, (a, b) => a + b.length);

  bool hasContent(String cat, {List<Question> custom = const []}) {
    if (cat == 'custom') return custom.isNotEmpty;
    return count(cat) > 0 || _generatedShare.containsKey(cat);
  }

  /// Pick a fresh question from one of [cats].
  Question next({
    required List<String> cats,
    required int difficulty,
    required Set<String> seen,
    List<String> order = const [],
    List<Question> custom = const [],
    String? avoidId,
    String lang = 'es',
  }) {
    var pool = cats.where((c) => hasContent(c, custom: custom)).toList();
    if (pool.isEmpty) pool = List.of(kDefaultInterests);
    // A topic with many unseen questions is picked more often than one that is nearly used up, so a
    // small topic doesn't repeat while a big one still has fresh questions.
    int weight(String c) {
      if (_generatedShare[c] == 1.0) return 40;
      if (c == 'custom') return max(4, custom.length);
      final list = _data[_key(c)] ?? const <Question>[];
      final unseen = list.where((q) => !seen.contains(q.id)).length;
      final base = _generatedShare.containsKey(c) ? 25 : 0;
      return max(4, min(60, unseen + base));
    }

    final weights = [for (final c in pool) weight(c)];
    var r = _rng.nextInt(weights.fold(0, (a, b) => a + b));
    var cat = pool.last;
    for (var i = 0; i < pool.length; i++) {
      if (r < weights[i]) {
        cat = pool[i];
        break;
      }
      r -= weights[i];
    }
    return nextIn(cat, difficulty: difficulty, seen: seen, order: order, custom: custom, avoidId: avoidId, lang: lang);
  }

  Question nextIn(
    String cat, {
    required int difficulty,
    required Set<String> seen,
    List<String> order = const [],
    List<Question> custom = const [],
    String? avoidId,
    String lang = 'es',
  }) {
    if (cat == 'custom' && custom.isNotEmpty) {
      final c = custom.where((q) => q.id != avoidId).toList();
      return shuffleOptions((c.isEmpty ? custom : c)[_rng.nextInt(c.isEmpty ? custom.length : c.length)]);
    }
    if (cat == 'kids' && kidPictures) return _gen.kidsPicture(hindi: kidHindi);
    final share = _generatedShare[cat];
    var list = _data[_key(cat)] ?? const <Question>[];
    if (share != null && (list.isEmpty || _rng.nextDouble() < share)) return _generate(cat, difficulty, lang);
    if (list.isEmpty) return _gen.maths(difficulty);
    // GK prefers one side (India or world) per question, but never repeats while the other side has unseen ones.
    final pool = cat == 'gk' ? _gkMix(list) : list;

    // The same question can sit in two topics (JEE and NEET, GK and UPSC) under different ids: seen once
    // counts as seen in both.
    final seenPrompts = <String>{for (final id in seen) ?_promptOf(id)};
    bool fresh(Question q) => !seen.contains(q.id) && q.id != avoidId && !seenPrompts.contains(_norm(q));

    bool fits(Question q) => switch (difficulty) {
          1 => q.difficulty == 1,
          2 => q.difficulty <= 2,
          3 => q.difficulty >= 2,
          _ => true,
        };

    var cands = pool.where((q) => fits(q) && fresh(q)).toList();
    if (cands.isEmpty) cands = pool.where(fresh).toList();
    if (cands.isEmpty && !identical(pool, list)) cands = list.where((q) => fits(q) && fresh(q)).toList();
    if (cands.isEmpty && !identical(pool, list)) cands = list.where(fresh).toList();
    if (cands.isEmpty) {
      // Every written question here was seen: a topic with a generator makes a new one instead of repeating.
      if (share != null) return _generate(cat, difficulty, lang);
      // Otherwise bring back the ones seen longest ago first (oldest third), so a repeat is as far apart as
      // possible.
      final rest = list.where((q) => q.id != avoidId).toList();
      if (rest.isEmpty) return shuffleOptions(list[_rng.nextInt(list.length)]);
      final at = {for (var i = 0; i < order.length; i++) order[i]: i};
      rest.sort((a, b) => (at[a.id] ?? -1).compareTo(at[b.id] ?? -1));
      cands = rest.sublist(0, max(1, (rest.length / 3).ceil()));
    }
    return shuffleOptions(cands[_rng.nextInt(cands.length)]);
  }

  /// General knowledge has India-themed and world sections. Users are worldwide: on India time about 45% India
  /// questions, elsewhere about 15%. When the chosen side has nothing unseen left, nextIn uses the other side.
  static const _indiaTopics = {'India', 'Banking & economy', 'Static GK'};
  static bool get inIndia => DateTime.now().timeZoneOffset == const Duration(hours: 5, minutes: 30);
  List<Question> _gkMix(List<Question> all) {
    final india = _rng.nextDouble() < (inIndia ? 0.45 : 0.15);
    final side = all.where((q) => _indiaTopics.contains(q.topic) == india).toList();
    return side.isEmpty ? all : side;
  }

  Map<String, String>? _prompts;
  /// Same wording and same options = the same question. Puzzles (chess, paths) share a prompt, so they keep their id.
  static String _norm(Question q) => q.isInteractive
      ? q.id
      : '${q.prompt.toLowerCase().trim()}|${([...q.options.map((o) => o.toLowerCase().trim())]..sort()).join('|')}';
  String? _promptOf(String id) {
    _prompts ??= {for (final l in _data.values) for (final q in l) q.id: _norm(q)};
    return _prompts![id];
  }

  Question _generate(String cat, int difficulty, String lang) {
      return switch (cat) {
        'maths' => _gen.maths(difficulty),
        'reasoning' => _gen.reasoning(difficulty),
        'music' => _gen.music(difficulty),
        'path' => _gen.path(difficulty),
        'focus' => _gen.focus(difficulty),
        'piano' => _gen.piano(difficulty),
        'lang' => _gen.lang(difficulty, lang),
        'kids' => _gen.kids(difficulty, hindi: kidHindi),
        'science' => _gen.science(difficulty),
        'tech' => _gen.tech(difficulty),
        _ => _gen.capitals(difficulty),
      };
  }

  /// Shuffle options so answer positions can't be memorised.
  Question shuffleOptions(Question q) {
    if (q.isInteractive || q.options.length < 2) return q;
    if (q.options.any(_fixedOrder.hasMatch)) return q;
    final idx = List.generate(q.options.length, (i) => i)..shuffle(_rng);
    return Question(
      id: q.id,
      category: q.category,
      topic: q.topic,
      prompt: q.prompt,
      code: q.code,
      options: [for (final i in idx) q.options[i]],
      answer: idx.indexOf(q.answer),
      explanation: q.explanation,
      difficulty: q.difficulty,
      stroopWord: q.stroopWord,
      stroopInk: q.stroopInk,
    );
  }
}
