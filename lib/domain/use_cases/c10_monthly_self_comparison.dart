import '../../data/models/care_entry.dart';

enum C10ComparisonMetric { feedingCount, sleepDuration, diaperCount }

extension C10ComparisonMetricDetails on C10ComparisonMetric {
  String get label => switch (this) {
    C10ComparisonMetric.feedingCount => 'Karmienia',
    C10ComparisonMetric.sleepDuration => 'Sen',
    C10ComparisonMetric.diaperCount => 'Pieluchy',
  };
}

/// A local-calendar month interval. The start is inclusive and the end is
/// exclusive. The current interval ends at the time of calculation, while the
/// previous interval is a complete calendar month.
class C10CalendarPeriod {
  final DateTime startInclusive;
  final DateTime endExclusive;
  final bool isCurrentMonth;

  const C10CalendarPeriod({
    required this.startInclusive,
    required this.endExclusive,
    required this.isCurrentMonth,
  });

  bool contains(DateTime value) =>
      !value.isBefore(startInclusive) && value.isBefore(endExclusive);
}

/// A metric calculated only from compatible, explicitly saved diary entries.
/// `value` is null when the period has no comparable recorded value.
class C10PeriodMetricValue {
  final int? value;
  final int recordedEntryCount;
  final int incompleteEntryCount;

  const C10PeriodMetricValue({
    required this.value,
    required this.recordedEntryCount,
    this.incompleteEntryCount = 0,
  });

  bool get hasRecordedEntries => recordedEntryCount > 0;
}

class C10MonthlySelfComparison {
  final C10CalendarPeriod currentMonth;
  final C10CalendarPeriod previousMonth;
  final Map<C10ComparisonMetric, C10PeriodMetricValue> currentValues;
  final Map<C10ComparisonMetric, C10PeriodMetricValue> previousValues;

  const C10MonthlySelfComparison({
    required this.currentMonth,
    required this.previousMonth,
    required this.currentValues,
    required this.previousValues,
  });

  C10PeriodMetricValue currentValue(C10ComparisonMetric metric) =>
      currentValues[metric]!;

  C10PeriodMetricValue previousValue(C10ComparisonMetric metric) =>
      previousValues[metric]!;
}

/// Compares this user's own local care-log entries across adjacent calendar
/// months. It never uses measurements, symptoms, medication, or other health
/// timeline categories, and it does not calculate a score or trend judgment.
class C10MonthlySelfComparisonCalculator {
  const C10MonthlySelfComparisonCalculator._();

  static C10MonthlySelfComparison calculate({
    required DateTime now,
    required List<CareEntry> entries,
  }) {
    final localNow = now.toLocal();
    final currentStart = DateTime(localNow.year, localNow.month);
    final previousStart = DateTime(localNow.year, localNow.month - 1);
    final currentPeriod = C10CalendarPeriod(
      startInclusive: currentStart,
      endExclusive: localNow,
      isCurrentMonth: true,
    );
    final previousPeriod = C10CalendarPeriod(
      startInclusive: previousStart,
      endExclusive: currentStart,
      isCurrentMonth: false,
    );

    return C10MonthlySelfComparison(
      currentMonth: currentPeriod,
      previousMonth: previousPeriod,
      currentValues: {
        for (final metric in C10ComparisonMetric.values)
          metric: _calculateMetric(entries, currentPeriod, metric),
      },
      previousValues: {
        for (final metric in C10ComparisonMetric.values)
          metric: _calculateMetric(entries, previousPeriod, metric),
      },
    );
  }

  static C10PeriodMetricValue _calculateMetric(
    List<CareEntry> entries,
    C10CalendarPeriod period,
    C10ComparisonMetric metric,
  ) {
    return switch (metric) {
      C10ComparisonMetric.feedingCount => _countEntries(
        entries,
        period,
        CareEntryType.feeding,
      ),
      C10ComparisonMetric.diaperCount => _countEntries(
        entries,
        period,
        CareEntryType.diaper,
      ),
      C10ComparisonMetric.sleepDuration => _sumRecordedSleep(entries, period),
    };
  }

  static C10PeriodMetricValue _countEntries(
    List<CareEntry> entries,
    C10CalendarPeriod period,
    CareEntryType type,
  ) {
    var count = 0;
    for (final entry in entries) {
      if (entry.type == type && period.contains(entry.startedAt)) count++;
    }
    return C10PeriodMetricValue(
      value: count == 0 ? null : count,
      recordedEntryCount: count,
    );
  }

  static C10PeriodMetricValue _sumRecordedSleep(
    List<CareEntry> entries,
    C10CalendarPeriod period,
  ) {
    var overlappingEntries = 0;
    var incompleteEntries = 0;
    var knownDurationMicroseconds = 0;
    var hasKnownDuration = false;

    for (final entry in entries) {
      if (entry.type != CareEntryType.sleep) continue;

      final recordedEnd = _recordedSleepEnd(entry);
      if (recordedEnd == null) {
        if (period.contains(entry.startedAt)) {
          overlappingEntries++;
          incompleteEntries++;
        }
        continue;
      }

      final overlapStart = entry.startedAt.isBefore(period.startInclusive)
          ? period.startInclusive
          : entry.startedAt;
      final overlapEnd = recordedEnd.isAfter(period.endExclusive)
          ? period.endExclusive
          : recordedEnd;
      if (!overlapEnd.isAfter(overlapStart)) continue;

      overlappingEntries++;
      knownDurationMicroseconds += overlapEnd
          .difference(overlapStart)
          .inMicroseconds;
      hasKnownDuration = true;
    }

    return C10PeriodMetricValue(
      value: hasKnownDuration
          ? Duration(microseconds: knownDurationMicroseconds).inSeconds
          : null,
      recordedEntryCount: overlappingEntries,
      incompleteEntryCount: incompleteEntries,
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
