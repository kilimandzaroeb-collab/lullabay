import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lullabay/core/design/app_theme.dart';
import 'package:lullabay/presentation/routing/app_router.dart';
import 'package:lullabay/presentation/screens/guest_demo_screen.dart';

void main() {
  testWidgets('pokaz ma trzy ekrany, syntetyczne dane i kończy się bez zapisu', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/pokaz',
      routes: [
        GoRoute(
          path: '/pokaz',
          builder: (context, state) => const GuestDemoScreen(),
        ),
        GoRoute(
          path: '/onboarding',
          builder: (context, state) => const Scaffold(
            body: Center(child: Text('Konfiguracja profilu')),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      MaterialApp.router(
        theme: buildLullabayTheme(dark: false),
        routerConfig: router,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Odkrywaj w swoim tempie'), findsOneWidget);
    expect(
      tester.widget<Text>(find.text('Odkrywaj w swoim tempie')).style?.fontSize,
      greaterThanOrEqualTo(28),
    );
    expect(
      find.textContaining('wyłącznie przykładowych danych'),
      findsOneWidget,
    );

    final continueButton = find.widgetWithText(FilledButton, 'Następny ekran');
    await tester.tap(continueButton);
    await tester.pumpAndSettle();
    expect(find.text('Zapisuj tylko to, co chcesz'), findsOneWidget);
    expect(
      find.textContaining('To syntetyczne dane demonstracyjne'),
      findsOneWidget,
    );

    await tester.tap(find.widgetWithText(FilledButton, 'Następny ekran'));
    await tester.pumpAndSettle();
    expect(find.text('Dostosuj aplikację do siebie'), findsOneWidget);
    expect(find.text('Zakończ pokaz'), findsOneWidget);

    final finishButton = find.widgetWithText(FilledButton, 'Zakończ pokaz');
    final buttonSize = tester.getSize(finishButton);
    expect(buttonSize.height, greaterThanOrEqualTo(48));

    await tester.tap(finishButton);
    await tester.pumpAndSettle();
    expect(find.text('Konfiguracja profilu'), findsOneWidget);
  });

  testWidgets('pokaz można otworzyć bez utworzonego profilu', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final router = AppRouter().router;
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp.router(
          theme: buildLullabayTheme(dark: false),
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Witaj w Lullabay'), findsOneWidget);
    router.go('/pokaz');
    await tester.pumpAndSettle();

    expect(find.text('Odkrywaj w swoim tempie'), findsOneWidget);
  });
}
