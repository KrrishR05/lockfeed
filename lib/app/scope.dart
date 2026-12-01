import 'package:flutter/widgets.dart';

import '../data/bank.dart';
import '../data/store.dart';

class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.store, required this.bank, required super.child});

  final Store store;
  final QuestionBank bank;

  static AppScope of(BuildContext context) => context.getInheritedWidgetOfExactType<AppScope>()!;

  @override
  bool updateShouldNotify(AppScope old) => old.store != store || old.bank != bank;
}

extension ScopeX on BuildContext {
  Store get store => AppScope.of(this).store;
  QuestionBank get bank => AppScope.of(this).bank;
}
