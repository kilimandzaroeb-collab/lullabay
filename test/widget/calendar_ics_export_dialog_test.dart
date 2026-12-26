import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lullabay/data/models/calendar_event.dart';
import 'package:lullabay/presentation/widgets/calendar_ics_export_dialog.dart';

void main() {
  testWidgets('wybór i podgląd pokazują wyłącznie neutralny wpis ICS', (
    tester,
  ) async {
    final event = CalendarEvent(
      id: 'private-event',
      title: 'Wrażliwe badanie kontrolne',
      startsAt: DateTime(2027, 3, 14, 10, 30),
      location: 'Miejsce, którego nie eksportujemy',
      note: 'Prywatna notatka',
      reminderMinutesBefore: 60,
    );
    List<CalendarEvent>? result;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () async {
                result = await showDialog<List<CalendarEvent>>(
                  context: context,
                  builder: (_) => CalendarIcsExportDialog(events: [event]),
                );
              },
              child: const Text('Otwórz eksport'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Otwórz eksport'));
    await tester.pumpAndSettle();
    expect(find.text('Wrażliwe badanie kontrolne'), findsOneWidget);
    expect(find.text('14.03.2027  10:30'), findsOneWidget);
    expect(
      tester
          .widget<ElevatedButton>(
            find.widgetWithText(ElevatedButton, 'Podgląd ICS (0)'),
          )
          .onPressed,
      isNull,
    );

    await tester.tap(find.byType(CheckboxListTile).first);
    await tester.pump();
    await tester.tap(find.text('Podgląd ICS (1)'));
    await tester.pumpAndSettle();

    expect(find.text('Podgląd pliku ICS'), findsOneWidget);
    expect(find.text('Wrażliwe badanie kontrolne'), findsNothing);
    expect(find.text('Miejsce, którego nie eksportujemy'), findsNothing);
    expect(find.text('Prywatna notatka'), findsNothing);
    expect(find.text('Wydarzenie'), findsOneWidget);
    expect(find.text('14.03.2027  10:30'), findsOneWidget);
    expect(
      find.textContaining('własne domyślne przypomnienie'),
      findsOneWidget,
    );
    expect(
      find.textContaining('czasem import wymaga komputera'),
      findsOneWidget,
    );

    await tester.tap(find.text('Wróć'));
    await tester.pumpAndSettle();
    expect(find.text('Wrażliwe badanie kontrolne'), findsOneWidget);
    expect(
      tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value,
      isTrue,
    );

    await tester.tap(find.text('Podgląd ICS (1)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Udostępnij plik ICS'));
    await tester.pumpAndSettle();

    expect(result, [event]);
  });
}
