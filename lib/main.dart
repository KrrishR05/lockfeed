import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app/scope.dart';
import 'app/theme.dart';
import 'data/bank.dart';
import 'data/store.dart';
import 'gate/gate_app.dart';
import 'pro/billing.dart';
import 'ui/home.dart';
import 'ui/onboarding.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  final results = await Future.wait([Store.load(), QuestionBank.load()]);
  final store = results[0] as Store;
  runApp(LockFeedApp(store: store, bank: results[1] as QuestionBank));
  // Sync Pro with Google Play in the background.
  Billing.instance.init(store);
}

/// Entry point for the pre-warmed engine that renders the unlock gate.
@pragma('vm:entry-point')
void lockMain() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const GateApp());
}

class LockFeedApp extends StatelessWidget {
  const LockFeedApp({super.key, required this.store, required this.bank});
  final Store store;
  final QuestionBank bank;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      store: store,
      bank: bank,
      child: ListenableBuilder(
        listenable: store,
        builder: (context, _) => MaterialApp(
          title: 'LockFeed',
          debugShowCheckedModeBanner: false,
          theme: kLightTheme,
          darkTheme: kDarkTheme,
          themeMode: store.themeMode,
          // Very large system fonts would break the fixed-ratio grids; 1.2x is still easy to read.
          builder: (c, child) => MediaQuery(
            data: MediaQuery.of(c).copyWith(textScaler: MediaQuery.of(c).textScaler.clamp(maxScaleFactor: 1.2)),
            child: child!,
          ),
          home: store.onboarded ? const HomeShell() : const Onboarding(),
        ),
      ),
    );
  }
}
