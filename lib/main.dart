import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
    return MaterialApp.router(
      title: 'Lullabay',
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Inter',
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF8B6F5A),
          brightness: Brightness.light,
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Inter',
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF3A3A4A),
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: const Color(0xFF3A3A4A),
      ),
      themeMode: ThemeMode.system,
      routerConfig: AppRouter().router,
      debugShowCheckedModeBanner: false,
    );
  }
}
