import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lullabay/data/repositories/daily_suggestion_notification_open_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('zapisuje wyłącznie znaczniki czasu jawnych otwarć', () async {
    final repository = DailySuggestionNotificationOpenRepository();
    final openedAt = DateTime(2026, 12, 12, 9, 15, 30, 123);

    final saved = await repository.recordOpen(openedAt: openedAt);
    final preferences = await SharedPreferences.getInstance();

    expect(saved, [openedAt]);
    expect(
      preferences.getStringList(
        DailySuggestionNotificationOpenRepository.storageKey,
      ),
      [openedAt.millisecondsSinceEpoch.toString()],
    );
    expect(preferences.getKeys(), {
      DailySuggestionNotificationOpenRepository.storageKey,
    });
  });

  test(
    'przy odczycie usuwa wpisy starsze niż 30 dni, przyszłe i błędne',
    () async {
      final now = DateTime(2026, 12, 12, 12);
      final cutoff = now.subtract(const Duration(days: 30));
      SharedPreferences.setMockInitialValues({
        DailySuggestionNotificationOpenRepository.storageKey: [
          cutoff.millisecondsSinceEpoch.toString(),
          now
              .subtract(const Duration(days: 31))
              .millisecondsSinceEpoch
              .toString(),
          now.add(const Duration(minutes: 1)).millisecondsSinceEpoch.toString(),
          'nie-jest-znacznikiem-czasu',
        ],
      });
      final repository = DailySuggestionNotificationOpenRepository();

      final recent = await repository.loadRecentOpenTimestamps(now: now);
      final preferences = await SharedPreferences.getInstance();

      expect(recent, [cutoff]);
      expect(
        preferences.getStringList(
          DailySuggestionNotificationOpenRepository.storageKey,
        ),
        [cutoff.millisecondsSinceEpoch.toString()],
      );
    },
  );

  test('reset usuwa tylko historię otwarć', () async {
    SharedPreferences.setMockInitialValues({
      DailySuggestionNotificationOpenRepository.storageKey: ['123456789'],
      'inne.ustawienie': 'zostaje',
    });
    final repository = DailySuggestionNotificationOpenRepository();

    await repository.clear();
    final preferences = await SharedPreferences.getInstance();

    expect(
      preferences.getStringList(
        DailySuggestionNotificationOpenRepository.storageKey,
      ),
      isNull,
    );
    expect(preferences.getString('inne.ustawienie'), 'zostaje');
  });
}
