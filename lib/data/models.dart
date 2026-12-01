import 'chess.dart';
import 'match.dart';
import 'path_puzzle.dart';
import 'piano.dart';

class Question {
  const Question({
    required this.id,
    required this.category,
    required this.prompt,
    required this.options,
    required this.answer,
    this.topic,
    this.code,
    this.explanation,
    this.difficulty = 2,
    this.chess,
    this.path,
    this.piano,
    this.stroopWord,
    this.match,
    this.stroopInk,
  });

  final String id;
  final String category;
  final String? topic;
  final String prompt;
  final String? code;
  final List<String> options;
  final int answer;
  final String? explanation;
  final int difficulty;
  final ChessPuzzle? chess;
  final PathPuzzle? path;
  final PianoTask? piano;
  final MatchTask? match;

  /// Focus test: a colour word drawn in a (usually different) ink colour.
  final String? stroopWord;
  final int? stroopInk;

  bool get isChess => chess != null;
  bool get isPath => path != null;
  bool get isPiano => piano != null;
  bool get isStroop => stroopWord != null;
  bool get isMatch => match != null;

  /// Board-style puzzles answered by interacting rather than picking an option.
  bool get isInteractive => isChess || isPath || isPiano || isMatch;

  String get correctText => isChess
      ? chess!.solutionText
      : isPath
          ? 'The solution is drawn on the grid.'
          : isPiano
              ? piano!.answerText
              : isMatch
                  ? match!.answerText
                  : options[answer];

  Map<String, dynamic> toJson() => {
        'id': id,
        'c': category,
        if (topic != null) 't': topic,
        'q': prompt,
        if (code != null) 'k': code,
        'o': options,
        'a': answer,
        if (explanation != null) 'e': explanation,
        'd': difficulty,
      };

  factory Question.fromJson(Map<String, dynamic> j) => Question(
        id: j['id'] as String,
        category: j['c'] as String,
        topic: j['t'] as String?,
        prompt: j['q'] as String,
        code: j['k'] as String?,
        options: (j['o'] as List).cast<String>(),
        answer: j['a'] as int,
        explanation: j['e'] as String?,
        difficulty: j['d'] as int? ?? 2,
      );
}
