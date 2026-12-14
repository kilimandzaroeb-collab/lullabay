import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lullabay/data/models/calendar_event.dart';
import 'package:lullabay/data/repositories/calendar_event_repository.dart';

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
}
