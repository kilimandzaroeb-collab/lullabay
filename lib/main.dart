import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/design/colors.dart';
import 'core/design/typography.dart';
import 'presentation/routing/app_router.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const ProviderScope(
      child: LullabayApp(),
    ),
  );
}

class LullabayApp extends StatelessWidget {
  const LullabayApp({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: LullabayColors.primary,
      brightness: Brightness.light,
    ).copyWith(
      primary: LullabayColors.primary,
      onPrimary: LullabayColors.cream,
      secondary: LullabayColors.primaryDark,
      surface: LullabayColors.cream,
      onSurface: LullabayColors.charcoal,
      outline: LullabayColors.border,
    );

    return MaterialApp.router(
      title: 'Lullabay',
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: LullabayTypography.fontFamily,
        colorScheme: colorScheme,
        scaffoldBackgroundColor: LullabayColors.sand,
        appBarTheme: const AppBarTheme(
          backgroundColor: LullabayColors.sand,
          foregroundColor: LullabayColors.charcoal,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          titleTextStyle: TextStyle(
            fontFamily: LullabayTypography.fontFamily,
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: LullabayColors.charcoal,
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: LullabayColors.cream,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 12,
          ),
          hintStyle: const TextStyle(
            fontFamily: LullabayTypography.fontFamily,
            fontSize: 12,
            color: LullabayColors.mutedText,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: LullabayColors.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: LullabayColors.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(
              color: LullabayColors.primary,
              width: 1.5,
            ),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: LullabayColors.primary,
            foregroundColor: LullabayColors.cream,
            minimumSize: const Size.fromHeight(46),
            textStyle: const TextStyle(
              fontFamily: LullabayTypography.fontFamily,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(11),
            ),
            elevation: 0,
          ),
        ),
        chipTheme: ChipThemeData(
          backgroundColor: LullabayColors.cream,
          selectedColor: LullabayColors.mint,
          side: const BorderSide(color: LullabayColors.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          labelStyle: const TextStyle(
            fontFamily: LullabayTypography.fontFamily,
            fontSize: 12,
            color: LullabayColors.charcoal,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 3),
        ),
        dividerColor: LullabayColors.border,
      ),
      themeMode: ThemeMode.light,
      routerConfig: AppRouter().router,
      debugShowCheckedModeBanner: false,
    );
  }
}
