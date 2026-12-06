import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:quickscale/main.dart';
import 'package:quickscale/src/theme.dart';

void main() {
  testWidgets('App boots to the home screen', (tester) async {
    await tester.pumpWidget(const QuickScaleApp());
    expect(find.text('OKOK Scale'), findsOneWidget);
    expect(find.text('Measure'), findsOneWidget);
  });

  testWidgets('Top bar uses the brand green', (tester) async {
    await tester.pumpWidget(const QuickScaleApp());
    final appBar = tester.widget<AppBar>(find.byType(AppBar));
    final context = tester.element(find.byType(AppBar));
    final effective =
        appBar.backgroundColor ?? Theme.of(context).appBarTheme.backgroundColor;
    expect(effective, brandGreen);
  });

  // home_screen reads this with a null-assert, so a theme missing it crashes
  // the whole screen rather than degrading.
  test('Both themes provide the TrendColors extension', () {
    for (final b in Brightness.values) {
      expect(buildTheme(b).extension<TrendColors>(), isNotNull,
          reason: 'TrendColors missing for $b');
    }
  });
}
