import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quickscale/src/theme.dart';

void main() {
  test('Both themes use the bundled Inter family', () {
    for (final b in Brightness.values) {
      final t = buildTheme(b);
      expect(t.textTheme.bodyMedium?.fontFamily, fontFamily, reason: '$b body');
      expect(t.textTheme.displayLarge?.fontFamily, fontFamily, reason: '$b hero');
    }
  });

  test('Every font asset declared in pubspec exists on disk', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final assets = RegExp(r'asset:\s*(assets/fonts/\S+\.ttf)')
        .allMatches(pubspec)
        .map((m) => m.group(1)!)
        .toList();
    expect(assets, isNotEmpty, reason: 'no Inter assets declared in pubspec');
    for (final a in assets) {
      expect(File(a).existsSync(), isTrue, reason: 'missing font asset: $a');
    }
  });

  test('Cards are flat surfaces, not shadowed', () {
    for (final b in Brightness.values) {
      expect(buildTheme(b).cardTheme.elevation, 0, reason: '$b');
    }
  });
}
