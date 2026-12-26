import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lullabay/data/models/daily_suggestion_settings.dart';
import 'package:lullabay/data/repositories/daily_suggestion_settings_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('karta codzienna nie tworzy zaległości po pominięciu', () {
    final monday = DateTime(2026, 12, 14);
    final settings = DailySuggestionSettings.defaults.dismissToday(monday);

    expect(settings.shouldShowCardOn(monday), isFalse);
    expect(
      settings.shouldShowCardOn(monday.add(const Duration(days: 1))),
      isTrue,
    );
  });

  test('kilka razy w tygodniu oznacza poniedziałek, środę i piątek', () {
    final settings = DailySuggestionSettings.defaults.withFrequency(
      DailySuggestionFrequency.fewTimesPerWeek,
    );

    expect(settings.shouldShowCardOn(DateTime(2026, 12, 14)), isTrue);
    expect(settings.shouldShowCardOn(DateTime(2026, 12, 16)), isTrue);
    expect(settings.shouldShowCardOn(DateTime(2026, 12, 18)), isTrue);
    expect(settings.shouldShowCardOn(DateTime(2026, 12, 15)), isFalse);
  });

  test(
    'tylko ważne przypomnienia ukrywa kartę i wyłącza jej powiadomienie',
    () {
      final settings = DailySuggestionSettings.defaults
          .withNotificationsEnabled(true)
          .withFrequency(DailySuggestionFrequency.importantRemindersOnly);

      expect(settings.shouldShowCardOn(DateTime(2026, 12, 14)), isFalse);
      expect(
        settings.shouldShowWeeklyDigestOn(DateTime(2026, 12, 14)),
        isFalse,
      );
      expect(settings.notificationsEnabled, isFalse);
    },
  );

  test(
    'wyciszone tematy i pominięcie tygodnia są zapisywane lokalnie',
    () async {
      final repository = DailySuggestionSettingsRepository();
      final monday = DateTime(2026, 12, 14);
      final settings = DailySuggestionSettings.defaults
          .toggleMutedTopic('sleep')
          .dismissWeeklyDigest(monday);

      await repository.save(settings);
      final restored = await repository.load();

      expect(restored.mutedTopicIds, {'sleep'});
      expect(restored.shouldShowWeeklyDigestOn(monday), isFalse);
      expect(
        restored.shouldShowWeeklyDigestOn(monday.add(const Duration(days: 7))),
        isTrue,
      );
    },
  );

  test(
    'adaptacja pory wymaga osobnej zgody i wyłącza się z powiadomieniami',
    () async {
      final optedIn = DailySuggestionSettings.defaults
          .withNotificationsEnabled(true)
          .withAdaptiveTimeEnabled(true);
      final repository = DailySuggestionSettingsRepository();

      await repository.save(optedIn);
      final restored = await repository.load();

      expect(restored.notificationsEnabled, isTrue);
      expect(restored.adaptiveTimeEnabled, isTrue);
      expect(
        restored.withAdaptiveTimeEnabled(false).adaptiveTimeEnabled,
        isFalse,
      );
      expect(
        restored.withNotificationsEnabled(false).adaptiveTimeEnabled,
        isFalse,
      );
      expect(
        restored
            .withFrequency(DailySuggestionFrequency.importantRemindersOnly)
            .adaptiveTimeEnabled,
        isFalse,
      );
    },
  );

  test(
    'stare ustawienia bez flagi adaptacji pozostają domyślnie wyłączone',
    () {
      final restored = DailySuggestionSettings.fromJson({
        'frequency': 'daily',
        'notificationsEnabled': true,
      });

      expect(restored.notificationsEnabled, isTrue);
      expect(restored.adaptiveTimeEnabled, isFalse);
    },
  );
}
