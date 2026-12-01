import 'dart:math';

/// Piano keyboard tasks. The keyboard spans C4 (MIDI 60) to B5 (MIDI 83).
enum PianoMode { note, chord, ear, melody }

const kPianoLow = 60;
const kPianoHigh = 83;
const kNoteNames = ['C', 'C♯', 'D', 'D♯', 'E', 'F', 'F♯', 'G', 'G♯', 'A', 'A♯', 'B'];

String noteName(int midi) => kNoteNames[midi % 12];
bool isBlackKey(int midi) => const {1, 3, 6, 8, 10}.contains(midi % 12);

class PianoTask {
  const PianoTask({required this.mode, required this.notes, required this.label});

  final PianoMode mode;

  /// note/ear: the target note (any octave counts). chord: the chord's notes (pitch classes
  /// must match, any inversion/octave). melody: exact keys in order.
  final List<int> notes;

  /// Human text for the target, e.g. "E", "C major", "C D E G".
  final String label;

  Set<int> get pitchClasses => notes.map((n) => n % 12).toSet();

  String get answerText => switch (mode) {
        PianoMode.note || PianoMode.ear => 'The note was ${noteName(notes.first)}.',
        PianoMode.chord => '$label = ${notes.map(noteName).join(' – ')}',
        PianoMode.melody => 'The melody was ${notes.map(noteName).join(' ')}.',
      };

  static PianoTask generate(int level, Random r) {
    final l = level == 0 ? 1 + r.nextInt(3) : level;
    final modes = switch (l) {
      1 => [PianoMode.note, PianoMode.note, PianoMode.melody, PianoMode.chord],
      2 => [PianoMode.note, PianoMode.chord, PianoMode.melody, PianoMode.ear],
      _ => [PianoMode.chord, PianoMode.melody, PianoMode.ear, PianoMode.ear],
    };
    final mode = modes[r.nextInt(modes.length)];
    switch (mode) {
      case PianoMode.note:
        final pool = l == 1 ? [60, 62, 64, 65, 67, 69, 71] : List.generate(12, (i) => 60 + i);
        final n = pool[r.nextInt(pool.length)];
        return PianoTask(mode: mode, notes: [n], label: noteName(n));
      case PianoMode.ear:
        final pool = l < 3 ? [60, 62, 64, 65, 67, 69, 71, 72] : List.generate(24, (i) => 60 + i);
        final n = pool[r.nextInt(pool.length)];
        return PianoTask(mode: mode, notes: [n], label: noteName(n));
      case PianoMode.chord:
        final roots = l == 1 ? [60, 65, 67] : [60, 62, 64, 65, 67, 69, 71];
        final root = roots[r.nextInt(roots.length)];
        final minor = l > 1 && r.nextBool();
        final notes = [root, root + (minor ? 3 : 4), root + 7];
        return PianoTask(mode: mode, notes: notes, label: '${noteName(root)} ${minor ? 'minor' : 'major'}');
      case PianoMode.melody:
        // Stepwise-ish melodies in C major so they sound musical.
        const scale = [60, 62, 64, 65, 67, 69, 71, 72];
        final len = l + 3;
        var i = r.nextInt(5);
        final notes = <int>[scale[i]];
        while (notes.length < len) {
          i = (i + (r.nextInt(5) - 2)).clamp(0, scale.length - 1);
          if (scale[i] != notes.last || r.nextInt(4) == 0) notes.add(scale[i]);
        }
        return PianoTask(mode: mode, notes: notes, label: notes.map(noteName).join(' '));
    }
  }
}
