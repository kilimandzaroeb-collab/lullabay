import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lullabay/core/providers/content_providers.dart';
import 'package:lullabay/data/sources/module_json_loader.dart';
import 'package:lullabay/presentation/screens/ask_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const modules = <String, ModuleContent>{
    'nutrition': ModuleContent(
      moduleId: 'nutrition',
      title: 'Żywienie',
      description: 'Karmienie i żywienie dziecka.',
      referenceBooks: [],
      stages: [
        ModuleStageContent(
          ageRange: '0-3 miesiące',
          title: 'Karmienie piersią',
          content: 'Dziecko może być karmione na żądanie.',
          tips: ['Upewnij się, że dziecko dobrze chwyta pierś.'],
        ),
      ],
    ),
  };

  testWidgets('pytanie pokazuje dopasowany materiał z lokalnego katalogu', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          moduleContentsProvider.overrideWith((ref) async => modules),
        ],
        child: const MaterialApp(home: AskScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Jak karmić piersią?');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(find.text('Pasujące materiały'), findsOneWidget);
    expect(find.text('Karmienie piersią'), findsWidgets);
    expect(find.text('Dziecko • 0-3 miesiące'), findsOneWidget);
    expect(find.textContaining('karmione na żądanie'), findsOneWidget);
    expect(
      find.textContaining('bez generowania indywidualnych porad'),
      findsOneWidget,
    );
  });

  testWidgets('potoczne hasło zwraca materiał lokalny bez generowania porady', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          moduleContentsProvider.overrideWith((ref) async => modules),
        ],
        child: const MaterialApp(home: AskScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'butelką');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(find.text('Pasujące materiały'), findsOneWidget);
    expect(find.text('Karmienie piersią'), findsWidgets);
    expect(
      find.textContaining('bez generowania indywidualnych porad'),
      findsOneWidget,
    );
  });

  testWidgets('brak dopasowania jest jawny i prowadzi do pełnego katalogu', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          moduleContentsProvider.overrideWith((ref) async => modules),
        ],
        child: const MaterialApp(home: AskScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'samochód i pogoda');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(find.textContaining('Nie znaleźliśmy materiału'), findsOneWidget);
    expect(find.text('Pasujące materiały'), findsNothing);
    expect(find.text('Otwórz katalog Wiedza'), findsOneWidget);
  });
}
