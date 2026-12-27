import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:lullabay/core/providers/calendar_providers.dart';
import 'package:lullabay/core/providers/profile_providers.dart';
import 'package:lullabay/data/models/daily_suggestion_settings.dart';
import 'package:lullabay/data/models/user_profile.dart';
import 'package:lullabay/data/repositories/daily_suggestion_notification_open_repository.dart';
import 'package:lullabay/data/repositories/daily_suggestion_settings_repository.dart';
import 'package:lullabay/domain/use_cases/daily_suggestion_open_time_adapter.dart';

final dailySuggestionNotificationOpenRepositoryProvider =
    Provider<DailySuggestionNotificationOpenRepository>(
      (ref) => DailySuggestionNotificationOpenRepository(),
    );

final dailySuggestionRecentOpenCountProvider = FutureProvider<int>((ref) async {
  final timestamps = await ref
      .watch(dailySuggestionNotificationOpenRepositoryProvider)
      .loadRecentOpenTimestamps();
  return timestamps.length;
});

final dailySuggestionEffectiveTimeMinutesProvider = FutureProvider<int>((
  ref,
) async {
  final settings = await ref.watch(dailySuggestionSettingsProvider.future);
  if (!settings.notificationsEnabled || !settings.adaptiveTimeEnabled) {
    return DailySuggestionOpenTimeAdapter.defaultTimeMinutes;
  }
  try {
    final timestamps = await ref
        .watch(dailySuggestionNotificationOpenRepositoryProvider)
        .loadRecentOpenTimestamps();
    return DailySuggestionOpenTimeAdapter.typicalTimeMinutes(
          timestamps,
          now: DateTime.now(),
        ) ??
        DailySuggestionOpenTimeAdapter.defaultTimeMinutes;
  } catch (_) {
    return DailySuggestionOpenTimeAdapter.defaultTimeMinutes;
  }
});

final dailySuggestionSettingsRepositoryProvider =
    Provider<DailySuggestionSettingsRepository>(
      (ref) => DailySuggestionSettingsRepository(),
    );

final dailySuggestionSettingsProvider =
    AsyncNotifierProvider<
      DailySuggestionSettingsNotifier,
      DailySuggestionSettings
    >(DailySuggestionSettingsNotifier.new);

class DailySuggestionSettingsNotifier
    extends AsyncNotifier<DailySuggestionSettings> {
  Future<void> _mutationQueue = Future<void>.value();
  bool _pendingNotificationOpen = false;

  @override
  Future<DailySuggestionSettings> build() async {
    final repository = ref.watch(dailySuggestionSettingsRepositoryProvider);
    final notificationService = ref.read(calendarNotificationServiceProvider);
    notificationService.setDailySuggestionNotificationOpenedHandler(() async {
      await ref
          .read(dailySuggestionSettingsProvider.notifier)
          .handleDailySuggestionNotificationOpened();
    });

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
    final shouldDisableNotifications =
        !profileLoaded ||
        profile == null ||
        profile.status.pausesPregnancyContent;
    var settings = shouldDisableNotifications
        ? storedSettings.withNotificationsEnabled(false)
        : storedSettings;

    if (settings.notificationsEnabled != storedSettings.notificationsEnabled ||
        settings.adaptiveTimeEnabled != storedSettings.adaptiveTimeEnabled) {
      try {
        await repository.save(settings);
      } catch (_) {
        // Keep the in-memory state safe. The next startup retries cancellation
        // because the persisted profile still carries the paused status.
      }
    }

    var launchedFromSuggestion = false;
    try {
      launchedFromSuggestion = await notificationService
          .consumeDailySuggestionNotificationLaunch();
    } catch (_) {
      // Notification launch details are optional; the dashboard still opens.
    }
    final openedWhileBuilding = _pendingNotificationOpen;
    _pendingNotificationOpen = false;
    if ((launchedFromSuggestion || openedWhileBuilding) &&
        settings.notificationsEnabled &&
        !settings.localDutyModeActive &&
        settings.adaptiveTimeEnabled) {
      try {
        await ref
            .read(dailySuggestionNotificationOpenRepositoryProvider)
            .recordOpen();
        ref.invalidate(dailySuggestionRecentOpenCountProvider);
        ref.invalidate(dailySuggestionEffectiveTimeMinutesProvider);
      } catch (_) {
        // A failed local write must not block the app or its offline card.
      }
    }

    // Restore/cancel scheduled reminders from persisted preferences on startup.
    // Synchronization never asks for permission; only the explicit enable action does.
    try {
      await _synchronize(settings);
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
    return _queueUpdate((current) => current.dismissWeeklyDigest(dismissedAt));
  }

  Future<bool> enableNotifications() async {
    final current = state.asData?.value ?? await future;
    if (current.frequency == DailySuggestionFrequency.importantRemindersOnly ||
        current.localDutyModeActive) {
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
      await _queueUpdate(
        (settings) => settings.withNotificationsEnabled(false),
      );
      return false;
    }
  }

  Future<void> disableNotifications() async {
    await _queueUpdate((current) => current.withNotificationsEnabled(false));
    final updated = state.asData?.value;
    if (updated != null) await _synchronize(updated);
  }

  /// Pauses only optional daily-suggestion notifications on this device.
  /// Calendar and time-capsule reminders are not part of this schedule.
  Future<bool> setLocalDutyModeActive(bool active) async {
    final current = state.asData?.value ?? await future;
    if (current.localDutyModeActive == active) return true;
    if (active &&
        (!current.notificationsEnabled ||
            current.frequency ==
                DailySuggestionFrequency.importantRemindersOnly)) {
      return false;
    }

    if (active) {
      // Cancel first so a failed cancellation does not persist a false promise.
      await ref
          .read(calendarNotificationServiceProvider)
          .synchronizeDailySuggestionNotifications(
            frequency: current.frequency,
            enabled: false,
          );
      try {
        await _queueUpdate(
          (settings) => settings.withLocalDutyModeActive(true),
        );
      } catch (_) {
        try {
          await _synchronize(current);
        } catch (_) {
          // Report the original local persistence failure; next startup retries.
        }
        rethrow;
      }
      return true;
    }

    await _queueUpdate((settings) => settings.withLocalDutyModeActive(false));
    final updated = state.asData?.value;
    if (updated == null) return false;
    try {
      await _synchronize(updated);
      return true;
    } catch (_) {
      // Keep the local duty setting active unless restoring the base schedule
      // succeeds; do not imply that card notifications have resumed.
      try {
        await _queueUpdate(
          (settings) => settings.withLocalDutyModeActive(true),
        );
        final reverted = state.asData?.value;
        if (reverted != null) await _synchronize(reverted);
      } catch (_) {
        // A later startup retries synchronization from the persisted setting.
      }
      rethrow;
    }
  }

  /// Enables local time adaptation only while optional card notifications are on.
  Future<bool> setAdaptiveTimeEnabled(bool enabled) async {
    final current = state.asData?.value ?? await future;
    if (enabled &&
        (!current.notificationsEnabled ||
            current.frequency ==
                DailySuggestionFrequency.importantRemindersOnly)) {
      return false;
    }

    await _queueUpdate((settings) => settings.withAdaptiveTimeEnabled(enabled));
    final updated = state.asData?.value;
    if (updated == null) return false;

    try {
      await _synchronize(updated);
      return true;
    } catch (_) {
      if (!enabled) rethrow;
      try {
        await _queueUpdate(
          (settings) => settings.withAdaptiveTimeEnabled(false),
        );
        final reverted = state.asData?.value;
        if (reverted != null) await _synchronize(reverted);
      } catch (_) {
        // The preference remains fail-closed if restoring the default schedule fails.
      }
      return false;
    }
  }

  /// Deletes only B13's local timestamps. The next schedule falls back to 10:00.
  Future<void> resetAdaptiveTimeHistory() async {
    await ref.read(dailySuggestionNotificationOpenRepositoryProvider).clear();
    ref.invalidate(dailySuggestionRecentOpenCountProvider);
    ref.invalidate(dailySuggestionEffectiveTimeMinutesProvider);
    final settings = state.asData?.value ?? await future;
    await _synchronize(settings);
  }

  /// Called only by the notification service after an explicit tap response.
  Future<void> handleDailySuggestionNotificationOpened({
    DateTime? openedAt,
  }) async {
    final current = state.asData?.value;
    if (current == null) {
      // The app may still be restoring providers after a cold notification launch.
      _pendingNotificationOpen = true;
      return;
    }
    if (!current.notificationsEnabled ||
        current.localDutyModeActive ||
        !current.adaptiveTimeEnabled) {
      return;
    }

    try {
      await ref
          .read(dailySuggestionNotificationOpenRepositoryProvider)
          .recordOpen(openedAt: openedAt);
    } catch (_) {
      return;
    }
    ref.invalidate(dailySuggestionRecentOpenCountProvider);
    ref.invalidate(dailySuggestionEffectiveTimeMinutesProvider);

    final latest = state.asData?.value;
    if (latest == null) return;
    try {
      await _synchronize(latest);
    } catch (_) {
      // A scheduling error must not interrupt navigation from the notification.
    }
  }

  Future<void> _synchronize(
    DailySuggestionSettings settings, {
    bool skipToday = false,
  }) async {
    final now = DateTime.now();
    var notificationTimeMinutes =
        DailySuggestionOpenTimeAdapter.defaultTimeMinutes;
    final cardNotificationsEnabled =
        settings.notificationsEnabled && !settings.localDutyModeActive;
    try {
      final timestamps = await ref
          .read(dailySuggestionNotificationOpenRepositoryProvider)
          .loadRecentOpenTimestamps(now: now);
      if (cardNotificationsEnabled && settings.adaptiveTimeEnabled) {
        notificationTimeMinutes =
            DailySuggestionOpenTimeAdapter.typicalTimeMinutes(
              timestamps,
              now: now,
            ) ??
            DailySuggestionOpenTimeAdapter.defaultTimeMinutes;
      }
    } catch (_) {
      // Fail closed to the fixed local 10:00 time if history cannot be read.
    }

    await ref
        .read(calendarNotificationServiceProvider)
        .synchronizeDailySuggestionNotifications(
          frequency: settings.frequency,
          enabled: cardNotificationsEnabled,
          notificationTimeMinutes: notificationTimeMinutes,
          skipToday:
              skipToday ||
              settings.dismissedOnDate == DailySuggestionSettings.dateKey(now),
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
