import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lullabay/core/providers/calendar_providers.dart';
import 'package:lullabay/core/providers/daily_suggestion_provider.dart';
import 'package:lullabay/core/providers/profile_providers.dart';
import 'package:lullabay/data/models/calendar_event.dart';
import 'package:lullabay/data/models/daily_suggestion_settings.dart';
import 'package:lullabay/data/models/user_profile.dart';
import 'package:lullabay/data/repositories/daily_suggestion_notification_open_repository.dart';
import 'package:lullabay/data/repositories/daily_suggestion_settings_repository.dart';
import 'package:lullabay/data/repositories/user_profile_repository.dart';
import 'package:lullabay/data/services/calendar_notification_service.dart';
import 'package:lullabay/domain/use_cases/daily_suggestion_open_time_adapter.dart';

class _MemorySettingsRepository extends DailySuggestionSettingsRepository {
  DailySuggestionSettings settings;
  final List<DailySuggestionSettings> writes = [];

  _MemorySettingsRepository(this.settings);

  @override
  Future<DailySuggestionSettings> load() async => settings;

  @override
  Future<void> save(DailySuggestionSettings value) async {
    settings = value;
    writes.add(value);
  }
}

class _MemoryOpenHistoryRepository
    extends DailySuggestionNotificationOpenRepository {
  List<DateTime> timestamps;

  _MemoryOpenHistoryRepository([Iterable<DateTime> initial = const []])
    : timestamps = initial.toList();

  @override
  Future<List<DateTime>> loadRecentOpenTimestamps({DateTime? now}) async {
    timestamps = DailySuggestionOpenTimeAdapter.recentOpens(
      timestamps,
      now: now ?? DateTime.now(),
    );
    return List<DateTime>.of(timestamps);
  }

  @override
  Future<List<DateTime>> recordOpen({DateTime? openedAt}) async {
    final timestamp = openedAt ?? DateTime.now();
    timestamps = DailySuggestionOpenTimeAdapter.recentOpens([
      ...timestamps,
      timestamp,
    ], now: timestamp);
    return List<DateTime>.of(timestamps);
  }

  @override
  Future<void> clear() async {
    timestamps.clear();
  }
}

class _MemoryProfileRepository extends UserProfileRepository {
  UserProfile? profile;

  _MemoryProfileRepository(this.profile);

  @override
  Future<UserProfile?> getProfile() async => profile;

  @override
  Future<void> saveProfile(UserProfile value) async {
    profile = value;
  }

  @override
  Future<void> clearProfile() async {
    profile = null;
  }
}

class _RecordingNotificationService extends CalendarNotificationService {
  final List<bool> synchronizedEnabledValues = [];
  final List<int> synchronizedTimes = [];
  int calendarSynchronizations = 0;
  int timeCapsuleSynchronizations = 0;
  bool permissionRequested = false;
  bool launchFromDailySuggestion = false;

  @override
  Future<void> synchronizeDailySuggestionNotifications({
    required DailySuggestionFrequency frequency,
    required bool enabled,
    int notificationTimeMinutes = 10 * 60,
    bool skipToday = false,
  }) async {
    synchronizedEnabledValues.add(enabled);
    synchronizedTimes.add(notificationTimeMinutes);
  }

  @override
  Future<void> synchronize(List<CalendarEvent> events) async {
    calendarSynchronizations++;
  }

  @override
  Future<bool> synchronizeTimeCapsuleReminder({
    required String letterId,
    required DateTime readAt,
    required bool enabled,
  }) async {
    timeCapsuleSynchronizations++;
    return true;
  }

  @override
  Future<bool> consumeDailySuggestionNotificationLaunch() async {
    final launched = launchFromDailySuggestion;
    launchFromDailySuggestion = false;
    return launched;
  }

  @override
  Future<bool> requestPermission() async {
    permissionRequested = true;
    return true;
  }
}

void main() {
  final pregnancyProfile = UserProfile(
    status: ProfileStatus.pregnancy,
    role: ProfileRole.pregnantPerson,
    dueDate: DateTime(2027, 4, 2),
    updatedAt: DateTime(2026, 12, 12),
  );

  ProviderContainer createContainer({
    required _MemorySettingsRepository settingsRepository,
    required _MemoryOpenHistoryRepository openHistoryRepository,
    required _MemoryProfileRepository profileRepository,
    required _RecordingNotificationService notificationService,
  }) {
    return ProviderContainer(
      overrides: [
        dailySuggestionSettingsRepositoryProvider.overrideWith(
          (ref) => settingsRepository,
        ),
        dailySuggestionNotificationOpenRepositoryProvider.overrideWith(
          (ref) => openHistoryRepository,
        ),
        userProfileRepositoryProvider.overrideWith((ref) => profileRepository),
        calendarNotificationServiceProvider.overrideWith(
          (ref) => notificationService,
        ),
      ],
    );
  }

  test(
    'pauza trwale wyłącza zaplanowane powiadomienia i blokuje ponowne włączenie',
    () async {
      final settingsRepository = _MemorySettingsRepository(
        DailySuggestionSettings.defaults.withNotificationsEnabled(true),
      );
      final profileRepository = _MemoryProfileRepository(
        pregnancyProfile.copyWith(status: ProfileStatus.paused),
      );
      final notificationService = _RecordingNotificationService();
      final container = createContainer(
        settingsRepository: settingsRepository,
        openHistoryRepository: _MemoryOpenHistoryRepository(),
        profileRepository: profileRepository,
        notificationService: notificationService,
      );
      addTearDown(container.dispose);

      final settings = await container.read(
        dailySuggestionSettingsProvider.future,
      );

      expect(settings.notificationsEnabled, isFalse);
      expect(settingsRepository.settings.notificationsEnabled, isFalse);
      expect(notificationService.synchronizedEnabledValues.last, isFalse);

      final enabled = await container
          .read(dailySuggestionSettingsProvider.notifier)
          .enableNotifications();

      expect(enabled, isFalse);
      expect(notificationService.permissionRequested, isFalse);
    },
  );

  test(
    'tryb dyżuru wstrzymuje tylko karty i po wyłączeniu przywraca zgodę',
    () async {
      final settingsRepository = _MemorySettingsRepository(
        DailySuggestionSettings.defaults
            .withNotificationsEnabled(true)
            .withAdaptiveTimeEnabled(true),
      );
      final notificationService = _RecordingNotificationService();
      final container = createContainer(
        settingsRepository: settingsRepository,
        openHistoryRepository: _MemoryOpenHistoryRepository(),
        profileRepository: _MemoryProfileRepository(pregnancyProfile),
        notificationService: notificationService,
      );
      addTearDown(container.dispose);

      await container.read(dailySuggestionSettingsProvider.future);
      final notifier = container.read(dailySuggestionSettingsProvider.notifier);

      expect(await notifier.setLocalDutyModeActive(true), isTrue);
      final active = container
          .read(dailySuggestionSettingsProvider)
          .requireValue;
      expect(active.localDutyModeActive, isTrue);
      expect(active.notificationsEnabled, isTrue);
      expect(active.adaptiveTimeEnabled, isTrue);
      expect(settingsRepository.settings.notificationsEnabled, isTrue);
      expect(notificationService.synchronizedEnabledValues.last, isFalse);

      expect(await notifier.enableNotifications(), isFalse);
      expect(notificationService.permissionRequested, isFalse);

      expect(await notifier.setLocalDutyModeActive(false), isTrue);
      final resumed = container
          .read(dailySuggestionSettingsProvider)
          .requireValue;
      expect(resumed.localDutyModeActive, isFalse);
      expect(resumed.notificationsEnabled, isTrue);
      expect(resumed.adaptiveTimeEnabled, isTrue);
      expect(notificationService.synchronizedEnabledValues, [
        true,
        false,
        true,
      ]);
      expect(notificationService.calendarSynchronizations, 0);
      expect(notificationService.timeCapsuleSynchronizations, 0);
    },
  );

  test(
    'przy starcie odtwarza pauzę lokalną bez kasowania preferencji',
    () async {
      final settingsRepository = _MemorySettingsRepository(
        DailySuggestionSettings.defaults
            .withNotificationsEnabled(true)
            .withAdaptiveTimeEnabled(true)
            .withLocalDutyModeActive(true),
      );
      final notificationService = _RecordingNotificationService();
      final container = createContainer(
        settingsRepository: settingsRepository,
        openHistoryRepository: _MemoryOpenHistoryRepository(),
        profileRepository: _MemoryProfileRepository(pregnancyProfile),
        notificationService: notificationService,
      );
      addTearDown(container.dispose);

      final restored = await container.read(
        dailySuggestionSettingsProvider.future,
      );

      expect(restored.localDutyModeActive, isTrue);
      expect(restored.notificationsEnabled, isTrue);
      expect(restored.adaptiveTimeEnabled, isTrue);
      expect(notificationService.synchronizedEnabledValues.last, isFalse);
      expect(notificationService.calendarSynchronizations, 0);
      expect(notificationService.timeCapsuleSynchronizations, 0);
    },
  );

  test(
    'przejście z etapu ciąży do pauzy anuluje zaplanowane podpowiedzi',
    () async {
      final settingsRepository = _MemorySettingsRepository(
        DailySuggestionSettings.defaults.withNotificationsEnabled(true),
      );
      final profileRepository = _MemoryProfileRepository(pregnancyProfile);
      final notificationService = _RecordingNotificationService();
      final container = createContainer(
        settingsRepository: settingsRepository,
        openHistoryRepository: _MemoryOpenHistoryRepository(),
        profileRepository: profileRepository,
        notificationService: notificationService,
      );
      addTearDown(container.dispose);

      final initialSettings = await container.read(
        dailySuggestionSettingsProvider.future,
      );
      expect(initialSettings.notificationsEnabled, isTrue);
      expect(notificationService.synchronizedEnabledValues.last, isTrue);

      final cancelled = Completer<void>();
      final subscription = container
          .listen<AsyncValue<DailySuggestionSettings>>(
            dailySuggestionSettingsProvider,
            (previous, next) {
              if (next.asData?.value.notificationsEnabled == false &&
                  notificationService.synchronizedEnabledValues.isNotEmpty &&
                  notificationService.synchronizedEnabledValues.last == false &&
                  !cancelled.isCompleted) {
                cancelled.complete();
              }
            },
          );
      addTearDown(subscription.close);

      await container
          .read(userProfileProvider.notifier)
          .save(
            pregnancyProfile.copyWith(
              status: ProfileStatus.paused,
              updatedAt: DateTime(2026, 12, 13),
            ),
          );
      await cancelled.future.timeout(const Duration(seconds: 2));

      expect(settingsRepository.settings.notificationsEnabled, isFalse);
      expect(notificationService.synchronizedEnabledValues.last, isFalse);
      expect(notificationService.permissionRequested, isFalse);
    },
  );

  test('trzy jawne otwarcia dopasowują porę według lokalnej mediany', () async {
    final now = DateTime.now();
    final openHistory = _MemoryOpenHistoryRepository([
      DateTime(now.year, now.month, now.day - 3, 8, 50),
      DateTime(now.year, now.month, now.day - 2, 9),
    ]);
    final settingsRepository = _MemorySettingsRepository(
      DailySuggestionSettings.defaults
          .withNotificationsEnabled(true)
          .withAdaptiveTimeEnabled(true),
    );
    final notificationService = _RecordingNotificationService();
    final container = createContainer(
      settingsRepository: settingsRepository,
      openHistoryRepository: openHistory,
      profileRepository: _MemoryProfileRepository(pregnancyProfile),
      notificationService: notificationService,
    );
    addTearDown(container.dispose);

    await container.read(dailySuggestionSettingsProvider.future);
    expect(notificationService.synchronizedTimes.last, 10 * 60);

    await container
        .read(dailySuggestionSettingsProvider.notifier)
        .handleDailySuggestionNotificationOpened(
          openedAt: DateTime(now.year, now.month, now.day - 1, 9, 10),
        );

    expect(openHistory.timestamps, hasLength(3));
    expect(notificationService.synchronizedTimes.last, 9 * 60);
  });

  test('nie zapisuje otwarć, gdy adaptacja jest wyłączona', () async {
    final openHistory = _MemoryOpenHistoryRepository();
    final notificationService = _RecordingNotificationService();
    final container = createContainer(
      settingsRepository: _MemorySettingsRepository(
        DailySuggestionSettings.defaults.withNotificationsEnabled(true),
      ),
      openHistoryRepository: openHistory,
      profileRepository: _MemoryProfileRepository(pregnancyProfile),
      notificationService: notificationService,
    );
    addTearDown(container.dispose);

    await container.read(dailySuggestionSettingsProvider.future);
    final syncCount = notificationService.synchronizedTimes.length;
    await container
        .read(dailySuggestionSettingsProvider.notifier)
        .handleDailySuggestionNotificationOpened();

    expect(openHistory.timestamps, isEmpty);
    expect(notificationService.synchronizedTimes, hasLength(syncCount));
  });

  test('wyłączenie wraca do 10:00, a reset usuwa wyłącznie historię', () async {
    final now = DateTime.now();
    final openHistory = _MemoryOpenHistoryRepository([
      DateTime(now.year, now.month, now.day - 4, 7),
      DateTime(now.year, now.month, now.day - 3, 7, 10),
      DateTime(now.year, now.month, now.day - 2, 7, 20),
    ]);
    final settingsRepository = _MemorySettingsRepository(
      DailySuggestionSettings.defaults
          .withNotificationsEnabled(true)
          .withAdaptiveTimeEnabled(true),
    );
    final notificationService = _RecordingNotificationService();
    final container = createContainer(
      settingsRepository: settingsRepository,
      openHistoryRepository: openHistory,
      profileRepository: _MemoryProfileRepository(pregnancyProfile),
      notificationService: notificationService,
    );
    addTearDown(container.dispose);
    await container.read(dailySuggestionSettingsProvider.future);

    expect(notificationService.synchronizedTimes.last, 7 * 60 + 10);
    expect(
      await container
          .read(dailySuggestionSettingsProvider.notifier)
          .setAdaptiveTimeEnabled(false),
      isTrue,
    );
    expect(
      container
          .read(dailySuggestionSettingsProvider)
          .asData!
          .value
          .adaptiveTimeEnabled,
      isFalse,
    );
    expect(notificationService.synchronizedTimes.last, 10 * 60);
    expect(openHistory.timestamps, hasLength(3));

    await container
        .read(dailySuggestionSettingsProvider.notifier)
        .resetAdaptiveTimeHistory();
    expect(openHistory.timestamps, isEmpty);
    expect(notificationService.synchronizedTimes.last, 10 * 60);
  });

  test(
    'uruchomienie aplikacji z powiadomienia rejestruje jawne otwarcie',
    () async {
      final now = DateTime.now();
      final openHistory = _MemoryOpenHistoryRepository([
        DateTime(now.year, now.month, now.day - 2, 8, 50),
        DateTime(now.year, now.month, now.day - 1, 9),
      ]);
      final notificationService = _RecordingNotificationService()
        ..launchFromDailySuggestion = true;
      final container = createContainer(
        settingsRepository: _MemorySettingsRepository(
          DailySuggestionSettings.defaults
              .withNotificationsEnabled(true)
              .withAdaptiveTimeEnabled(true),
        ),
        openHistoryRepository: openHistory,
        profileRepository: _MemoryProfileRepository(pregnancyProfile),
        notificationService: notificationService,
      );
      addTearDown(container.dispose);

      await container.read(dailySuggestionSettingsProvider.future);

      expect(openHistory.timestamps, hasLength(3));
      expect(
        notificationService.synchronizedTimes.last,
        DailySuggestionOpenTimeAdapter.typicalTimeMinutes(
              openHistory.timestamps,
              now: DateTime.now(),
            ) ??
            10 * 60,
      );
    },
  );
}
