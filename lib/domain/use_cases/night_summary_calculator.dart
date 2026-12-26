import '../../core/settings/night_summary_preference.dart';
import '../../data/models/care_entry.dart';

class NightSummaryWindow {
  final DateTime start;
  final DateTime end;

  const NightSummaryWindow({required this.start, required this.end});

  bool contains(DateTime value) =>
      !value.isBefore(start) && value.isBefore(end);
}

/// Counts only entries explicitly recorded in the selected categories.
/// Missing records are represented as missing, never as proof that nothing
/// happened.
class NightSummaryResult {
  final NightSummaryWindow window;
  final int? sleepEntryCount;
  final int? sleepEntriesWithoutDuration;
  final int? knownSleepDurationSeconds;
  final int? feedingEntryCount;
  final int? diaperEntryCount;

  const NightSummaryResult({
    required this.window,
    this.sleepEntryCount,
    this.sleepEntriesWithoutDuration,
    this.knownSleepDurationSeconds,
    this.feedingEntryCount,
    this.diaperEntryCount,
  });

  bool get hasAnyRecordedEntries =>
      (sleepEntryCount ?? 0) > 0 ||
      (feedingEntryCount ?? 0) > 0 ||
      (diaperEntryCount ?? 0) > 0;
}

class NightSummaryCalculator {
  const NightSummaryCalculator._();

  /// Returns the most recent finished window, or null while a window is active.
  /// The interval uses local wall-clock settings and has an inclusive start,
  /// exclusive end. A window whose end is at or before its start crosses
  /// midnight into the following local calendar day.
  static NightSummaryWindow? previousCompletedWindow({
    required DateTime now,
    required int startMinute,
    required int endMinute,
  }) {
    if (startMinute < 0 ||
        startMinute >= NightSummaryPreference.minutesPerDay ||
        endMinute < 0 ||
        endMinute >= NightSummaryPreference.minutesPerDay ||
        startMinute == endMinute) {
      return null;
    }

    final localNow = now.toLocal();
    final today = DateTime(localNow.year, localNow.month, localNow.day);
    final startHour = startMinute ~/ 60;
    final startMinutePart = startMinute % 60;
    final endHour = endMinute ~/ 60;
    final endMinutePart = endMinute % 60;
    final crossesMidnight = endMinute < startMinute;
    NightSummaryWindow? latestCompleted;

    for (var dayOffset = -2; dayOffset <= 0; dayOffset++) {
      final anchor = DateTime(today.year, today.month, today.day + dayOffset);
      final start = DateTime(
        anchor.year,
        anchor.month,
        anchor.day,
        startHour,
        startMinutePart,
      );
      final endAnchor = crossesMidnight
          ? DateTime(anchor.year, anchor.month, anchor.day + 1)
          : anchor;
      final end = DateTime(
        endAnchor.year,
        endAnchor.month,
        endAnchor.day,
        endHour,
        endMinutePart,
      );
      if (!localNow.isBefore(start) && localNow.isBefore(end)) {
        return null;
      }
      if (!end.isAfter(localNow) &&
          (latestCompleted == null || end.isAfter(latestCompleted.end))) {
        latestCompleted = NightSummaryWindow(start: start, end: end);
      }
    }
    return latestCompleted;
  }

  static NightSummaryResult? calculate({
    required DateTime now,
    required NightSummaryPreference preference,
    required List<CareEntry> entries,
  }) {
    if (!preference.enabled ||
        !preference.isValid ||
        !preference.hasAnyCategory) {
      return null;
    }

    final window = previousCompletedWindow(
      now: now,
      startMinute: preference.startMinute,
      endMinute: preference.endMinute,
    );
    if (window == null) return null;

    final relevantEntries = entries.where((entry) {
      return (preference.includeSleep && entry.type == CareEntryType.sleep) ||
          (preference.includeFeeding && entry.type == CareEntryType.feeding) ||
          (preference.includeDiaper && entry.type == CareEntryType.diaper);
    });

    var sleepCount = 0;
    var incompleteSleepCount = 0;
    var knownSleepSeconds = 0;
    var hasKnownSleepDuration = false;
    var feedingCount = 0;
    var diaperCount = 0;

    for (final entry in relevantEntries) {
      switch (entry.type) {
        case CareEntryType.sleep:
          final recordedEnd = _recordedSleepEnd(entry);
          if (recordedEnd == null) {
            if (window.contains(entry.startedAt)) {
              sleepCount++;
              incompleteSleepCount++;
            }
            continue;
          }

          final clippedStart = entry.startedAt.isBefore(window.start)
              ? window.start
              : entry.startedAt;
          final clippedEnd = recordedEnd.isAfter(window.end)
              ? window.end
              : recordedEnd;
          final overlapSeconds = clippedEnd.difference(clippedStart).inSeconds;
          if (overlapSeconds > 0) {
            sleepCount++;
            knownSleepSeconds += overlapSeconds;
            hasKnownSleepDuration = true;
          }
          break;
        case CareEntryType.feeding:
          if (window.contains(entry.startedAt)) feedingCount++;
          break;
        case CareEntryType.diaper:
          if (window.contains(entry.startedAt)) diaperCount++;
          break;
        default:
          break;
      }
    }

    return NightSummaryResult(
      window: window,
      sleepEntryCount: preference.includeSleep ? sleepCount : null,
      sleepEntriesWithoutDuration: preference.includeSleep
          ? incompleteSleepCount
          : null,
      knownSleepDurationSeconds:
          preference.includeSleep && hasKnownSleepDuration
          ? knownSleepSeconds
          : null,
      feedingEntryCount: preference.includeFeeding ? feedingCount : null,
      diaperEntryCount: preference.includeDiaper ? diaperCount : null,
    );
  }

  static DateTime? _recordedSleepEnd(CareEntry entry) {
    final endedAt = entry.endedAt;
    if (endedAt != null && endedAt.isAfter(entry.startedAt)) return endedAt;

    final durationSeconds = entry.durationSeconds;
    if (durationSeconds != null && durationSeconds > 0) {
      return entry.startedAt.add(Duration(seconds: durationSeconds));
    }
    return null;
  }
}
