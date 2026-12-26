import 'package:flutter_local_notifications/flutter_local_notifications.dart';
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

  test('C5 uses a stable identifier and generic notification text', () {
    final first =
        CalendarNotificationService.notificationIdForTimeCapsuleLetter(
          'letter-123',
        );
    final second =
        CalendarNotificationService.notificationIdForTimeCapsuleLetter(
          'letter-123',
        );
    final other =
        CalendarNotificationService.notificationIdForTimeCapsuleLetter(
          'letter-124',
        );

    expect(first, second);
    expect(first, inInclusiveRange(0, 0x7fffffff));
    expect(other, isNot(first));
    expect(
      CalendarNotificationService.timeCapsuleNotificationTitle,
      'Lullabay',
    );
    expect(
      CalendarNotificationService.timeCapsuleNotificationBody,
      'Masz przypomnienie w Lullabay.',
    );
  });

  test('identyfikator powiadomienia jest stabilny i dodatni', () {
    final first = CalendarNotificationService.notificationIdForEventId(
      'event-123',
    );
    final second = CalendarNotificationService.notificationIdForEventId(
      'event-123',
    );
    final other = CalendarNotificationService.notificationIdForEventId(
      'event-124',
    );

    expect(first, second);
    expect(first, inInclusiveRange(0, 0x7fffffff));
    expect(other, isNot(first));
  });

  test('uczenie liczy tylko jawne otwarcie powiadomienia karty', () {
    NotificationResponse response(
      NotificationResponseType type, {
      String? payload,
    }) =>
        NotificationResponse(notificationResponseType: type, payload: payload);

    expect(
      CalendarNotificationService.isExplicitDailySuggestionOpen(
        response(
          NotificationResponseType.selectedNotification,
          payload: CalendarNotificationService.dailySuggestionPayload,
        ),
      ),
      isTrue,
    );
    expect(
      CalendarNotificationService.isExplicitDailySuggestionOpen(
        response(
          NotificationResponseType.notificationDismissed,
          payload: CalendarNotificationService.dailySuggestionPayload,
        ),
      ),
      isFalse,
    );
    expect(
      CalendarNotificationService.isExplicitDailySuggestionOpen(
        response(
          NotificationResponseType.selectedNotificationAction,
          payload: CalendarNotificationService.dailySuggestionPayload,
        ),
      ),
      isFalse,
    );
    expect(
      CalendarNotificationService.isExplicitDailySuggestionOpen(
        response(
          NotificationResponseType.selectedNotification,
          payload: 'lullabay-calendar:event-1',
        ),
      ),
      isFalse,
    );
  });

  group('lokalny czas krótkich podpowiedzi', () {
    test('dopasowany termin zachowuje lokalną godzinę po zmianie DST', () {
      final now = timezone.TZDateTime(warsaw, 2026, 3, 28, 23);
      final next = CalendarNotificationService.nextSuggestionTimeAt(
        location: warsaw,
        now: now,
        notificationTimeMinutes: 7 * 60 + 35,
      );

      expect(
        (next.year, next.month, next.day, next.hour, next.minute),
        (2026, 3, 29, 7, 35),
      );
      expect(next.timeZoneOffset, const Duration(hours: 2));
    });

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

    test(
      'skipToday pomija dzisiejszą godzinę, ale nie zmienia lokalnego czasu',
      () {
        final now = timezone.TZDateTime(warsaw, 2026, 3, 29, 9);
        final next = CalendarNotificationService.nextSuggestionTimeAt(
          location: warsaw,
          now: now,
          skipToday: true,
        );

        expect((next.year, next.month, next.day, next.hour), (2026, 3, 30, 10));
        expect(next.timeZoneOffset, const Duration(hours: 2));
      },
    );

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
