import 'package:flutter/material.dart';

class QuizCategory {
  const QuizCategory({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.icon,
    required this.color,
    this.blurb = '',
    this.listed = true,
  });

  final String id;
  final String name;
  final String subtitle;
  final IconData icon;
  final Color color;
  final String blurb;

  /// false = not offered in topic pickers (e.g. Kids Maths, used only for kids' apps).
  final bool listed;
}

const kCategories = <QuizCategory>[
  QuizCategory(
    id: 'chess',
    name: 'Chess Puzzles',
    subtitle: 'Strategy • Tactics',
    icon: Icons.extension_rounded,
    color: Color(0xFF334155),
    blurb: 'Find the checkmate on a real board.',
  ),
  QuizCategory(
    id: 'path',
    name: 'Path Puzzle',
    subtitle: 'Connect • Logic',
    icon: Icons.route_rounded,
    color: Color(0xFF0EA5A4),
    blurb: 'Draw one line through every square, in order.',
  ),
  QuizCategory(
    id: 'lang',
    name: 'Learn a Language',
    subtitle: 'Words • Phrases • Match pairs',
    icon: Icons.translate_rounded,
    color: Color(0xFF0E9F6E),
    blurb: 'Spanish, French, German, Hindi, Marathi, Japanese or English.',
  ),
  QuizCategory(
    id: 'kids',
    name: 'Kids',
    subtitle: 'Animals • India • Space • Maths',
    icon: Icons.child_care_rounded,
    color: Color(0xFFE5469A),
    blurb: 'Friendly maths before a game opens.',
    listed: false,
  ),
  QuizCategory(
    id: 'piano',
    name: 'Piano & Ear',
    subtitle: 'Keys • Chords • Melodies',
    icon: Icons.piano_rounded,
    color: Color(0xFFD9822B),
    blurb: 'Play real notes, chords and melodies.',
  ),
  QuizCategory(
    id: 'focus',
    name: 'Focus Test',
    subtitle: 'Stroop • Attention',
    icon: Icons.center_focus_strong_rounded,
    color: Color(0xFFE5484D),
    blurb: 'Name the ink, not the word. Train attention.',
  ),
  QuizCategory(
    id: 'gk',
    name: 'General Knowledge',
    subtitle: 'World • India • Trivia',
    icon: Icons.lightbulb_rounded,
    color: Color(0xFFF59E0B),
    blurb: 'Facts from history, culture, sport and more.',
  ),
  QuizCategory(
    id: 'upsc',
    name: 'Civil Services Practice',
    subtitle: 'UPSC/PSC style • Polity • History',
    icon: Icons.account_balance_rounded,
    color: Color(0xFF7C3AED),
    blurb: 'Prelims-style practice. Unofficial; see Sources.',
  ),
  QuizCategory(
    id: 'state',
    name: 'State PSC',
    subtitle: 'Your state • History • Places',
    icon: Icons.map_rounded,
    color: Color(0xFF2563EB),
    blurb: 'Your own state for KPSC, TNPSC, MPSC, BPSC and other state exams.',
  ),
  QuizCategory(
    id: 'jee',
    name: 'JEE',
    subtitle: 'Physics • Chemistry • Maths',
    icon: Icons.science_rounded,
    color: Color(0xFF0EA5E9),
    blurb: 'Concept checks from the JEE Main syllabus.',
  ),
  QuizCategory(
    id: 'neet',
    name: 'NEET Biology',
    subtitle: 'Botany • Zoology • Human body',
    icon: Icons.biotech_rounded,
    color: Color(0xFF10B981),
    blurb: 'NCERT-based biology for NEET aspirants.',
  ),
  QuizCategory(
    id: 'maths',
    name: 'Mental Maths',
    subtitle: 'Speed • Arithmetic • Algebra',
    icon: Icons.calculate_rounded,
    color: Color(0xFFEF4444),
    blurb: 'Endless freshly generated sums and puzzles.',
  ),
  QuizCategory(
    id: 'reasoning',
    name: 'Reasoning & Aptitude',
    subtitle: 'SSC • Banking • CAT',
    icon: Icons.psychology_rounded,
    color: Color(0xFFEC4899),
    blurb: 'Series, puzzles and logic for competitive exams.',
  ),
  QuizCategory(
    id: 'english',
    name: 'English & Vocabulary',
    subtitle: 'Words • Idioms • Grammar',
    icon: Icons.menu_book_rounded,
    color: Color(0xFF14B8A6),
    blurb: 'Synonyms, idioms and grammar used in exams.',
  ),
  QuizCategory(
    id: 'tech',
    name: 'Coding & Tech',
    subtitle: 'Python • JS • DSA • CS',
    icon: Icons.code_rounded,
    color: Color(0xFF6366F1),
    blurb: 'Predict the output and sharpen CS fundamentals.',
  ),
  QuizCategory(
    id: 'science',
    name: 'Everyday Science',
    subtitle: 'Physics • Chemistry • Space',
    icon: Icons.rocket_launch_rounded,
    color: Color(0xFF3B82F6),
    blurb: 'How the world around you works.',
  ),
  QuizCategory(
    id: 'geo',
    name: 'Geography & Capitals',
    subtitle: 'Countries • States • Maps',
    icon: Icons.public_rounded,
    color: Color(0xFF22C55E),
    blurb: 'Capitals, rivers, mountains and more.',
  ),
  QuizCategory(
    id: 'music',
    name: 'Guitar & Music',
    subtitle: 'Fretboard • Chords • Theory',
    icon: Icons.music_note_rounded,
    color: Color(0xFFF97316),
    blurb: 'Learn the fretboard and music theory.',
  ),
  QuizCategory(
    id: 'custom',
    name: 'My Questions',
    subtitle: 'Your own flashcards',
    icon: Icons.edit_note_rounded,
    color: Color(0xFF64748B),
    blurb: 'Questions you wrote yourself.',
  ),
];

QuizCategory categoryById(String id) => kCategories.firstWhere((c) => c.id == id, orElse: () => kCategories.firstWhere((c) => c.id == 'gk'));

const kDefaultInterests = ['gk', 'maths', 'chess', 'path'];
