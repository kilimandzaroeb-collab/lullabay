import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lullabay/core/design/app_theme.dart';
import 'package:lullabay/presentation/screens/support_share_card_screen.dart';

void main() {
  testWidgets('slajdy można edytować i zobaczyć przed udostępnieniem', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/karta',
      routes: [
        GoRoute(
          path: '/karta',
          builder: (context, state) => const SupportShareCardScreen(),
        ),
        GoRoute(
          path: '/profil',
          builder: (context, state) => const Scaffold(
            body: Center(child: Text('Profil')),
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

    expect(find.text('Podział codziennych zadań'), findsOneWidget);
    final titleField = find.byType(TextField).first;
    expect(
      tester.widget<TextField>(titleField).controller?.text,
      'Najpierw zapytaj',
    );
    expect(
      find.descendant(
        of: find.byType(PageView),
        matching: find.text('Najpierw zapytaj'),
      ),
      findsOneWidget,
    );
    expect(find.text('Udostępnij 3 slajdy'), findsOneWidget);

    await tester.ensureVisible(titleField);
    await tester.enterText(titleField, 'Tytuł poprawiony');
    await tester.pump();
    expect(
      tester.widget<TextField>(titleField).controller?.text,
      'Tytuł poprawiony',
    );
    expect(
      find.descendant(
        of: find.byType(PageView),
        matching: find.text('Tytuł poprawiony'),
      ),
      findsOneWidget,
    );

    tester.testTextInput.hide();
    await tester.pump();
    final nextSlide = find.byTooltip('Następny slajd');
    await tester.ensureVisible(nextSlide);
    await tester.tap(nextSlide);
    await tester.pumpAndSettle();

    expect(find.text('Slajd 2 z 3'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField).first).controller?.text,
      'Wybierz konkretną rzecz',
    );
    expect(
      find.descendant(
        of: find.byType(PageView),
        matching: find.text('Wybierz konkretną rzecz'),
      ),
      findsOneWidget,
    );
  });
}
