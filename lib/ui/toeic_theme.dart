import 'package:flutter/material.dart';

abstract final class ToeicColors {
  static const ink = Color(0xFF132C3F);
  static const muted = Color(0xFF6B7C89);
  static const teal = Color(0xFF087F78);
  static const mint = Color(0xFFE5F4EE);
  static const background = Color(0xFFF5F7F8);
  static const line = Color(0xFFE4EAEF);
  static const coral = Color(0xFFCB673C);
  static const peach = Color(0xFFFFEFE5);
  static const blue = Color(0xFF3465A4);
  static const ice = Color(0xFFEAF0FB);
  static const error = Color(0xFFB44242);
}

ThemeData toeicTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: ToeicColors.teal).copyWith(
    primary: ToeicColors.teal,
    secondary: ToeicColors.ink,
    surface: Colors.white,
    onSurface: ToeicColors.ink,
    error: ToeicColors.error,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: ToeicColors.background,
    fontFamily: 'Roboto',
    textTheme: const TextTheme(
      headlineLarge: TextStyle(
        fontSize: 28,
        height: 1.2,
        fontWeight: FontWeight.w700,
        letterSpacing: 0,
        color: ToeicColors.ink,
      ),
      headlineMedium: TextStyle(
        fontSize: 23,
        height: 1.25,
        fontWeight: FontWeight.w700,
        letterSpacing: 0,
        color: ToeicColors.ink,
      ),
      titleLarge: TextStyle(
        fontSize: 21,
        height: 1.3,
        fontWeight: FontWeight.w700,
        color: ToeicColors.ink,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        height: 1.4,
        fontWeight: FontWeight.w700,
        color: ToeicColors.ink,
      ),
      bodyLarge: TextStyle(fontSize: 16, height: 1.55, color: ToeicColors.ink),
      bodyMedium: TextStyle(fontSize: 14, height: 1.5, color: ToeicColors.ink),
      bodySmall: TextStyle(
        fontSize: 12,
        height: 1.45,
        color: ToeicColors.muted,
      ),
      labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: ToeicColors.background,
      foregroundColor: ToeicColors.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.w700,
        color: ToeicColors.ink,
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: ToeicColors.line),
      ),
    ),
    dividerTheme: const DividerThemeData(color: ToeicColors.line, thickness: 1),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: ToeicColors.background,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: ToeicColors.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: ToeicColors.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: ToeicColors.teal, width: 1.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        elevation: 0,
        backgroundColor: ToeicColors.teal,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 48),
        foregroundColor: ToeicColors.ink,
        side: const BorderSide(color: ToeicColors.line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      elevation: 0,
      indicatorColor: ToeicColors.mint,
      height: 74,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 11,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
          color: states.contains(WidgetState.selected)
              ? ToeicColors.teal
              : ToeicColors.muted,
        ),
      ),
    ),
    chipTheme: ChipThemeData(
      side: const BorderSide(color: ToeicColors.line),
      backgroundColor: Colors.white,
      selectedColor: ToeicColors.mint,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: ToeicColors.teal,
      linearTrackColor: ToeicColors.line,
    ),
  );
}
