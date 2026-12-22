import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/design/app_theme.dart';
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

    return MaterialApp.router(
      title: 'Lullabay',
      theme: buildLullabayTheme(dark: false),
      darkTheme: buildLullabayTheme(dark: true),
      themeMode: preference.toThemeMode(),
      routerConfig: _router,
      debugShowCheckedModeBanner: false,
    );
  }
}
