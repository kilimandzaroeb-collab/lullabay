import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lullabay/data/models/care_entry.dart';
import 'package:lullabay/presentation/screens/care_log_screen.dart';

void main() {
  testWidgets('milk-storage safety notes are available in the entry form', (
    tester,
  ) async {
    await _openEditor(tester, CareEntryType.milkStorage);

    expect(find.text('Bezpieczne przechowywanie mleka kobiecego'), findsOneWidget);
    await tester.ensureVisible(
      find.text('Bezpieczne przechowywanie mleka kobiecego'),
    );
    await tester.tap(find.text('Bezpieczne przechowywanie mleka kobiecego'));
    await tester.pumpAndSettle();

    expect(find.textContaining('do 4 godzin'), findsOneWidget);
    expect(find.textContaining('do 12 miesięcy'), findsOneWidget);
    expect(find.textContaining('nie wylicza terminu'), findsOneWidget);
  });

  testWidgets('solid-food safety notes avoid allergy diagnosis', (tester) async {
    await _openEditor(tester, CareEntryType.solidFood);

    expect(find.text('Alergeny i bezpieczne podawanie'), findsOneWidget);
    expect(find.textContaining('nie rozpoznaje alergii'), findsOneWidget);
    await tester.ensureVisible(find.text('Alergeny i bezpieczne podawanie'));
    await tester.tap(find.text('Alergeny i bezpieczne podawanie'));
    await tester.pumpAndSettle();

    expect(find.textContaining('nie trzeba celowo opóźniać alergenów'), findsOneWidget);
    expect(find.textContaining('całych orzechów ani popcornu'), findsOneWidget);
  });

  testWidgets('breastfeeding entry can be saved without timer or side', (
    tester,
  ) async {
    CareEntry? savedEntry;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () async {
                savedEntry = await showDialog<CareEntry>(
                  context: context,
                  builder: (_) => const CareEntryEditorDialog(
                    type: CareEntryType.feeding,
                  ),
                );
              },
              child: const Text('Otwórz formularz'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Otwórz formularz'));
    await tester.pumpAndSettle();
    expect(find.text('Dodaj karmienie'), findsOneWidget);
    expect(find.text('00:00:00'), findsOneWidget);
    await tester.ensureVisible(find.text('Lewa'));
    await tester.tap(find.text('Lewa'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Pomiń'));
    await tester.tap(find.text('Pomiń'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Zapisz bez mierzenia czasu'));
    await tester.tap(find.text('Zapisz bez mierzenia czasu'));
    await tester.pumpAndSettle();

    expect(savedEntry, isNotNull);
    expect(savedEntry!.type, CareEntryType.feeding);
    expect(savedEntry!.feedingMethods, contains('breastfeeding'));
    expect(savedEntry!.durationSeconds, isNull);
    expect(savedEntry!.breastSides, isEmpty);
    expect(savedEntry!.amount, isNull);
  });
}

Future<void> _openEditor(WidgetTester tester, CareEntryType type) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: ElevatedButton(
            onPressed: () => showDialog<CareEntry>(
              context: context,
              builder: (_) => CareEntryEditorDialog(type: type),
            ),
            child: const Text('Otwórz formularz'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Otwórz formularz'));
  await tester.pumpAndSettle();
}
