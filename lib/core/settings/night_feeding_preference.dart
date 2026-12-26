import 'dart:convert';

/// Device-local schedule for the optional night-feeding presentation mode.
///
/// The schedule is evaluated against the device's local wall clock. It changes
/// presentation only; it does not start a feeding entry or trigger audio or
/// notifications.
class NightFeedingPreference {
  static const int defaultStartMinute = 23 * 60;
  static const int defaultEndMinute = 6 * 60;
  static const int minutesPerDay = 24 * 60;
  static const int storageVersion = 1;

  final bool scheduleEnabled;
  final int startMinute;
  final int endMinute;

  const NightFeedingPreference({
    this.scheduleEnabled = false,
    this.startMinute = defaultStartMinute,
    this.endMinute = defaultEndMinute,
  });

  bool get isValid =>
      startMinute >= 0 &&
      startMinute < minutesPerDay &&
      endMinute >= 0 &&
      endMinute < minutesPerDay &&
      startMinute != endMinute;

  NightFeedingPreference copyWith({
    bool? scheduleEnabled,
    int? startMinute,
    int? endMinute,
  }) => NightFeedingPreference(
    scheduleEnabled: scheduleEnabled ?? this.scheduleEnabled,
    startMinute: startMinute ?? this.startMinute,
    endMinute: endMinute ?? this.endMinute,
  );

  /// Returns true when [dateTime] falls within the local wall-clock interval.
  ///
  /// A UTC value is converted to the device's current local zone before its
  /// wall-clock fields are read. For a range crossing midnight, the start is
  /// inclusive and the end is exclusive. Daylight-saving changes are therefore
  /// handled by the platform's local time-zone rules.
  bool isScheduledActiveAt(DateTime dateTime) {
    if (!scheduleEnabled || !isValid) return false;

    final localTime = dateTime.isUtc ? dateTime.toLocal() : dateTime;
    final minuteOfDay = localTime.hour * 60 + localTime.minute;
    if (startMinute < endMinute) {
      return minuteOfDay >= startMinute && minuteOfDay < endMinute;
    }
    return minuteOfDay >= startMinute || minuteOfDay < endMinute;
  }

  String toStorage() => jsonEncode({
    'version': storageVersion,
    'scheduleEnabled': scheduleEnabled,
    'startMinute': startMinute,
    'endMinute': endMinute,
  });

  static NightFeedingPreference fromStorage(String? value) {
    if (value == null || value.isEmpty) return const NightFeedingPreference();

    try {
      final decoded = jsonDecode(value);
      if (decoded is! Map<String, dynamic> ||
          decoded['version'] != storageVersion ||
          decoded['scheduleEnabled'] is! bool ||
          decoded['startMinute'] is! int ||
          decoded['endMinute'] is! int) {
        return const NightFeedingPreference();
      }

      final preference = NightFeedingPreference(
        scheduleEnabled: decoded['scheduleEnabled'] as bool,
        startMinute: decoded['startMinute'] as int,
        endMinute: decoded['endMinute'] as int,
      );
      return preference.isValid ? preference : const NightFeedingPreference();
    } on FormatException {
      return const NightFeedingPreference();
    }
  }

  @override
  bool operator ==(Object other) =>
      other is NightFeedingPreference &&
      other.scheduleEnabled == scheduleEnabled &&
      other.startMinute == startMinute &&
      other.endMinute == endMinute;

  @override
  int get hashCode => Object.hash(scheduleEnabled, startMinute, endMinute);
}

enum NightFeedingManualOverride {
  automatic,
  forceOn,
  forceOff;

  String get shortLabel => switch (this) {
    NightFeedingManualOverride.automatic => 'Auto',
    NightFeedingManualOverride.forceOn => 'Włącz',
    NightFeedingManualOverride.forceOff => 'Wyłącz',
  };

  String get label => switch (this) {
    NightFeedingManualOverride.automatic => 'Według harmonogramu',
    NightFeedingManualOverride.forceOn => 'Włącz ręcznie',
    NightFeedingManualOverride.forceOff => 'Wyłącz ręcznie',
  };
}

/// Runtime state keeps manual overrides in memory only. They reset when the
/// process starts again, while the local schedule itself is persisted.
class NightFeedingModeState {
  final NightFeedingPreference preference;
  final NightFeedingManualOverride manualOverride;

  const NightFeedingModeState({
    required this.preference,
    this.manualOverride = NightFeedingManualOverride.automatic,
  });

  NightFeedingModeState copyWith({
    NightFeedingPreference? preference,
    NightFeedingManualOverride? manualOverride,
  }) => NightFeedingModeState(
    preference: preference ?? this.preference,
    manualOverride: manualOverride ?? this.manualOverride,
  );

  bool isActiveAt(DateTime localTime) => switch (manualOverride) {
    NightFeedingManualOverride.forceOn => true,
    NightFeedingManualOverride.forceOff => false,
    NightFeedingManualOverride.automatic => preference.isScheduledActiveAt(
      localTime,
    ),
  };
}

String formatLocalMinute(int minuteOfDay) {
  if (minuteOfDay < 0 || minuteOfDay >= NightFeedingPreference.minutesPerDay) {
    return '--:--';
  }
  final hour = (minuteOfDay ~/ 60).toString().padLeft(2, '0');
  final minute = (minuteOfDay % 60).toString().padLeft(2, '0');
  return '$hour:$minute';
}
