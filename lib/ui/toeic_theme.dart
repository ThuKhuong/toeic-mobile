import 'package:flutter/material.dart';

// Shared with the admin workspace: neutral surfaces and a restrained teal accent.
abstract final class ToeicColors {
  static const ink = Color(0xFF242A30);
  static const muted = Color(0xFF67717C);
  static const teal = Color(0xFF26776B);
  static const mint = Color(0xFFEDF4F1);
  static const background = Color(0xFFF7F8FA);
  static const line = Color(0xFFE5E8ED);
  static const coral = Color(0xFF996B32);
  static const peach = Color(0xFFFAF4E9);
  static const blue = Color(0xFF446B8B);
  static const ice = Color(0xFFEEF3F8);
  static const error = Color(0xFFB84444);
}

ThemeData toeicTheme() {
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(8));
  final scheme = ColorScheme.fromSeed(seedColor: ToeicColors.teal).copyWith(
    primary: ToeicColors.teal,
    onPrimary: Colors.white,
    secondary: ToeicColors.ink,
    surface: Colors.white,
    surfaceTint: Colors.transparent,
    onSurface: ToeicColors.ink,
    onSurfaceVariant: ToeicColors.muted,
    outline: const Color(0xFFDCE1E6),
    outlineVariant: ToeicColors.line,
    error: ToeicColors.error,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: ToeicColors.background,
    fontFamily: 'Roboto',
    splashFactory: InkRipple.splashFactory,
    textTheme: const TextTheme(
      headlineLarge: TextStyle(
        fontSize: 30,
        height: 1.3,
        fontWeight: FontWeight.w600,
        letterSpacing: -.7,
        color: ToeicColors.ink,
      ),
      headlineMedium: TextStyle(
        fontSize: 25,
        height: 1.35,
        fontWeight: FontWeight.w600,
        letterSpacing: -.5,
        color: ToeicColors.ink,
      ),
      titleLarge: TextStyle(
        fontSize: 20,
        height: 1.4,
        fontWeight: FontWeight.w600,
        letterSpacing: -.3,
        color: ToeicColors.ink,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        height: 1.45,
        fontWeight: FontWeight.w600,
        color: ToeicColors.ink,
      ),
      titleSmall: TextStyle(
        fontSize: 14,
        height: 1.45,
        fontWeight: FontWeight.w600,
        color: ToeicColors.ink,
      ),
      bodyLarge: TextStyle(fontSize: 16, height: 1.65, color: ToeicColors.ink),
      bodyMedium: TextStyle(fontSize: 14, height: 1.6, color: ToeicColors.ink),
      bodySmall: TextStyle(fontSize: 12, height: 1.5, color: ToeicColors.muted),
      labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: ToeicColors.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      toolbarHeight: 64,
      shape: Border(bottom: BorderSide(color: ToeicColors.line)),
      titleTextStyle: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w600,
        color: ToeicColors.ink,
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      clipBehavior: Clip.antiAlias,
      shape: shape.copyWith(side: const BorderSide(color: ToeicColors.line)),
    ),
    dividerTheme: const DividerThemeData(
      color: ToeicColors.line,
      thickness: 1,
      space: 1,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      labelStyle: const TextStyle(fontSize: 14, color: ToeicColors.muted),
      hintStyle: const TextStyle(fontSize: 14, color: Color(0xFF86909A)),
      prefixIconColor: ToeicColors.muted,
      suffixIconColor: ToeicColors.muted,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: const BorderSide(color: ToeicColors.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: const BorderSide(color: Color(0xFFDCE1E6)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: const BorderSide(color: ToeicColors.teal, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: const BorderSide(color: ToeicColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: const BorderSide(color: ToeicColors.error, width: 1.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: shape,
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        elevation: 0,
        backgroundColor: ToeicColors.teal,
        foregroundColor: Colors.white,
        shadowColor: Colors.transparent,
        minimumSize: const Size(0, 48),
        shape: shape,
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 46),
        foregroundColor: ToeicColors.ink,
        side: const BorderSide(color: Color(0xFFDCE1E6)),
        shape: shape,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(44, 44),
        shape: shape,
        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: ToeicColors.muted,
        minimumSize: const Size(44, 44),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      indicatorColor: ToeicColors.mint,
      height: 72,
      indicatorShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 11,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w600
              : FontWeight.w400,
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      labelStyle: const TextStyle(fontSize: 12, color: ToeicColors.ink),
      secondaryLabelStyle: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: ToeicColors.teal,
      ),
      checkmarkColor: ToeicColors.teal,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 4,
      shape: shape,
      titleTextStyle: const TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.w600,
        color: ToeicColors.ink,
      ),
      contentTextStyle: const TextStyle(
        fontSize: 14,
        height: 1.7,
        color: ToeicColors.muted,
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: ToeicColors.line,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
      ),
    ),
    listTileTheme: const ListTileThemeData(
      iconColor: ToeicColors.muted,
      contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      titleTextStyle: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: ToeicColors.ink,
      ),
      subtitleTextStyle: TextStyle(
        fontSize: 12,
        height: 1.7,
        color: ToeicColors.muted,
      ),
    ),
    tabBarTheme: const TabBarThemeData(
      labelColor: ToeicColors.teal,
      unselectedLabelColor: ToeicColors.muted,
      labelStyle: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      indicatorSize: TabBarIndicatorSize.label,
      dividerColor: ToeicColors.line,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: ToeicColors.ink,
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      shape: shape,
      contentTextStyle: const TextStyle(
        fontSize: 13,
        height: 1.6,
        color: Colors.white,
      ),
    ),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: ToeicColors.teal,
      selectionColor: Color(0xFFDCECE5),
      selectionHandleColor: ToeicColors.teal,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: ToeicColors.teal,
      linearTrackColor: ToeicColors.line,
    ),
  );
}
