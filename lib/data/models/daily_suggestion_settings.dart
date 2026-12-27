/// Częstotliwość wyświetlania karty „Dziś dla Was”.
enum DailySuggestionFrequency { daily, fewTimesPerWeek, importantRemindersOnly }

extension DailySuggestionFrequencyX on DailySuggestionFrequency {
  String get value {
    switch (this) {
      case DailySuggestionFrequency.daily:
        return 'daily';
      case DailySuggestionFrequency.fewTimesPerWeek:
        return 'few_times_per_week';
      case DailySuggestionFrequency.importantRemindersOnly:
        return 'important_reminders_only';
    }
  }

  String get label {
    switch (this) {
      case DailySuggestionFrequency.daily:
        return 'Codziennie';
      case DailySuggestionFrequency.fewTimesPerWeek:
        return 'Kilka razy w tygodniu';
      case DailySuggestionFrequency.importantRemindersOnly:
        return 'Tylko ważne przypomnienia';
    }
  }

  String get description {
    switch (this) {
      case DailySuggestionFrequency.daily:
        return 'Jedna krótka karta dziennie, bez zaległych zadań.';
      case DailySuggestionFrequency.fewTimesPerWeek:
        return 'Karta w poniedziałki, środy i piątki.';
      case DailySuggestionFrequency.importantRemindersOnly:
        return 'Bez kart z podpowiedziami. Zostają Twoje przypomnienia z kalendarza.';
    }
  }
}

DailySuggestionFrequency dailySuggestionFrequencyFromValue(String? value) {
  switch (value) {
    case 'few_times_per_week':
      return DailySuggestionFrequency.fewTimesPerWeek;
    case 'important_reminders_only':
      return DailySuggestionFrequency.importantRemindersOnly;
    case 'daily':
    default:
      return DailySuggestionFrequency.daily;
  }
}

/// Preferencje karty i dobrowolnych powiadomień — przechowywane lokalnie.
class DailySuggestionSettings {
  final DailySuggestionFrequency frequency;
  final Set<String> mutedTopicIds;
  final String? dismissedOnDate;
  final bool notificationsEnabled;
  final bool adaptiveTimeEnabled;
  final String? dismissedDigestWeek;
  final bool localDutyModeActive;

  DailySuggestionSettings({
    this.frequency = DailySuggestionFrequency.daily,
    Iterable<String> mutedTopicIds = const <String>[],
    this.dismissedOnDate,
    bool notificationsEnabled = false,
    bool adaptiveTimeEnabled = false,
    this.dismissedDigestWeek,
    this.localDutyModeActive = false,
  }) : mutedTopicIds = Set<String>.unmodifiable(mutedTopicIds),
       notificationsEnabled =
           notificationsEnabled &&
           frequency != DailySuggestionFrequency.importantRemindersOnly,
       adaptiveTimeEnabled =
           adaptiveTimeEnabled &&
           notificationsEnabled &&
           frequency != DailySuggestionFrequency.importantRemindersOnly;

  static final defaults = DailySuggestionSettings();

  bool isTopicMuted(String moduleId) => mutedTopicIds.contains(moduleId);

  bool shouldShowCardOn(DateTime date) {
    if (frequency == DailySuggestionFrequency.importantRemindersOnly ||
        dismissedOnDate == dateKey(date)) {
      return false;
    }
    if (frequency == DailySuggestionFrequency.daily) return true;
    return date.weekday == DateTime.monday ||
        date.weekday == DateTime.wednesday ||
        date.weekday == DateTime.friday;
  }

  bool shouldShowWeeklyDigestOn(DateTime date) =>
      frequency != DailySuggestionFrequency.importantRemindersOnly &&
      dismissedDigestWeek != weekKey(date);

  DailySuggestionSettings withFrequency(DailySuggestionFrequency value) {
    return DailySuggestionSettings(
      frequency: value,
      mutedTopicIds: mutedTopicIds,
      dismissedOnDate: dismissedOnDate,
      notificationsEnabled:
          value == DailySuggestionFrequency.importantRemindersOnly
          ? false
          : notificationsEnabled,
      adaptiveTimeEnabled:
          value != DailySuggestionFrequency.importantRemindersOnly &&
              notificationsEnabled
          ? adaptiveTimeEnabled
          : false,
      dismissedDigestWeek: dismissedDigestWeek,
      localDutyModeActive: localDutyModeActive,
    );
  }

  DailySuggestionSettings withNotificationsEnabled(bool value) {
    return DailySuggestionSettings(
      frequency: frequency,
      mutedTopicIds: mutedTopicIds,
      dismissedOnDate: dismissedOnDate,
      notificationsEnabled:
          value && frequency != DailySuggestionFrequency.importantRemindersOnly,
      adaptiveTimeEnabled: value && adaptiveTimeEnabled,
      dismissedDigestWeek: dismissedDigestWeek,
      localDutyModeActive: localDutyModeActive,
    );
  }

  DailySuggestionSettings withAdaptiveTimeEnabled(bool value) {
    return DailySuggestionSettings(
      frequency: frequency,
      mutedTopicIds: mutedTopicIds,
      dismissedOnDate: dismissedOnDate,
      notificationsEnabled: notificationsEnabled,
      adaptiveTimeEnabled:
          value &&
          notificationsEnabled &&
          frequency != DailySuggestionFrequency.importantRemindersOnly,
      dismissedDigestWeek: dismissedDigestWeek,
      localDutyModeActive: localDutyModeActive,
    );
  }

  DailySuggestionSettings withLocalDutyModeActive(bool value) {
    return DailySuggestionSettings(
      frequency: frequency,
      mutedTopicIds: mutedTopicIds,
      dismissedOnDate: dismissedOnDate,
      notificationsEnabled: notificationsEnabled,
      adaptiveTimeEnabled: adaptiveTimeEnabled,
      dismissedDigestWeek: dismissedDigestWeek,
      localDutyModeActive: value,
    );
  }

  DailySuggestionSettings toggleMutedTopic(String moduleId) {
    final muted = Set<String>.of(mutedTopicIds);
    if (!muted.add(moduleId)) muted.remove(moduleId);
    return DailySuggestionSettings(
      frequency: frequency,
      mutedTopicIds: muted,
      dismissedOnDate: dismissedOnDate,
      notificationsEnabled: notificationsEnabled,
      adaptiveTimeEnabled: adaptiveTimeEnabled,
      dismissedDigestWeek: dismissedDigestWeek,
      localDutyModeActive: localDutyModeActive,
    );
  }

  DailySuggestionSettings dismissToday(DateTime date) {
    return DailySuggestionSettings(
      frequency: frequency,
      mutedTopicIds: mutedTopicIds,
      dismissedOnDate: dateKey(date),
      notificationsEnabled: notificationsEnabled,
      adaptiveTimeEnabled: adaptiveTimeEnabled,
      dismissedDigestWeek: dismissedDigestWeek,
      localDutyModeActive: localDutyModeActive,
    );
  }

  DailySuggestionSettings dismissWeeklyDigest(DateTime date) {
    return DailySuggestionSettings(
      frequency: frequency,
      mutedTopicIds: mutedTopicIds,
      dismissedOnDate: dismissedOnDate,
      notificationsEnabled: notificationsEnabled,
      adaptiveTimeEnabled: adaptiveTimeEnabled,
      dismissedDigestWeek: weekKey(date),
      localDutyModeActive: localDutyModeActive,
    );
  }

  static String dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  static String weekKey(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    final monday = day.subtract(Duration(days: day.weekday - DateTime.monday));
    return dateKey(monday);
  }

  factory DailySuggestionSettings.fromJson(Object? value) {
    if (value is! Map) return DailySuggestionSettings.defaults;
    final json = Map<String, dynamic>.from(value);
    final mutedTopics = <String>{};
    final rawMutedTopics = json['mutedTopicIds'];
    if (rawMutedTopics is List) {
      for (final topic in rawMutedTopics) {
        if (topic is String && topic.isNotEmpty) mutedTopics.add(topic);
      }
    }
    final frequency = dailySuggestionFrequencyFromValue(
      json['frequency'] is String ? json['frequency'] as String : null,
    );
    final notificationsEnabled =
        json['notificationsEnabled'] == true &&
        frequency != DailySuggestionFrequency.importantRemindersOnly;
    return DailySuggestionSettings(
      frequency: frequency,
      mutedTopicIds: mutedTopics,
      dismissedOnDate: json['dismissedOnDate'] is String
          ? json['dismissedOnDate'] as String
          : null,
      notificationsEnabled: notificationsEnabled,
      adaptiveTimeEnabled:
          notificationsEnabled && json['adaptiveTimeEnabled'] == true,
      dismissedDigestWeek: json['dismissedDigestWeek'] is String
          ? json['dismissedDigestWeek'] as String
          : null,
      localDutyModeActive: json['localDutyModeActive'] == true,
    );
  }

  Map<String, Object?> toJson() => {
    'frequency': frequency.value,
    'mutedTopicIds': mutedTopicIds.toList()..sort(),
    'dismissedOnDate': dismissedOnDate,
    'notificationsEnabled': notificationsEnabled,
    'adaptiveTimeEnabled': adaptiveTimeEnabled,
    'dismissedDigestWeek': dismissedDigestWeek,
    'localDutyModeActive': localDutyModeActive,
  };
}
