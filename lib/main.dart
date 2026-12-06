import 'package:flutter/material.dart';

import 'src/screens/home_screen.dart';
import 'src/theme.dart';

void main() {
  runApp(const QuickScaleApp());
}

class QuickScaleApp extends StatelessWidget {
  const QuickScaleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'OKOK Scale',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      home: const HomeScreen(),
    );
  }
}
