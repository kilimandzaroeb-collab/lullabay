import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lullabay/presentation/widgets/stage_content_sections.dart';

void main() {
  testWidgets('pokazuje dostępne sekcje z materiału i wskazówki', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: StageContentSections(
            bodyChanges: ['Treść o zmianach.'],
            curiosities: ['Krótka ciekawostka.'],
            tips: ['Wskazówka do poznania.'],
          ),
        ),
      ),
    );

    expect(find.text('Zmiany w ciele i samopoczuciu'), findsOneWidget);
    expect(find.text('Ciekawostki z materiałów'), findsOneWidget);
    expect(find.text('Wskazówki z materiałów'), findsOneWidget);
    expect(find.text('Treść o zmianach.'), findsOneWidget);
    expect(find.text('Krótka ciekawostka.'), findsOneWidget);
    expect(find.text('Wskazówka do poznania.'), findsOneWidget);
  });

  testWidgets('starszy materiał bez rozdzielonych sekcji wyświetla treść', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: StageContentSections(content: 'Starszy opis etapu.'),
        ),
      ),
    );

    expect(find.text('Starszy opis etapu.'), findsOneWidget);
    expect(find.text('Ciekawostki z materiałów'), findsNothing);
    expect(find.text('Zmiany w ciele i samopoczuciu'), findsNothing);
  });
}
