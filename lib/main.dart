import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/design/app_theme.dart';
import 'core/providers/night_feeding_provider.dart';
import 'core/providers/theme_mode_provider.dart';
import 'core/settings/theme_mode_preference.dart';
import 'presentation/routing/app_router.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const ProviderScope(
      child: LullabayApp(),
    ),
  );
}

class LullabayApp extends ConsumerStatefulWidget {
  const LullabayApp({super.key});

  @override
  ConsumerState<LullabayApp> createState() => _LullabayAppState();
}

class _LullabayAppState extends ConsumerState<LullabayApp> {
  late final GoRouter _router = AppRouter().router;

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final preference = ref.watch(themeModePreferenceProvider).asData?.value ??
        ThemeModePreference.system;
    final nightMode = ref.watch(nightFeedingModeProvider).asData?.value;
    final localNow =
        ref.watch(localClockProvider).asData?.value ?? DateTime.now();
    final nightModeActive = nightMode?.isActiveAt(localNow) ?? false;

    return MaterialApp.router(
      title: 'Lullabay',
      theme: buildLullabayTheme(dark: false),
      darkTheme: buildLullabayTheme(
        dark: true,
        nightFeedingMode: nightModeActive,
      ),
      themeMode: nightModeActive ? ThemeMode.dark : preference.toThemeMode(),
      themeAnimationDuration:
          nightModeActive ? Duration.zero : const Duration(milliseconds: 200),
      themeAnimationStyle:
          nightModeActive ? AnimationStyle.noAnimation : null,
      routerConfig: _router,
      debugShowCheckedModeBanner: false,
      builder: (context, child) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(
            disableAnimations: media.disableAnimations || nightModeActive,
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
