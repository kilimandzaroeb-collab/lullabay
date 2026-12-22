import 'package:flutter_test/flutter_test.dart';
import 'package:lullabay/data/services/calendar_notification_service.dart';
import 'package:timezone/data/latest.dart' as timezone_data;
import 'package:timezone/timezone.dart' as timezone;

void main() {
  late final timezone.Location warsaw;
  setUpAll(() {
    timezone_data.initializeTimeZones();
    warsaw = timezone.getLocation('Europe/Warsaw');
  });

  test('identyfikator powiadomienia jest stabilny i dodatni', () {
    final first =
        CalendarNotificationService.notificationIdForEventId('event-123');
    final second =
        CalendarNotificationService.notificationIdForEventId('event-123');
    final other =
        CalendarNotificationService.notificationIdForEventId('event-124');

    expect(first, second);
    expect(first, inInclusiveRange(0, 0x7fffffff));
    expect(other, isNot(first));
  });

  group('lokalny czas krótkich podpowiedzi', () {
    test('codzienny termin zachowuje 10:00 po zmianie czasu na letni', () {
      final now = timezone.TZDateTime(warsaw, 2026, 3, 28, 11);
      final next = CalendarNotificationService.nextSuggestionTimeAt(
        location: warsaw,
        now: now,
      );

      expect((next.year, next.month, next.day, next.hour), (2026, 3, 29, 10));
      expect(next.minute, 0);
      expect(next.timeZoneOffset, const Duration(hours: 2));
    });

    test('codzienny termin zachowuje 10:00 po jesiennej zmianie czasu', () {
      final now = timezone.TZDateTime(warsaw, 2026, 10, 24, 11);
      final next = CalendarNotificationService.nextSuggestionTimeAt(
        location: warsaw,
        now: now,
      );

      expect((next.year, next.month, next.day, next.hour), (2026, 10, 25, 10));
      expect(next.minute, 0);
      expect(next.timeZoneOffset, const Duration(hours: 1));
    });

    test('termin cotygodniowy zachowuje 10:00 po zmianie czasu na letni', () {
      final now = timezone.TZDateTime(warsaw, 2026, 3, 28, 11);
      final next = CalendarNotificationService.nextSuggestionTimeAt(
        location: warsaw,
        now: now,
        weekday: DateTime.monday,
      );

      expect((next.year, next.month, next.day, next.hour), (2026, 3, 30, 10));
      expect(next.minute, 0);
      expect(next.timeZoneOffset, const Duration(hours: 2));
    });

    test('skipToday pomija dzisiejszą godzinę, ale nie zmienia lokalnego czasu', () {
      final now = timezone.TZDateTime(warsaw, 2026, 3, 29, 9);
      final next = CalendarNotificationService.nextSuggestionTimeAt(
        location: warsaw,
        now: now,
        skipToday: true,
      );

      expect((next.year, next.month, next.day, next.hour), (2026, 3, 30, 10));
      expect(next.timeZoneOffset, const Duration(hours: 2));
    });

    test('dla dnia tygodnia po bieżącym terminie wybiera następny tydzień', () {
      final now = timezone.TZDateTime(warsaw, 2026, 3, 30, 11);
      final next = CalendarNotificationService.nextSuggestionTimeAt(
        location: warsaw,
        now: now,
        weekday: DateTime.monday,
      );

      expect((next.year, next.month, next.day, next.hour), (2026, 4, 6, 10));
    });
  });
}
