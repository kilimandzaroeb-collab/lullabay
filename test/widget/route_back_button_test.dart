import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lullabay/presentation/screens/main_shell.dart';
import 'package:lullabay/presentation/widgets/route_back_button.dart';

void main() {
  testWidgets('widoczny przycisk wraca do poprzedniego ekranu i zachowuje stan', (
    tester,
  ) async {
    final router = _detailRouter('/wiedza?collection=recent');
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    expect(find.text('Kolekcja: recent'), findsOneWidget);

    await tester.tap(find.text('Otwórz moduł'));
    await tester.pumpAndSettle();
    expect(find.text('Szczegóły modułu'), findsOneWidget);

    await tester.tap(find.byTooltip('Wróć'));
    await tester.pumpAndSettle();
    expect(find.text('Kolekcja: recent'), findsOneWidget);
  });

  testWidgets('systemowy Wstecz zamyka ekran szczegółów i zachowuje kontekst', (
    tester,
  ) async {
    final router = _detailRouter('/wiedza?collection=recent');
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.tap(find.text('Otwórz moduł'));
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Kolekcja: recent'), findsOneWidget);
  });

  testWidgets('przycisk na trasie bez historii kieruje do bezpiecznej zakładki', (
    tester,
  ) async {
    final router = _detailRouter('/module/sleep');
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    expect(find.text('Szczegóły modułu'), findsOneWidget);

    await tester.tap(find.byTooltip('Wróć'));
    await tester.pumpAndSettle();
    expect(find.text('Kolekcja: brak'), findsOneWidget);
  });

  testWidgets('systemowy Wstecz na trasie bez historii otwiera zakładkę', (
    tester,
  ) async {
    final router = _detailRouter('/module/sleep');
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Kolekcja: brak'), findsOneWidget);
  });

  testWidgets('systemowy Wstecz z innej zakładki wraca na stronę główną', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) =>
              MainShell(navigationShell: navigationShell),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/',
                  builder: (context, state) => const Scaffold(
                    body: Center(child: Text('Strona główna')),
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/etap',
                  builder: (context, state) => const Scaffold(
                    body: Center(child: Text('Widok etapu')),
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    expect(find.text('Strona główna'), findsOneWidget);

    await tester.tap(find.text('Etap'));
    await tester.pumpAndSettle();
    expect(find.text('Widok etapu'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Strona główna'), findsOneWidget);
  });
}

GoRouter _detailRouter(String initialLocation) => GoRouter(
      initialLocation: initialLocation,
      routes: [
        GoRoute(
          path: '/wiedza',
          builder: (context, state) => _KnowledgePage(
            collection: state.uri.queryParameters['collection'],
          ),
        ),
        GoRoute(
          path: '/module/:id',
          builder: (context, state) => RouteBackScope(
            fallbackLocation: '/wiedza',
            child: Scaffold(
              appBar: AppBar(
                leading: const RouteBackButton(fallbackLocation: '/wiedza'),
              ),
              body: const Center(child: Text('Szczegóły modułu')),
            ),
          ),
        ),
      ],
    );

class _KnowledgePage extends StatelessWidget {
  final String? collection;

  const _KnowledgePage({required this.collection});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Kolekcja: ${collection ?? 'brak'}'),
            TextButton(
              onPressed: () => context.push('/module/sleep'),
              child: const Text('Otwórz moduł'),
            ),
          ],
        ),
      ),
    );
  }
}
