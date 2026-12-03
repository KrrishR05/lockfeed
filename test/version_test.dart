import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lockfeed/ui/settings_screen.dart';

void main() {
  test('the version shown in Settings matches pubspec.yaml', () {
    final line = File('pubspec.yaml').readAsLinesSync().firstWhere((l) => l.startsWith('version:'));
    expect(kAppVersion, line.split(':')[1].trim().split('+').first);
  });
}
