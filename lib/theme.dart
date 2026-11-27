import 'package:flutter/material.dart';

const Color kBrandColor = Color(0xFFC55104);

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: kBrandColor);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
    ),
  );
}
