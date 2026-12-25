import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lullabay/core/providers/calendar_providers.dart';
import 'package:lullabay/core/providers/daily_suggestion_provider.dart';
import 'package:lullabay/core/providers/profile_providers.dart';
import 'package:lullabay/data/models/daily_suggestion_settings.dart';
import 'package:lullabay/data/models/user_profile.dart';
import 'package:lullabay/data/repositories/daily_suggestion_settings_repository.dart';
import 'package:lullabay/data/repositories/user_profile_repository.dart';
import 'package:lullabay/data/services/calendar_notification_service.dart';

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
  bool permissionRequested = false;

  @override
  Future<void> synchronizeDailySuggestionNotifications({
    required DailySuggestionFrequency frequency,
    required bool enabled,
    bool skipToday = false,
  }) async {
    synchronizedEnabledValues.add(enabled);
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
    required _MemoryProfileRepository profileRepository,
    required _RecordingNotificationService notificationService,
  }) {
    return ProviderContainer(
      overrides: [
        dailySuggestionSettingsRepositoryProvider
            .overrideWith((ref) => settingsRepository),
        userProfileRepositoryProvider.overrideWith((ref) => profileRepository),
        calendarNotificationServiceProvider
            .overrideWith((ref) => notificationService),
      ],
    );
  }

  test('pauza trwale wyłącza zaplanowane powiadomienia i blokuje ponowne włączenie',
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
      profileRepository: profileRepository,
      notificationService: notificationService,
    );
    addTearDown(container.dispose);

    final settings = await container.read(dailySuggestionSettingsProvider.future);

    expect(settings.notificationsEnabled, isFalse);
    expect(settingsRepository.settings.notificationsEnabled, isFalse);
    expect(notificationService.synchronizedEnabledValues.last, isFalse);

    final enabled = await container
        .read(dailySuggestionSettingsProvider.notifier)
        .enableNotifications();

    expect(enabled, isFalse);
    expect(notificationService.permissionRequested, isFalse);
  });

  test('przejście z etapu ciąży do pauzy anuluje zaplanowane podpowiedzi',
      () async {
    final settingsRepository = _MemorySettingsRepository(
      DailySuggestionSettings.defaults.withNotificationsEnabled(true),
    );
    final profileRepository = _MemoryProfileRepository(pregnancyProfile);
    final notificationService = _RecordingNotificationService();
    final container = createContainer(
      settingsRepository: settingsRepository,
      profileRepository: profileRepository,
      notificationService: notificationService,
    );
    addTearDown(container.dispose);

    final initialSettings =
        await container.read(dailySuggestionSettingsProvider.future);
    expect(initialSettings.notificationsEnabled, isTrue);
    expect(notificationService.synchronizedEnabledValues.last, isTrue);

    final cancelled = Completer<void>();
    final subscription = container.listen<AsyncValue<DailySuggestionSettings>>(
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

    await container.read(userProfileProvider.notifier).save(
          pregnancyProfile.copyWith(
            status: ProfileStatus.paused,
            updatedAt: DateTime(2026, 12, 13),
          ),
        );
    await cancelled.future.timeout(const Duration(seconds: 2));

    expect(settingsRepository.settings.notificationsEnabled, isFalse);
    expect(notificationService.synchronizedEnabledValues.last, isFalse);
    expect(notificationService.permissionRequested, isFalse);
  });
}
