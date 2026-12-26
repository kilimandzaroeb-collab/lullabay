import 'package:test/test.dart';
import 'package:lullabay/core/settings/night_summary_preference.dart';
import 'package:lullabay/data/models/care_entry.dart';
import 'package:lullabay/domain/use_cases/night_summary_calculator.dart';

void main() {
  const defaultWindowStart = 20 * 60;
  const defaultWindowEnd = 8 * 60;

  group('NightSummaryCalculator.previousCompletedWindow', () {
    test(
      'returns the last finished overnight interval and hides an active one',
      () {
        final completed = NightSummaryCalculator.previousCompletedWindow(
          now: DateTime(2026, 12, 12, 8),
          startMinute: defaultWindowStart,
          endMinute: defaultWindowEnd,
        );
        expect(completed, isNotNull);
        expect(completed!.start, DateTime(2026, 12, 11, 20));
        expect(completed.end, DateTime(2026, 12, 12, 8));

        expect(
          NightSummaryCalculator.previousCompletedWindow(
            now: DateTime(2026, 12, 12, 7, 59),
            startMinute: defaultWindowStart,
            endMinute: defaultWindowEnd,
          ),
          isNull,
        );
        expect(
          NightSummaryCalculator.previousCompletedWindow(
            now: DateTime(2026, 12, 12, 20),
            startMinute: defaultWindowStart,
            endMinute: defaultWindowEnd,
          ),
          isNull,
        );
      },
    );

    test('supports a same-day window and rejects equal or invalid times', () {
      final completed = NightSummaryCalculator.previousCompletedWindow(
        now: DateTime(2026, 12, 12, 17),
        startMinute: 8 * 60,
        endMinute: 16 * 60,
      );
      expect(completed!.start, DateTime(2026, 12, 12, 8));
      expect(completed.end, DateTime(2026, 12, 12, 16));

      expect(
        NightSummaryCalculator.previousCompletedWindow(
          now: DateTime(2026, 12, 12, 17),
          startMinute: 8 * 60,
          endMinute: 8 * 60,
        ),
        isNull,
      );
      expect(
        NightSummaryCalculator.previousCompletedWindow(
          now: DateTime(2026, 12, 12, 17),
          startMinute: 1440,
          endMinute: defaultWindowEnd,
        ),
        isNull,
      );
    });

    test('uses local calendar boundaries across a DST transition', () {
      final completed = NightSummaryCalculator.previousCompletedWindow(
        now: DateTime(2026, 3, 29, 8),
        startMinute: defaultWindowStart,
        endMinute: defaultWindowEnd,
      );

      expect(completed!.start, DateTime(2026, 3, 28, 20));
      expect(completed.end, DateTime(2026, 3, 29, 8));
      expect(
        completed.end.difference(completed.start),
        DateTime(2026, 3, 29, 8).difference(DateTime(2026, 3, 28, 20)),
      );
    });
  });

  group('NightSummaryCalculator.calculate', () {
    test('is opt-in and needs at least one selected category', () {
      expect(
        NightSummaryCalculator.calculate(
          now: DateTime(2026, 12, 12, 9),
          preference: const NightSummaryPreference(),
          entries: const [],
        ),
        isNull,
      );
      expect(
        NightSummaryCalculator.calculate(
          now: DateTime(2026, 12, 12, 9),
          preference: const NightSummaryPreference(enabled: true),
          entries: const [],
        ),
        isNull,
      );
    });

    test(
      'counts only selected routine entries and clips sleep to the window',
      () {
        final preference = const NightSummaryPreference(
          enabled: true,
          includeSleep: true,
          includeFeeding: true,
          includeDiaper: true,
        );
        final entries = [
          CareEntry(
            id: 'sleep-overlap',
            type: CareEntryType.sleep,
            startedAt: DateTime(2026, 12, 11, 19),
            endedAt: DateTime(2026, 12, 11, 22),
            title: 'Do not expose this title',
            note: 'Do not expose this note',
          ),
          CareEntry(
            id: 'sleep-inside',
            type: CareEntryType.sleep,
            startedAt: DateTime(2026, 12, 12, 1),
            endedAt: DateTime(2026, 12, 12, 2, 30),
          ),
          CareEntry(
            id: 'sleep-incomplete',
            type: CareEntryType.sleep,
            startedAt: DateTime(2026, 12, 12, 5),
          ),
          CareEntry(
            id: 'sleep-at-end',
            type: CareEntryType.sleep,
            startedAt: DateTime(2026, 12, 12, 8),
            endedAt: DateTime(2026, 12, 12, 9),
          ),
          CareEntry(
            id: 'feeding-at-start',
            type: CareEntryType.feeding,
            startedAt: DateTime(2026, 12, 11, 20),
            amount: 500,
            note: 'Do not expose this note',
          ),
          CareEntry(
            id: 'feeding-before-end',
            type: CareEntryType.feeding,
            startedAt: DateTime(2026, 12, 12, 7, 59),
          ),
          CareEntry(
            id: 'feeding-at-end',
            type: CareEntryType.feeding,
            startedAt: DateTime(2026, 12, 12, 8),
          ),
          CareEntry(
            id: 'diaper-inside',
            type: CareEntryType.diaper,
            startedAt: DateTime(2026, 12, 12, 3),
            category: 'private category',
          ),
          CareEntry(
            id: 'medicine-inside',
            type: CareEntryType.medication,
            startedAt: DateTime(2026, 12, 12, 4),
            title: 'Private medicine',
          ),
          CareEntry(
            id: 'measurement-inside',
            type: CareEntryType.measurement,
            startedAt: DateTime(2026, 12, 12, 4),
          ),
        ];

        final result = NightSummaryCalculator.calculate(
          now: DateTime(2026, 12, 12, 10),
          preference: preference,
          entries: entries,
        );

        expect(result, isNotNull);
        expect(result!.sleepEntryCount, 3);
        expect(result.sleepEntriesWithoutDuration, 1);
        expect(result.knownSleepDurationSeconds, 3 * 60 * 60 + 30 * 60);
        expect(result.feedingEntryCount, 2);
        expect(result.diaperEntryCount, 1);
        expect(result.hasAnyRecordedEntries, isTrue);
      },
    );

    test(
      'reports selected but empty categories without treating them as activity',
      () {
        final result = NightSummaryCalculator.calculate(
          now: DateTime(2026, 12, 12, 9),
          preference: const NightSummaryPreference(
            enabled: true,
            includeSleep: true,
            includeFeeding: true,
          ),
          entries: const [],
        );

        expect(result, isNotNull);
        expect(result!.sleepEntryCount, 0);
        expect(result.knownSleepDurationSeconds, isNull);
        expect(result.feedingEntryCount, 0);
        expect(result.diaperEntryCount, isNull);
        expect(result.hasAnyRecordedEntries, isFalse);
      },
    );

    test('uses durationSeconds only when no valid end timestamp exists', () {
      final result = NightSummaryCalculator.calculate(
        now: DateTime(2026, 12, 12, 9),
        preference: const NightSummaryPreference(
          enabled: true,
          includeSleep: true,
        ),
        entries: [
          CareEntry(
            id: 'sleep-duration',
            type: CareEntryType.sleep,
            startedAt: DateTime(2026, 12, 12, 1),
            durationSeconds: 90 * 60,
          ),
        ],
      );

      expect(result!.sleepEntryCount, 1);
      expect(result.knownSleepDurationSeconds, 90 * 60);
      expect(result.sleepEntriesWithoutDuration, 0);
    });
  });
}
