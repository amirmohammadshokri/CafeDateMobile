import 'package:flutter/material.dart';

abstract final class CafeColors {
  static const background = Color(0xff100c15);
  static const surface = Color(0xff19121f);
  static const elevated = Color(0xff261b30);
  static const accent = Color(0xffff5879);
  static const accentSoft = Color(0xff4a1427);
  static const muted = Color(0xffb5a7b9);
  static const border = Color(0xff3d3049);
}

ThemeData createTheme() {
  final colors =
      ColorScheme.fromSeed(
        seedColor: CafeColors.accent,
        brightness: Brightness.dark,
        surface: CafeColors.surface,
      ).copyWith(
        primary: CafeColors.accent,
        onPrimary: Colors.white,
        primaryContainer: CafeColors.accentSoft,
        onPrimaryContainer: CafeColors.accent,
        secondary: CafeColors.accent,
        secondaryContainer: CafeColors.elevated,
        onSecondaryContainer: Colors.white,
        onSurface: Colors.white,
        outline: CafeColors.border,
        surfaceContainerHigh: CafeColors.elevated,
      );
  final outline = OutlineInputBorder(
    borderRadius: BorderRadius.circular(18),
    borderSide: const BorderSide(color: CafeColors.border),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: colors,
    fontFamily: 'Vazirmatn',
    textTheme: ThemeData.dark().textTheme.apply(
      fontFamily: 'Vazirmatn',
      bodyColor: Colors.white,
      displayColor: Colors.white,
    ),
    dividerTheme: const DividerThemeData(color: CafeColors.border),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: CafeColors.accent,
      linearTrackColor: CafeColors.elevated,
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: CafeColors.accent,
      selectionColor: CafeColors.accent.withValues(alpha: .3),
      selectionHandleColor: CafeColors.accent,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: CafeColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      titleTextStyle: const TextStyle(
        fontFamily: 'Vazirmatn',
        fontSize: 21,
        fontWeight: FontWeight.w800,
        color: Colors.white,
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: CafeColors.surface,
      modalBackgroundColor: CafeColors.surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: CafeColors.muted,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: CafeColors.elevated,
      selectedColor: CafeColors.accentSoft,
      checkmarkColor: CafeColors.accent,
      side: const BorderSide(color: CafeColors.border),
      labelStyle: const TextStyle(fontFamily: 'Vazirmatn', color: Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: CafeColors.surface,
      indicatorColor: CafeColors.accentSoft,
      surfaceTintColor: Colors.transparent,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: states.contains(WidgetState.selected)
              ? CafeColors.accent
              : CafeColors.muted,
        ),
      ),
    ),
    switchTheme: SwitchThemeData(
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? CafeColors.accent
            : CafeColors.border,
      ),
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? Colors.white
            : CafeColors.muted,
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: CafeColors.elevated,
      contentTextStyle: TextStyle(fontFamily: 'Vazirmatn', color: Colors.white),
    ),
    scaffoldBackgroundColor: CafeColors.background,
    appBarTheme: const AppBarTheme(
      backgroundColor: CafeColors.surface,
      foregroundColor: Colors.white,
      elevation: 0,
    ),
    cardTheme: CardThemeData(
      color: CafeColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: CafeColors.surface,
      border: outline,
      enabledBorder: outline,
      focusedBorder: outline.copyWith(
        borderSide: const BorderSide(color: CafeColors.accent),
      ),
      labelStyle: const TextStyle(color: CafeColors.muted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 52),
        backgroundColor: CafeColors.accent,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 50),
        foregroundColor: CafeColors.accent,
        side: const BorderSide(color: CafeColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
  );
}
