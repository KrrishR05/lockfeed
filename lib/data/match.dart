/// Match-the-pairs: tap a word on the left, then its meaning on the right.
class MatchTask {
  const MatchTask({required this.pairs, required this.leftOrder, required this.rightOrder});

  /// (left word, right meaning) — the correct pairs.
  final List<(String, String)> pairs;

  /// Display orders (indexes into [pairs]) so the columns are shuffled independently.
  final List<int> leftOrder;
  final List<int> rightOrder;

  String get answerText => pairs.map((p) => '${p.$1} = ${p.$2}').join(' · ');
}
