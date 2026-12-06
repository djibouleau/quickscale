import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:quickscale/main.dart';

/// Exercises Home's *content* state. The original widget test only ever hit the
/// empty state, so a layout bug that collapsed the whole body to zero height
/// went undetected.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pumpWithHistory(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'okok_history': jsonEncode([
        {
          'weightKg': 80.0,
          'takenAt': '2026-08-23T12:00:00.000',
          'impedanceOhm': 600.0,
        },
        {'weightKg': 80.5, 'takenAt': '2026-08-22T12:00:00.000'},
      ]),
      'okok_profile': jsonEncode(
        {'heightCm': 180.0, 'age': 40, 'sex': 'male', 'unit': 'lb'},
      ),
    });
    await tester.pumpWidget(const QuickScaleApp());
    await tester.pumpAndSettle();
  }

  testWidgets('renders hero, fat card and history', (tester) async {
    await pumpWithHistory(tester);

    expect(find.text('History'), findsOneWidget);
    expect(find.text('BMI'), findsOneWidget);
    // Hero splits value and unit into separate Texts.
    expect(find.text('176.4'), findsOneWidget);
    expect(find.text('lb'), findsWidgets);
    // 80.0kg after 80.5kg is a loss, shown as a pill.
    expect(find.textContaining('since last'), findsOneWidget);
  });

  testWidgets('body actually occupies space', (tester) async {
    await pumpWithHistory(tester);

    // Regression: wrapping bottomNavigationBar in a bare Center made it expand
    // to the full screen height, leaving the body at zero height.
    final listSize = tester.getSize(find.byType(ListView));
    expect(listSize.height, greaterThan(100),
        reason: 'Home body collapsed — bottom bar is stealing the height');
    expect(listSize.width, lessThanOrEqualTo(560),
        reason: 'content column should stay narrow on desktop');
  });

  testWidgets('content stays narrow on a wide desktop window', (tester) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await pumpWithHistory(tester);

    expect(tester.getSize(find.byType(ListView)).width, 560);
  });
}
