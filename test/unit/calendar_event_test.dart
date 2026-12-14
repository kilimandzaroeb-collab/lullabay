import 'package:flutter_test/flutter_test.dart';
import 'package:lullabay/data/models/calendar_event.dart';

void main() {
  group('CalendarEvent JSON', () {
    test('roundtrip zachowuje dane wydarzenia i przypomnienie', () {
      final event = CalendarEvent(
        id: 'evt-1',
        title: 'Wizyta',
        startsAt: DateTime(2027, 1, 12, 9, 30),
        location: 'Przychodnia',
        note: 'Zabrać dokumenty',
        reminderMinutesBefore: 60,
        type: CalendarEventType.personal,
        status: CalendarEventStatus.scheduled,
      );

      final restored = CalendarEvent.fromJson(event.toJson());

      expect(restored.id, event.id);
      expect(restored.title, event.title);
      expect(restored.startsAt, event.startsAt);
      expect(restored.location, event.location);
      expect(restored.note, event.note);
      expect(restored.reminderMinutesBefore, 60);
      expect(restored.type, CalendarEventType.personal);
      expect(restored.status, CalendarEventStatus.scheduled);
    });

    test('nieznany status lub typ ma bezpieczną wartość domyślną', () {
      final restored = CalendarEvent.fromJson({
        'id': 'evt-2',
        'title': 'Zadanie',
        'startsAt': '2027-02-01T12:00:00.000',
        'type': 'unknown',
        'status': 'unknown',
      });

      expect(restored.type, CalendarEventType.personal);
      expect(restored.status, CalendarEventStatus.scheduled);
      expect(restored.reminderMinutesBefore, isNull);
    });

    test('etykieta przypomnienia jest czytelna', () {
      final event = CalendarEvent(
        id: 'evt-3',
        title: 'Badanie',
        startsAt: DateTime(2027, 3, 1, 10),
        reminderMinutesBefore: 1440,
      );

      expect(event.reminderLabel, '1 dzień przed');
      expect(event.copyWithStatus(CalendarEventStatus.completed).status,
          CalendarEventStatus.completed);
    });
  });
}
