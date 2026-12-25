import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lullabay/data/models/calendar_event.dart';
import 'package:lullabay/data/services/calendar_ics_export_service.dart';

void main() {
  const service = CalendarIcsExportService();

  test(
    'tworzy ICS z UTC i nie eksportuje wrażliwych pól ani przypomnienia',
    () {
      final event = CalendarEvent(
        id: 'event-private-1',
        title: 'USG kontrolne — nazwisko pacjentki',
        startsAt: DateTime.utc(2027, 4, 2, 10, 15, 42),
        location: 'Przychodnia przy ulicy Testowej 7',
        note: 'Prywatna notatka z przygotowaniem',
        reminderMinutesBefore: 60,
      );

      final ics = service.buildCalendar([
        event,
      ], generatedAt: DateTime.utc(2027, 1, 1, 8, 9, 10));

      expect(ics, startsWith('BEGIN:VCALENDAR\r\nVERSION:2.0\r\n'));
      expect(ics, contains('METHOD:PUBLISH\r\n'));
      expect(ics, contains('DTSTAMP:20270101T080910Z\r\n'));
      expect(ics, contains('DTSTART:20270402T101542Z\r\n'));
      expect(ics, contains('SUMMARY:Wydarzenie\r\n'));
      expect(ics, contains('CLASS:PRIVATE\r\n'));
      expect(ics, contains('END:VCALENDAR\r\n'));
      expect(ics, isNot(contains('USG kontrolne')));
      expect(ics, isNot(contains('nazwisko pacjentki')));
      expect(ics, isNot(contains('Przychodnia')));
      expect(ics, isNot(contains('Prywatna notatka')));
      expect(ics, isNot(contains('VALARM')));
      expect(ics, isNot(contains('LOCATION:')));
      expect(ics, isNot(contains('DESCRIPTION:')));
      expect(ics, isNot(contains('DTEND:')));
      expect(ics, isNot(contains('DURATION:')));
      expect(ics, isNot(contains('event-private-1')));
      expect(ics.replaceAll('\r\n', ''), isNot(contains('\n')));
    },
  );

  test('UTC zachowuje momenty po obu stronach zmian czasu w Warszawie', () {
    final events = [
      CalendarEvent(
        id: 'spring-before',
        title: 'Nieeksportowany tytuł',
        startsAt: DateTime.parse('2027-03-28T01:30:00+01:00'),
      ),
      CalendarEvent(
        id: 'spring-after',
        title: 'Nieeksportowany tytuł',
        startsAt: DateTime.parse('2027-03-28T03:30:00+02:00'),
      ),
      CalendarEvent(
        id: 'autumn-summer-offset',
        title: 'Nieeksportowany tytuł',
        startsAt: DateTime.parse('2027-10-31T02:30:00+02:00'),
      ),
      CalendarEvent(
        id: 'autumn-winter-offset',
        title: 'Nieeksportowany tytuł',
        startsAt: DateTime.parse('2027-10-31T02:30:00+01:00'),
      ),
    ];

    final ics = service.buildCalendar(events);

    expect(ics, contains('DTSTART:20270328T003000Z\r\n'));
    expect(ics, contains('DTSTART:20270328T013000Z\r\n'));
    expect(ics, contains('DTSTART:20271031T003000Z\r\n'));
    expect(ics, contains('DTSTART:20271031T013000Z\r\n'));
    expect(ics, isNot(contains('TZID=')));
  });

  test('stały UID ułatwia aktualizację, a powtórzony ID daje jeden wpis', () {
    final original = CalendarEvent(
      id: 'event-to-update',
      title: 'Wizyta przed zmianą',
      startsAt: DateTime.utc(2027, 5, 1, 9),
    );
    final updated = CalendarEvent(
      id: 'event-to-update',
      title: 'Nowa, prywatna nazwa',
      startsAt: DateTime.utc(2027, 5, 2, 11),
      icsSequence: 1,
    );

    final firstExport = service.buildCalendar([
      original,
    ], generatedAt: DateTime.utc(2027, 4, 1));
    final secondExport = service.buildCalendar([
      original,
      updated,
    ], generatedAt: DateTime.utc(2027, 4, 2));
    final reversedExport = service.buildCalendar([
      updated,
      original,
    ], generatedAt: DateTime.utc(2027, 4, 2));

    final firstUid = _unfoldedLineStartingWith(firstExport, 'UID:');
    final secondUid = _unfoldedLineStartingWith(secondExport, 'UID:');
    expect(secondUid, firstUid);
    expect(firstUid, contains('@calendar.lullabay.app'));
    expect(firstUid, isNot(contains('event-to-update')));
    expect(_count(secondExport, 'BEGIN:VEVENT'), 1);
    expect(secondExport, contains('DTSTART:20270502T110000Z\r\n'));
    expect(secondExport, isNot(contains('DTSTART:20270501T090000Z')));
    expect(secondExport, contains('DTSTAMP:20270402T000000Z\r\n'));
    expect(secondExport, contains('SEQUENCE:1\r\n'));
    expect(secondExport, isNot(contains('Nowa, prywatna nazwa')));
    expect(_unfoldedLineStartingWith(reversedExport, 'UID:'), firstUid);
    expect(_count(reversedExport, 'BEGIN:VEVENT'), 1);
    expect(reversedExport, contains('DTSTART:20270502T110000Z\r\n'));
    expect(reversedExport, contains('SEQUENCE:1\r\n'));
  });

  test(
    'licznik wersji ICS jest zgodny wstecz i rośnie przy zmianie statusu',
    () {
      final event = _event('versioned').copyWithIcsSequence(3);
      final restored = CalendarEvent.fromJson(event.toJson());
      final legacy = CalendarEvent.fromJson({
        'id': 'legacy',
        'title': 'Starszy wpis',
        'startsAt': '2027-06-01T09:00:00.000Z',
      });

      expect(restored.icsSequence, 3);
      expect(
        restored.copyWithStatus(CalendarEventStatus.completed).icsSequence,
        4,
      );
      expect(CalendarIcsExportService.nextSequence(const []), 0);
      expect(
        CalendarIcsExportService.nextSequence([
          _event('versioned').copyWithIcsSequence(3),
          _event('versioned').copyWithIcsSequence(5),
        ]),
        6,
      );
      expect(legacy.icsSequence, 0);
      expect(
        CalendarEvent.fromJson({
          ...event.toJson(),
          'icsSequence': -5,
        }).icsSequence,
        0,
      );
    },
  );

  test('nie eksportuje zakończonych ani anulowanych wydarzeń', () {
    final scheduled = _event('scheduled');
    final completed = _event(
      'completed',
      status: CalendarEventStatus.completed,
    );
    final cancelled = _event(
      'cancelled',
      status: CalendarEventStatus.cancelled,
    );

    expect(
      CalendarIcsExportService.exportableEvents([
        scheduled,
        completed,
        cancelled,
      ]).map((event) => event.id),
      ['scheduled'],
    );
    expect(
      () => service.buildCalendar([completed, cancelled]),
      throwsArgumentError,
    );
  });

  test('zawija długie linie poniżej limitu 75 oktetów i zachowuje UID', () {
    final event = _event(List.filled(90, 'ż').join());
    final ics = service.buildCalendar([event]);
    final physicalLines = ics.split('\r\n')..removeLast();

    expect(
      physicalLines.every((line) => utf8.encode(line).length <= 75),
      isTrue,
    );

    final unfolded = <String>[];
    for (final line in physicalLines) {
      if (line.startsWith(' ')) {
        unfolded[unfolded.length - 1] += line.substring(1);
      } else {
        unfolded.add(line);
      }
    }
    final uid = unfolded.singleWhere((line) => line.startsWith('UID:'));
    expect(uid, contains('@calendar.lullabay.app'));
    expect(uid, isNot(contains(event.id)));
  });
}

CalendarEvent _event(
  String id, {
  CalendarEventStatus status = CalendarEventStatus.scheduled,
}) => CalendarEvent(
  id: id,
  title: 'Wydarzenie prywatne',
  startsAt: DateTime.utc(2027, 6, 1, 9),
  status: status,
);

String _unfoldedLineStartingWith(String content, String prefix) {
  final lines = content.split('\r\n');
  final start = lines.indexWhere((line) => line.startsWith(prefix));
  if (start < 0) throw StateError('Missing line beginning with $prefix');

  final unfolded = StringBuffer(lines[start]);
  var next = start + 1;
  while (next < lines.length && lines[next].startsWith(' ')) {
    unfolded.write(lines[next].substring(1));
    next++;
  }
  return unfolded.toString();
}

int _count(String content, String value) => content.split(value).length - 1;
