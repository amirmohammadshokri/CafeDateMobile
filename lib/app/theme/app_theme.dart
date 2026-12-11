import 'package:flutter/material.dart';

abstract final class CafeColors {
  static const background = Color(0xff100c15);
  static const surface = Color(0xff19121f);
  static const elevated = Color(0xff261b30);
  static const accent = Color(0xffff5879);
  static const muted = Color(0xffb5a7b9);
  static const border = Color(0xff3d3049);
}

ThemeData createTheme() {
  final colors = ColorScheme.fromSeed(
    seedColor: CafeColors.accent,
    brightness: Brightness.dark,
    surface: CafeColors.surface,
  ).copyWith(primary: CafeColors.accent, onPrimary: Colors.white);
  final outline = OutlineInputBorder(
    borderRadius: BorderRadius.circular(18),
    borderSide: const BorderSide(color: CafeColors.border),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: colors,
    fontFamily: 'Vazirmatn',
    scaffoldBackgroundColor: CafeColors.background,
    appBarTheme: const AppBarTheme(backgroundColor: CafeColors.surface, foregroundColor: Colors.white, elevation: 0),
    cardTheme: CardThemeData(color: CafeColors.surface, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
    inputDecorationTheme: InputDecorationTheme(
      filled: true, fillColor: CafeColors.surface, border: outline, enabledBorder: outline,
      focusedBorder: outline.copyWith(borderSide: const BorderSide(color: CafeColors.accent)),
      labelStyle: const TextStyle(color: CafeColors.muted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
    ),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(
      minimumSize: const Size(0, 52), backgroundColor: CafeColors.accent, foregroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 15, fontWeight: FontWeight.w700),
    )),
    outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(
      minimumSize: const Size(0, 50), foregroundColor: CafeColors.accent,
      side: const BorderSide(color: CafeColors.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    )),
  );
}
