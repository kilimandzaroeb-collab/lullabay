import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:lullabay/core/providers/calendar_providers.dart';
import 'package:lullabay/core/providers/profile_providers.dart';
import 'package:lullabay/data/models/daily_suggestion_settings.dart';
import 'package:lullabay/data/models/user_profile.dart';
import 'package:lullabay/data/repositories/daily_suggestion_settings_repository.dart';

final dailySuggestionSettingsRepositoryProvider =
    Provider<DailySuggestionSettingsRepository>(
  (ref) => DailySuggestionSettingsRepository(),
);

final dailySuggestionSettingsProvider =
    AsyncNotifierProvider<DailySuggestionSettingsNotifier, DailySuggestionSettings>(
  DailySuggestionSettingsNotifier.new,
);

class DailySuggestionSettingsNotifier
    extends AsyncNotifier<DailySuggestionSettings> {
  Future<void> _mutationQueue = Future<void>.value();

  @override
  Future<DailySuggestionSettings> build() async {
    final repository = ref.watch(dailySuggestionSettingsRepositoryProvider);
    final notificationService = ref.read(calendarNotificationServiceProvider);

    UserProfile? profile;
    var profileLoaded = true;
    try {
      // Wait for the local profile before restoring scheduled notifications.
      // If the profile cannot be read, fail closed and keep stage-based pushes off.
      profile = await ref.watch(userProfileProvider.future);
    } catch (_) {
      profileLoaded = false;
    }

    final storedSettings = await repository.load();
    final shouldDisableNotifications = !profileLoaded ||
        profile == null ||
        profile.status.pausesPregnancyContent;
    final settings = shouldDisableNotifications
        ? storedSettings.withNotificationsEnabled(false)
        : storedSettings;

    if (settings.notificationsEnabled != storedSettings.notificationsEnabled) {
      try {
        await repository.save(settings);
      } catch (_) {
        // Keep the in-memory state safe. The next startup retries cancellation
        // because the persisted profile still carries the paused status.
      }
    }

    // Restore/cancel scheduled reminders from persisted preferences on startup.
    // Synchronization never asks for permission; only the explicit enable action does.
    try {
      await notificationService.synchronizeDailySuggestionNotifications(
            frequency: settings.frequency,
            enabled: settings.notificationsEnabled,
            skipToday: settings.dismissedOnDate ==
                DailySuggestionSettings.dateKey(DateTime.now()),
          );
    } catch (_) {
      // Settings and the offline card remain available if platform APIs fail.
    }
    return settings;
  }

  Future<void> setFrequency(DailySuggestionFrequency frequency) async {
    await _queueUpdate((current) => current.withFrequency(frequency));
    final updated = state.asData?.value;
    if (updated != null) await _synchronize(updated);
  }

  Future<void> toggleMutedTopic(String moduleId) {
    return _queueUpdate((current) => current.toggleMutedTopic(moduleId));
  }

  Future<void> dismissToday({DateTime? date}) async {
    final dismissedAt = date ?? DateTime.now();
    await _queueUpdate((current) => current.dismissToday(dismissedAt));
    final updated = state.asData?.value;
    if (updated != null) {
      await _synchronize(updated, skipToday: true);
    }
  }

  Future<void> dismissWeeklyDigest({DateTime? date}) {
    final dismissedAt = date ?? DateTime.now();
    return _queueUpdate(
      (current) => current.dismissWeeklyDigest(dismissedAt),
    );
  }

  Future<bool> enableNotifications() async {
    final current = state.asData?.value ?? await future;
    if (current.frequency ==
        DailySuggestionFrequency.importantRemindersOnly) {
      return false;
    }
    UserProfile? profile;
    try {
      profile = await ref.read(userProfileProvider.future);
    } catch (_) {
      return false;
    }
    if (profile == null || profile.status.pausesPregnancyContent) return false;

    final service = ref.read(calendarNotificationServiceProvider);
    if (!await service.requestPermission()) return false;

    await _queueUpdate((settings) => settings.withNotificationsEnabled(true));
    final updated = state.asData?.value;
    if (updated == null) return false;
    try {
      await _synchronize(updated);
      return true;
    } catch (_) {
      await _queueUpdate((settings) => settings.withNotificationsEnabled(false));
      return false;
    }
  }

  Future<void> disableNotifications() async {
    await _queueUpdate((current) => current.withNotificationsEnabled(false));
    final updated = state.asData?.value;
    if (updated != null) await _synchronize(updated);
  }

  Future<void> _synchronize(
    DailySuggestionSettings settings, {
    bool skipToday = false,
  }) {
    return ref
        .read(calendarNotificationServiceProvider)
        .synchronizeDailySuggestionNotifications(
          frequency: settings.frequency,
          enabled: settings.notificationsEnabled,
          skipToday: skipToday ||
              settings.dismissedOnDate ==
                  DailySuggestionSettings.dateKey(DateTime.now()),
        );
  }

  Future<void> _queueUpdate(
    DailySuggestionSettings Function(DailySuggestionSettings current) update,
  ) {
    final operation = _mutationQueue.then((_) async {
      final current = state.asData?.value ?? await future;
      final updated = update(current);
      state = AsyncData(updated);
      try {
        await ref.read(dailySuggestionSettingsRepositoryProvider).save(updated);
      } catch (_) {
        state = AsyncData(current);
        rethrow;
      }
    });
    _mutationQueue = operation.catchError((Object _) {});
    return operation;
  }
}
