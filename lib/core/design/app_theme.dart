import 'package:flutter/material.dart';

import 'colors.dart';
import 'typography.dart';

ThemeData buildLullabayTheme({required bool dark}) {
  final palette = dark ? LullabayPalette.dark : LullabayPalette.light;
  final brightness = dark ? Brightness.dark : Brightness.light;
  final scheme = ColorScheme.fromSeed(
    seedColor: palette.primary,
    brightness: brightness,
    primary: palette.primary,
    onPrimary: dark ? const Color(0xFF172324) : palette.cream,
    secondary: palette.leaf,
    surface: palette.cream,
    onSurface: palette.text,
    error: dark ? const Color(0xFFFFB4AB) : const Color(0xFFB3261E),
    onError: dark ? const Color(0xFF690005) : Colors.white,
  ).copyWith(outline: palette.border);

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    fontFamily: LullabayTypography.fontFamily,
    colorScheme: scheme,
    scaffoldBackgroundColor: palette.sand,
    canvasColor: palette.cream,
    dividerColor: palette.border,
    splashColor: palette.primary.withValues(alpha: 0.10),
    highlightColor: palette.primary.withValues(alpha: 0.06),
    textTheme: ThemeData(brightness: brightness)
        .textTheme
        .apply(
          bodyColor: palette.text,
          displayColor: palette.text,
          fontFamily: LullabayTypography.fontFamily,
        )
        .copyWith(
          displayLarge: LullabayTypography.displayLarge.copyWith(
            color: palette.text,
          ),
          bodyMedium: LullabayTypography.bodyMedium.copyWith(
            color: palette.text,
          ),
          labelSmall: LullabayTypography.labelSmall.copyWith(
            color: palette.primary,
          ),
        ),
    appBarTheme: AppBarTheme(
      backgroundColor: palette.sand,
      foregroundColor: palette.text,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(
        fontFamily: LullabayTypography.fontFamily,
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: palette.text,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: palette.cream,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      hintStyle: TextStyle(
        fontFamily: LullabayTypography.fontFamily,
        fontSize: 12,
        color: palette.mutedText,
      ),
      labelStyle: TextStyle(color: palette.mutedText),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: palette.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: palette.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: palette.primary, width: 1.5),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: palette.primary,
        foregroundColor: dark ? const Color(0xFF172324) : palette.cream,
        minimumSize: const Size.fromHeight(48),
        textStyle: const TextStyle(
          fontFamily: LullabayTypography.fontFamily,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
        elevation: 0,
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: palette.cream,
      selectedColor: palette.mint,
      side: BorderSide(color: palette.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      labelStyle: TextStyle(
        fontFamily: LullabayTypography.fontFamily,
        fontSize: 12,
        color: palette.text,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 3),
    ),
    cardTheme: CardThemeData(
      color: palette.cream,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: palette.cream,
      indicatorColor: palette.mint,
      labelTextStyle: WidgetStatePropertyAll(
        TextStyle(color: palette.mutedText),
      ),
    ),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: palette.cream,
      selectedItemColor: palette.primary,
      unselectedItemColor: palette.mutedText,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.selected)
              ? palette.primary
              : palette.mutedText),
    ),
    dividerTheme: DividerThemeData(color: palette.border),
  );
}
