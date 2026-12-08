import 'package:flutter/material.dart';

ThemeData createTheme() {
  final colors = ColorScheme.fromSeed(seedColor: const Color(0xff174a40));
  return ThemeData(
    useMaterial3: true,
    colorScheme: colors,
    fontFamily: 'Vazirmatn',
    scaffoldBackgroundColor: const Color(0xfff7f8f4),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 52),
        textStyle: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 16),
      ),
    ),
  );
}
