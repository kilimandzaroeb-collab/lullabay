import 'dart:convert';

/// Optional local-only settings for the dashboard's gentle night summary.
///
/// Everything is off by default. The time window is editable, and each data
/// category must be opted into separately; no summary is inferred from missing
/// entries.
class NightSummaryPreference {
  static const String storageKey = 'lullabay.night_summary.v1';
  static const int storageVersion = 1;
  static const int minutesPerDay = 24 * 60;
  static const int defaultStartMinute = 20 * 60;
  static const int defaultEndMinute = 8 * 60;

  final bool enabled;
  final int startMinute;
  final int endMinute;
  final bool includeSleep;
  final bool includeFeeding;
  final bool includeDiaper;

  const NightSummaryPreference({
    this.enabled = false,
    this.startMinute = defaultStartMinute,
    this.endMinute = defaultEndMinute,
    this.includeSleep = false,
    this.includeFeeding = false,
    this.includeDiaper = false,
  });

  bool get isValid =>
      startMinute >= 0 &&
      startMinute < minutesPerDay &&
      endMinute >= 0 &&
      endMinute < minutesPerDay &&
      startMinute != endMinute;

  bool get hasAnyCategory => includeSleep || includeFeeding || includeDiaper;

  NightSummaryPreference copyWith({
    bool? enabled,
    int? startMinute,
    int? endMinute,
    bool? includeSleep,
    bool? includeFeeding,
    bool? includeDiaper,
  }) => NightSummaryPreference(
    enabled: enabled ?? this.enabled,
    startMinute: startMinute ?? this.startMinute,
    endMinute: endMinute ?? this.endMinute,
    includeSleep: includeSleep ?? this.includeSleep,
    includeFeeding: includeFeeding ?? this.includeFeeding,
    includeDiaper: includeDiaper ?? this.includeDiaper,
  );

  String toStorage() => jsonEncode({
    'version': storageVersion,
    'enabled': enabled,
    'startMinute': startMinute,
    'endMinute': endMinute,
    'includeSleep': includeSleep,
    'includeFeeding': includeFeeding,
    'includeDiaper': includeDiaper,
  });

  static NightSummaryPreference fromStorage(String? value) {
    if (value == null || value.isEmpty) return const NightSummaryPreference();

    try {
      final decoded = jsonDecode(value);
      if (decoded is! Map<String, dynamic> ||
          decoded['version'] != storageVersion ||
          decoded['enabled'] is! bool ||
          decoded['startMinute'] is! int ||
          decoded['endMinute'] is! int ||
          decoded['includeSleep'] is! bool ||
          decoded['includeFeeding'] is! bool ||
          decoded['includeDiaper'] is! bool) {
        return const NightSummaryPreference();
      }

      final preference = NightSummaryPreference(
        enabled: decoded['enabled'] as bool,
        startMinute: decoded['startMinute'] as int,
        endMinute: decoded['endMinute'] as int,
        includeSleep: decoded['includeSleep'] as bool,
        includeFeeding: decoded['includeFeeding'] as bool,
        includeDiaper: decoded['includeDiaper'] as bool,
      );
      return preference.isValid ? preference : const NightSummaryPreference();
    } on FormatException {
      return const NightSummaryPreference();
    }
  }

  @override
  bool operator ==(Object other) =>
      other is NightSummaryPreference &&
      other.enabled == enabled &&
      other.startMinute == startMinute &&
      other.endMinute == endMinute &&
      other.includeSleep == includeSleep &&
      other.includeFeeding == includeFeeding &&
      other.includeDiaper == includeDiaper;

  @override
  int get hashCode => Object.hash(
    enabled,
    startMinute,
    endMinute,
    includeSleep,
    includeFeeding,
    includeDiaper,
  );
}

String formatNightSummaryMinute(int minuteOfDay) {
  if (minuteOfDay < 0 || minuteOfDay >= NightSummaryPreference.minutesPerDay) {
    return '--:--';
  }
  final hour = (minuteOfDay ~/ 60).toString().padLeft(2, '0');
  final minute = (minuteOfDay % 60).toString().padLeft(2, '0');
  return '$hour:$minute';
}
