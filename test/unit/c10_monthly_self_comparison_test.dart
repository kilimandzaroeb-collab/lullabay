import 'package:test/test.dart';

import 'package:lullabay/data/models/care_entry.dart';
import 'package:lullabay/domain/use_cases/c10_monthly_self_comparison.dart';

void main() {
  group('C10MonthlySelfComparisonCalculator', () {
    test('builds the current partial month and previous full month', () {
      final result = C10MonthlySelfComparisonCalculator.calculate(
        now: DateTime(2026, 12, 12, 14, 30),
        entries: const [],
      );

      expect(result.currentMonth.startInclusive, DateTime(2026, 12));
      expect(result.currentMonth.endExclusive, DateTime(2026, 12, 12, 14, 30));
      expect(result.currentMonth.isCurrentMonth, isTrue);
      expect(result.previousMonth.startInclusive, DateTime(2026, 11));
      expect(result.previousMonth.endExclusive, DateTime(2026, 12));
      expect(result.previousMonth.isCurrentMonth, isFalse);
    });

    test(
      'uses local calendar arithmetic for year and leap-month boundaries',
      () {
        final newYear = C10MonthlySelfComparisonCalculator.calculate(
          now: DateTime(2027, 1, 10, 9),
          entries: const [],
        );
        expect(newYear.previousMonth.startInclusive, DateTime(2026, 12));
        expect(newYear.previousMonth.endExclusive, DateTime(2027, 1));

        final leapFebruary = C10MonthlySelfComparisonCalculator.calculate(
          now: DateTime(2028, 3, 10, 9),
          entries: const [],
        );
        expect(leapFebruary.previousMonth.startInclusive, DateTime(2028, 2));
        expect(leapFebruary.previousMonth.endExclusive, DateTime(2028, 3));
        expect(
          leapFebruary.previousMonth.endExclusive
              .difference(leapFebruary.previousMonth.startInclusive)
              .inDays,
          29,
        );
      },
    );

    test('counts only feeding and diaper entries inside each month', () {
      final entries = [
        _entry('before', CareEntryType.feeding, DateTime(2026, 10, 31, 23, 59)),
        _entry('prev-start', CareEntryType.feeding, DateTime(2026, 11, 1)),
        _entry(
          'prev-end',
          CareEntryType.feeding,
          DateTime(2026, 11, 30, 23, 59),
        ),
        _entry('current-start', CareEntryType.feeding, DateTime(2026, 12, 1)),
        _entry('at-now', CareEntryType.feeding, DateTime(2026, 12, 12, 14, 30)),
        _entry('future', CareEntryType.feeding, DateTime(2026, 12, 13)),
        _entry('pumping', CareEntryType.pumping, DateTime(2026, 12, 3)),
        _entry('prev-diaper', CareEntryType.diaper, DateTime(2026, 11, 30, 12)),
        _entry(
          'current-diaper',
          CareEntryType.diaper,
          DateTime(2026, 12, 5, 12),
        ),
        _entry('symptom', CareEntryType.symptom, DateTime(2026, 12, 6)),
      ];

      final result = C10MonthlySelfComparisonCalculator.calculate(
        now: DateTime(2026, 12, 12, 14, 30),
        entries: entries,
      );

      expect(result.previousValue(C10ComparisonMetric.feedingCount).value, 2);
      expect(result.currentValue(C10ComparisonMetric.feedingCount).value, 1);
      expect(result.previousValue(C10ComparisonMetric.diaperCount).value, 1);
      expect(result.currentValue(C10ComparisonMetric.diaperCount).value, 1);
      expect(
        result
            .currentValue(C10ComparisonMetric.feedingCount)
            .recordedEntryCount,
        1,
      );
    });

    test('clips known sleep to each month and marks incomplete entries', () {
      final entries = [
        CareEntry(
          id: 'cross-month',
          type: CareEntryType.sleep,
          startedAt: DateTime(2026, 11, 30, 22),
          endedAt: DateTime(2026, 12, 1, 2),
        ),
        CareEntry(
          id: 'current-ended',
          type: CareEntryType.sleep,
          startedAt: DateTime(2026, 12, 3, 1),
          endedAt: DateTime(2026, 12, 3, 1, 45),
        ),
        CareEntry(
          id: 'current-duration',
          type: CareEntryType.sleep,
          startedAt: DateTime(2026, 12, 5, 2),
          durationSeconds: 10 * 60,
        ),
        _entry('incomplete', CareEntryType.sleep, DateTime(2026, 12, 10, 20)),
        CareEntry(
          id: 'invalid-end',
          type: CareEntryType.sleep,
          startedAt: DateTime(2026, 12, 11, 8),
          endedAt: DateTime(2026, 12, 11, 7),
        ),
        _entry('health-entry', CareEntryType.medication, DateTime(2026, 12, 7)),
      ];

      final result = C10MonthlySelfComparisonCalculator.calculate(
        now: DateTime(2026, 12, 12, 14),
        entries: entries,
      );
      final previousSleep = result.previousValue(
        C10ComparisonMetric.sleepDuration,
      );
      final currentSleep = result.currentValue(
        C10ComparisonMetric.sleepDuration,
      );

      expect(previousSleep.value, 2 * 60 * 60);
      expect(previousSleep.recordedEntryCount, 1);
      expect(previousSleep.incompleteEntryCount, 0);
      expect(currentSleep.value, 2 * 60 * 60 + 45 * 60 + 10 * 60);
      expect(currentSleep.recordedEntryCount, 5);
      expect(currentSleep.incompleteEntryCount, 2);
    });

    test('represents empty periods as missing records, not zero activity', () {
      final result = C10MonthlySelfComparisonCalculator.calculate(
        now: DateTime(2026, 12, 12),
        entries: const [],
      );

      for (final metric in C10ComparisonMetric.values) {
        final current = result.currentValue(metric);
        final previous = result.previousValue(metric);
        expect(current.value, isNull);
        expect(current.recordedEntryCount, 0);
        expect(current.hasRecordedEntries, isFalse);
        expect(previous.value, isNull);
        expect(previous.recordedEntryCount, 0);
      }
    });
  });
}

CareEntry _entry(String id, CareEntryType type, DateTime startedAt) =>
    CareEntry(id: id, type: type, startedAt: startedAt);
