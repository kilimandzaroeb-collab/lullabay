import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lullabay/data/models/care_entry.dart';
import 'package:lullabay/presentation/screens/care_log_screen.dart';

void main() {
  testWidgets('milk-storage safety notes are available in the entry form', (
    tester,
  ) async {
    await _openEditor(tester, CareEntryType.milkStorage);

    expect(
      find.text('Bezpieczne przechowywanie mleka kobiecego'),
      findsOneWidget,
    );
    await tester.ensureVisible(
      find.text('Bezpieczne przechowywanie mleka kobiecego'),
    );
    await tester.tap(find.text('Bezpieczne przechowywanie mleka kobiecego'));
    await tester.pumpAndSettle();

    expect(find.textContaining('do 4 godzin'), findsOneWidget);
    expect(find.textContaining('do 12 miesięcy'), findsOneWidget);
    expect(find.textContaining('nie wylicza terminu'), findsOneWidget);
  });

  testWidgets('solid-food safety notes avoid allergy diagnosis', (
    tester,
  ) async {
    await _openEditor(tester, CareEntryType.solidFood);

    expect(find.text('Alergeny i bezpieczne podawanie'), findsOneWidget);
    expect(find.textContaining('nie rozpoznaje alergii'), findsOneWidget);
    await tester.ensureVisible(find.text('Alergeny i bezpieczne podawanie'));
    await tester.tap(find.text('Alergeny i bezpieczne podawanie'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('nie trzeba celowo opóźniać alergenów'),
      findsOneWidget,
    );
    expect(find.textContaining('całych orzechów ani popcornu'), findsOneWidget);
  });

  testWidgets('B8 health forms save editable descriptive records only', (
    tester,
  ) async {
    const scenarios =
        <
          ({
            CareEntryType type,
            String titleLabel,
            String sourceLabel,
            String noteLabel,
            String title,
          })
        >[
          (
            type: CareEntryType.healthVisit,
            titleLabel: 'Wizyta lub własna etykieta',
            sourceLabel: 'Specjalista lub placówka (opcjonalnie)',
            noteLabel: 'Pytania lub prywatna notatka po wizycie (opcjonalnie)',
            title: 'Wizyta kontrolna',
          ),
          (
            type: CareEntryType.exam,
            titleLabel: 'Nazwa badania lub własna etykieta',
            sourceLabel: 'Źródło, np. laboratorium (opcjonalnie)',
            noteLabel: 'Własna notatka o badaniu (opcjonalnie)',
            title: 'Badanie wpisane ręcznie',
          ),
          (
            type: CareEntryType.symptom,
            titleLabel: 'Objaw — własne określenie',
            sourceLabel: 'Kontekst lub źródło (opcjonalnie)',
            noteLabel: 'Własna notatka o objawie (opcjonalnie)',
            title: 'Własny opis objawu',
          ),
          (
            type: CareEntryType.medication,
            titleLabel: 'Nazwa leku — wpisana przez Ciebie',
            sourceLabel: 'Źródło informacji o leku (opcjonalnie)',
            noteLabel:
                'Własna notatka do leku (opcjonalnie; bez zaleceń aplikacji)',
            title: 'Lek wpisany tekstem',
          ),
        ];

    Finder textField(String label) => find.byWidgetPredicate(
      (widget) => widget is TextField && widget.decoration?.labelText == label,
    );

    for (final scenario in scenarios) {
      CareEntry? savedEntry;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  savedEntry = await showDialog<CareEntry>(
                    context: context,
                    builder: (_) => CareEntryEditorDialog(type: scenario.type),
                  );
                },
                child: Text('Otwórz ${scenario.type.name}'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Otwórz ${scenario.type.name}'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Data i godzina:'), findsOneWidget);
      expect(
        find.textContaining('nie jest synchronizowany z chmurą'),
        findsOneWidget,
      );
      expect(textField(scenario.titleLabel), findsOneWidget);
      expect(textField(scenario.sourceLabel), findsOneWidget);
      expect(textField(scenario.noteLabel), findsOneWidget);
      expect(find.text('Wartość'), findsNothing);

      await tester.tap(find.text('Zapisz'));
      await tester.pumpAndSettle();
      expect(savedEntry, isNull);
      expect(find.text('Dodaj krótką nazwę tego wpisu.'), findsOneWidget);

      await tester.ensureVisible(textField(scenario.titleLabel));
      await tester.enterText(textField(scenario.titleLabel), scenario.title);
      await tester.ensureVisible(textField(scenario.sourceLabel));
      await tester.enterText(textField(scenario.sourceLabel), 'Źródło własne');
      await tester.ensureVisible(textField(scenario.noteLabel));
      await tester.enterText(textField(scenario.noteLabel), 'Krótka notatka.');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Zapisz'));
      await tester.tap(find.text('Zapisz'));
      await tester.pumpAndSettle();

      expect(savedEntry, isNotNull);
      expect(savedEntry!.type, scenario.type);
      expect(savedEntry!.title, scenario.title);
      expect(savedEntry!.source, 'Źródło własne');
      expect(savedEntry!.note, 'Krótka notatka.');
      expect(savedEntry!.amount, isNull);
      expect(savedEntry!.unit, isNull);
      expect(savedEntry!.startedAt, isNotNull);
    }
  });

  testWidgets('feeding form controls have touch targets of at least 48 dp', (
    tester,
  ) async {
    await _openEditor(tester, CareEntryType.feeding);

    final targets = [
      find.widgetWithText(OutlinedButton, 'Start'),
      find.widgetWithText(OutlinedButton, 'Zmień stronę'),
      find.widgetWithText(TextButton, 'Wpisz czas ręcznie'),
      find.widgetWithText(ElevatedButton, 'Zapisz karmienie'),
      find.widgetWithText(TextButton, 'Zapisz bez mierzenia czasu'),
    ];

    for (final target in targets) {
      expect(target, findsOneWidget);
      await tester.ensureVisible(target);
      final size = tester.getSize(target);
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    }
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
                  builder: (_) =>
                      const CareEntryEditorDialog(type: CareEntryType.feeding),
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

  testWidgets(
    'voice draft stays editable and does not bypass feeding validation',
    (tester) async {
      CareEntry? savedEntry;
      final draft = CareEntry(
        id: 'voice-draft-1',
        type: CareEntryType.feeding,
        startedAt: DateTime(2026, 12, 12, 12),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  savedEntry = await showDialog<CareEntry>(
                    context: context,
                    builder: (_) => CareEntryEditorDialog(
                      type: CareEntryType.feeding,
                      initialEntry: draft,
                      voiceTranscript: 'Zapisz karmienie piersią, 15 minut',
                    ),
                  );
                },
                child: const Text('Otwórz szkic'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Otwórz szkic'));
      await tester.pumpAndSettle();
      expect(find.text('Sprawdź szkic karmienia'), findsOneWidget);
      expect(find.text('Sprawdź rozpoznany tekst'), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('voice-transcript')))
            .controller!
            .text,
        'Zapisz karmienie piersią, 15 minut',
      );

      await tester.ensureVisible(find.text('Zapisz karmienie'));
      await tester.tap(find.text('Zapisz karmienie'));
      await tester.pumpAndSettle();
      expect(savedEntry, isNull);
      expect(find.text('Wybierz rodzaj karmienia.'), findsOneWidget);

      await tester.tap(find.text('Dołącz tekst jako notatkę'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('voice-transcript')),
        'Karmienie piersią, około 15 minut',
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Pierś'));
      await tester.tap(find.text('Pierś'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Zapisz karmienie'));
      await tester.tap(find.text('Zapisz karmienie'));
      await tester.pumpAndSettle();

      expect(savedEntry, isNotNull);
      expect(savedEntry!.feedingMethods, contains('breastfeeding'));
      expect(
        savedEntry!.note,
        'Rozpoznany tekst: Karmienie piersią, około 15 minut',
      );
    },
  );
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
