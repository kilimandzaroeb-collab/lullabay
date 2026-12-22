import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lullabay/data/models/calendar_event.dart';
import 'package:lullabay/data/repositories/calendar_event_repository.dart';

const _calendarKey = 'lullabay_calendar_events_v1';
const _corruptBackupKey = 'lullabay_calendar_events_corrupt_backup_v1';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('wydarzenia są zapisywane i odczytywane offline', () async {
    final repository = CalendarEventRepository();
    final event = CalendarEvent(
      id: 'evt-offline',
      title: 'Wizyta',
      startsAt: DateTime(2027, 4, 2, 11, 15),
      reminderMinutesBefore: 15,
    );

    await repository.saveEvents([event]);
    final events = await repository.getEvents();

    expect(events, hasLength(1));
    expect(events.single.id, event.id);
    expect(events.single.title, event.title);
    expect(events.single.reminderMinutesBefore, 15);
  });

  test('pojedynczy błędny rekord nie ukrywa poprawnych i blokuje nadpisanie',
      () async {
    final valid = CalendarEvent(
      id: 'valid',
      title: 'Poprawne wydarzenie',
      startsAt: DateTime(2027, 4, 2, 11),
    );
    final raw = jsonEncode([
      valid.toJson(),
      {'id': 'broken', 'title': 'Uszkodzone', 'startsAt': 'not-a-date'},
    ]);
    SharedPreferences.setMockInitialValues({_calendarKey: raw});
    final repository = CalendarEventRepository();

    final result = await repository.loadEvents();
    expect(result.events.map((event) => event.id), ['valid']);
    expect(result.invalidRecordCount, 1);
    expect(result.hasCorruptData, isTrue);
    await expectLater(
      repository.saveEvents([valid]),
      throwsA(isA<CalendarDataCorruptionException>()),
    );
    expect(
      (await SharedPreferences.getInstance()).getString(_calendarKey),
      raw,
    );

    await repository.repairEvents(result.events);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString(_corruptBackupKey), raw);
    final repaired = await repository.loadEvents();
    expect(repaired.hasCorruptData, isFalse);
    expect(repaired.events.single.id, 'valid');
  });

  test('nieczytelny dokument nie jest traktowany jak pusty kalendarz',
      () async {
    const raw = '{not json';
    SharedPreferences.setMockInitialValues({_calendarKey: raw});
    final repository = CalendarEventRepository();

    final result = await repository.loadEvents();
    expect(result.events, isEmpty);
    expect(result.documentUnreadable, isTrue);
    expect(result.hasCorruptData, isTrue);
    await expectLater(
      repository.saveEvents(const []),
      throwsA(isA<CalendarDataCorruptionException>()),
    );
  });
}
