// Renders individual screens with sample data for Play Store screenshots.
// Not part of the Android app: build with
//   flutter build web -t lib/screenshot_main.dart
// and open index.html?s=<screen> (gate, quiz, chess, home, stats, topics).
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/native.dart';
import 'app/scope.dart';
import 'app/theme.dart';
import 'data/bank.dart';
import 'data/generators.dart';
import 'data/models.dart';
import 'data/store.dart';
import 'gate/gate_flow.dart';
import 'pro/paywall.dart';
import 'quiz/quiz_view.dart';
import 'quiz/session.dart';
import 'ui/daily.dart';
import 'ui/exam.dart';
import 'ui/home.dart';
import 'ui/interests_screen.dart';
import 'ui/onboarding.dart';
import 'ui/reel_test.dart';
import 'ui/settings_screen.dart';
import 'ui/share_card.dart';
import 'ui/stats_screen.dart';
import 'ui/widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final screen = Uri.base.queryParameters['s'] ?? 'home';
  await _seed();
  Native.demoApps = const [
    AppInfo('com.instagram.android', 'Instagram'),
    AppInfo('com.google.android.youtube', 'YouTube'),
    AppInfo('com.twitter.android', 'X'),
    AppInfo('com.snapchat.android', 'Snapchat'),
    AppInfo('com.reddit.frontpage', 'Reddit'),
  ];
  Native.demoLocked = Native.demoApps!.map((a) => a.package).toSet();
  final now = DateTime.now();
  Native.demoUsage = {
    for (var i = 29; i >= 0; i--)
      dayKey(now.subtract(Duration(days: i))): {
        'com.instagram.android': [(40 - i ~/ 2 + (i % 4) * 6) * 60000, 9 + i % 5],
        'com.google.android.youtube': [(25 + (i % 3) * 8) * 60000, 4 + i % 3],
        'com.twitter.android': [(8 + i % 5) * 60000, 3],
      },
  };
  Native.demoHours = {
    'reels': {
      for (var i = 13; i >= 0; i--)
        dayKey(now.subtract(Duration(days: i))): [
          for (var h = 0; h < 24; h++) h == 23 ? 14 : (h == 0 ? 11 : (h >= 12 && h <= 22 ? 2 : (h == 1 ? 3 : 0))),
        ],
    },
    'usage': {for (var i = 13; i >= 0; i--) dayKey(now.subtract(Duration(days: i))): List.filled(24, 2)},
  };
  Native.demoReels = {
    for (var i = 29; i >= 0; i--)
      dayKey(now.subtract(Duration(days: i))): {
        'com.instagram.android': 20 + (i * 7) % 35,
        'com.google.android.youtube': 10 + (i * 5) % 20,
      },
  };
  if (screen == 'detox') {
    Native.demoConfig = LockConfig(detoxUntil: now.add(const Duration(hours: 1, minutes: 24)).millisecondsSinceEpoch);
  }
  final store = await Store.load();
  final bank = await QuestionBank.load();
  runApp(AppScope(
    store: store,
    bank: bank,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: Uri.base.queryParameters['t'] == 'dark' ? kDarkTheme : kLightTheme,
      home: _Screen(screen: screen, store: store, bank: bank),
    ),
  ));
}

Future<void> _seed() async {
  final now = DateTime.now();
  final days = <String, List<int>>{};
  const answered = [6, 9, 4, 11, 8, 12, 7];
  const correct = [5, 7, 3, 9, 7, 10, 6];
  for (var i = 0; i < 7; i++) {
    days[dayKey(now.subtract(Duration(days: 6 - i)))] = [answered[i], correct[i], correct[i], 2];
  }
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({
    'onboarded': true,
    'name': 'Nihal',
    if (Uri.base.queryParameters['trial'] != null) ...{
      'pro': true,
      'pro_via': 'trial',
      'pro_since': now.subtract(Duration(days: int.parse(Uri.base.queryParameters['trial']!) - 1)).millisecondsSinceEpoch,
      'pro_questions': 214,
      'pro_detox_min': 270,
    },
    if (Uri.base.queryParameters['ended'] != null) ...{
      'pro_ever': true,
      'pro_questions': 214,
      'pro_detox_min': 270,
      'paused_apps': ['com.reddit.frontpage', 'com.snapchat.android', 'com.twitter.android'],
    },
    'interests': ['chess', 'gk', 'upsc', 'tech', 'maths', 'jee'],
    'difficulty': 0,
    'timer': true,
    'answered': 214,
    'correct': 171,
    'earned': 128,
    'free_passes': 9,
    'exits': 41,
    'streak': 12,
    'best_streak': 19,
    'last_active': dayKey(now),
    'days': jsonEncode(days),
    'cat_stats': jsonEncode({
      'chess': [48, 37],
      'gk': [52, 45],
      'upsc': [41, 30],
      'tech': [33, 29],
      'maths': [27, 22],
      'jee': [13, 8],
    }),
    'brain10': 1124,
    'brain_hist': jsonEncode({
      for (var i = 13; i >= 1; i--) dayKey(now.subtract(Duration(days: i))): 1000 + (13 - i) * 9 + (i % 3) * 6,
      dayKey(now): 1124,
    }),
    if (Uri.base.queryParameters['pro'] == '1') 'pro': true,
    'exam_id': 'jee_main',
    'exam_date': dayKey(now.add(const Duration(days: 84))),
    if (Uri.base.queryParameters['s'] != 'daily')
      'daily': jsonEncode({for (var i = 0; i < 4; i++) dayKey(now.subtract(Duration(days: i))): [83 + i * 20, i % 2, 1]}),
    'app_stats': jsonEncode({
      'com.instagram.android': {'l': 'Instagram', 'u': 58, 'x': 19},
      'com.google.android.youtube': {'l': 'YouTube', 'u': 41, 'x': 12},
      'com.twitter.android': {'l': 'X', 'u': 23, 'x': 7},
    }),
  });
}

class _Screen extends StatefulWidget {
  const _Screen({required this.screen, required this.store, required this.bank});
  final String screen;
  final Store store;
  final QuestionBank bank;

  @override
  State<_Screen> createState() => _ScreenState();
}

class _ScreenState extends State<_Screen> {
  QuizSession? _session;

  static const _mcq = Question(
    id: 'demo:rivers',
    category: 'upsc',
    topic: 'Polity',
    prompt: 'Consider the statements:\n1. The Right to Education is a Fundamental Right under Article 21A.\n'
        '2. The Right to Property is a Fundamental Right.\nWhich is/are correct?',
    options: ['1 only', '2 only', 'Both 1 and 2', 'Neither 1 nor 2'],
    answer: 0,
    explanation: 'Right to Property became a legal right (Art. 300A) after the 44th Amendment, 1978.',
    difficulty: 2,
  );

  @override
  void initState() {
    super.initState();
    final s = widget.screen;
    if (s == 'quiz' || s == 'code' || s == 'chess' || s == 'path' || s == 'piano' || s == 'focus' || s == 'lang' || s == 'kids') {
      Question q = _mcq;
      if (s == 'code') {
        q = const Question(
          id: 'demo:code',
          category: 'tech',
          topic: 'Python output',
          prompt: 'What will be the output?',
          code: 'x = [1, 2, 3]\nprint(x[-1])',
          options: ['1', 'Error', '3', '[3]'],
          answer: 2,
          difficulty: 1,
        );
      }
      if (s == 'chess') {
        // A clean, readable mate in 1.
        final puzzles = <Question>[];
        for (var i = 0; i < 300; i++) {
          final c = widget.bank.nextIn('chess', difficulty: 1, seen: const {});
          if (c.chess != null && c.chess!.mateIn == 1) puzzles.add(c);
        }
        puzzles.sort((a, b) => a.chess!.fen.length.compareTo(b.chess!.fen.length));
        q = puzzles.first;
      }
      if (s == 'path') q = Generators(Random(11)).path(2);
      if (s == 'piano') q = Generators(Random(4)).piano(3);
      if (s == 'focus') q = Generators(Random(2)).focus(2);
      if (s == 'lang') {
        final g = Generators(Random(3));
        do {
          q = g.lang(2, 'es');
        } while (!q.isMatch);
      }
      if (s == 'kids') q = Generators(Random(8)).kids(1);
      _session = QuizSession(
        bank: widget.bank,
        store: widget.store,
        categories: const ['gk'],
        pool: [q],
        freePassAfter: 3,
      );
      if (s == 'quiz') {
        WidgetsBinding.instance.addPostFrameCallback((_) => _session!.answer(0));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    switch (widget.screen) {
      case 'pro':
        return const ProScreen();
      case 'gate':
      case 'detox':
        return GateFlow(
          app: const AppInfo('com.instagram.android', 'Instagram'),
          store: store,
          bank: widget.bank,
          onClose: (_) {},
        );
      case 'quiz':
      case 'code':
      case 'chess':
      case 'path':
      case 'piano':
      case 'focus':
      case 'lang':
      case 'kids':
        final s = _session!;
        return Scaffold(
          body: SafeArea(
            child: QuizView(
              session: s,
              title: widget.screen == 'path' ? 'Path Puzzle' : widget.screen == 'chess' ? 'Chess Puzzles' : (widget.screen == 'code' ? 'Coding & Tech' : 'UPSC & State PSC'),
              onBack: () {},
              progress: 0,
              progressLabel: '0/3 missed',
              footer: (context) => widget.screen == 'quiz'
                  ? FilledButton(onPressed: () {}, child: const Text('Unlock Instagram'))
                  : Text(
                      widget.screen == 'chess'
                          ? 'Tap a piece, then a square.'
                          : widget.screen == 'path'
                              ? 'Drag from 1 through every square.'
                              : 'Pick one answer.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: context.lf.muted, fontSize: 13),
                    ),
            ),
          ),
        );
      case 'success':
        return Scaffold(
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  const Spacer(flex: 2),
                  SuccessBurst(color: context.lf.success, size: 104),
                  const SizedBox(height: 8),
                  Text('Correct!', style: context.tt.headlineLarge),
                  const SizedBox(height: 8),
                  Text('Instagram is open until you leave it.', style: TextStyle(color: context.lf.muted, fontSize: 15)),
                  const SizedBox(height: 24),
                  Panel(
                    child: Row(
                      children: [
                        Icon(Icons.local_fire_department_rounded, color: context.lf.warm),
                        const SizedBox(width: 10),
                        const Expanded(child: Text('12-day learning streak', style: TextStyle(fontWeight: FontWeight.w600))),
                        Text('6 today', style: TextStyle(color: context.lf.muted)),
                      ],
                    ),
                  ),
                  const Spacer(flex: 3),
                  FilledButton(onPressed: () {}, child: const Text('Open Instagram')),
                  TextButton(onPressed: () {}, child: Text('Back to home', style: TextStyle(color: context.lf.muted))),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        );
      case 'stats':
        return const Scaffold(body: StatsScreen());
      case 'daily':
        return const DailyScreen();
      case 'exam':
        return const ExamSetupScreen();
      case 'week':
        return const WeekShareScreen();
      case 'settings':
        return Scaffold(body: SettingsScreen(status: ProtectionStatus()..refresh()));
      case 'reeltest':
        return const ReelTestScreen();
      case 'onb':
        return const Onboarding();
      case 'topics':
        return const InterestsScreen();
      default:
        return const HomeShell();
    }
  }
}
