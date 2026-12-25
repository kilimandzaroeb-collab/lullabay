import 'package:flutter_test/flutter_test.dart';
import 'package:lullabay/domain/use_cases/a2_spaced_review_scheduler.dart';

void main() {
  final startAt = DateTime.utc(2026, 12, 12, 12);
  final scheduler = A2SpacedReviewScheduler(
    // Synthetic test cadence only; production cadence is not selected.
    intervals: const [Duration(days: 1), Duration(days: 3), Duration(days: 7)],
  );

  test('starts an optional schedule at the first configured interval', () {
    final schedule = scheduler.start(
      materialId: 'synthetic-test-material',
      at: startAt,
    );

    expect(schedule.materialId, 'synthetic-test-material');
    expect(schedule.intervalIndex, 0);
    expect(schedule.lastReviewedAt, isNull);
    expect(schedule.nextReviewAt, startAt.add(const Duration(days: 1)));
    expect(schedule.isDueAt(startAt.add(const Duration(hours: 23))), isFalse);
    expect(schedule.isDueAt(startAt.add(const Duration(days: 1))), isTrue);
  });

  test('self-reported recall advances and caps at the last interval', () {
    var schedule = scheduler.start(
      materialId: 'synthetic-test-material',
      at: startAt,
    );

    schedule = scheduler.recordRecall(
      schedule: schedule,
      outcome: A2RecallOutcome.remembered,
      reviewedAt: startAt.add(const Duration(days: 1)),
    );
    expect(schedule.intervalIndex, 1);
    expect(schedule.nextReviewAt, startAt.add(const Duration(days: 4)));

    schedule = scheduler.recordRecall(
      schedule: schedule,
      outcome: A2RecallOutcome.remembered,
      reviewedAt: startAt.add(const Duration(days: 4)),
    );
    expect(schedule.intervalIndex, 2);
    expect(schedule.nextReviewAt, startAt.add(const Duration(days: 11)));

    schedule = scheduler.recordRecall(
      schedule: schedule,
      outcome: A2RecallOutcome.remembered,
      reviewedAt: startAt.add(const Duration(days: 11)),
    );
    expect(schedule.intervalIndex, 2);
    expect(schedule.nextReviewAt, startAt.add(const Duration(days: 18)));
  });

  test('requesting another look returns to the shortest interval', () {
    final advanced = scheduler.recordRecall(
      schedule: scheduler.start(
        materialId: 'synthetic-test-material',
        at: startAt,
      ),
      outcome: A2RecallOutcome.remembered,
      reviewedAt: startAt.add(const Duration(days: 1)),
    );

    final reset = scheduler.recordRecall(
      schedule: advanced,
      outcome: A2RecallOutcome.needsAnotherLook,
      reviewedAt: startAt.add(const Duration(days: 4)),
    );

    expect(reset.intervalIndex, 0);
    expect(reset.nextReviewAt, startAt.add(const Duration(days: 5)));
    expect(reset.lastReviewedAt, startAt.add(const Duration(days: 4)));
  });

  test('rejects an empty, non-positive, or unordered interval policy', () {
    expect(
      () => A2SpacedReviewScheduler(intervals: const []),
      throwsArgumentError,
    );
    expect(
      () => A2SpacedReviewScheduler(intervals: const [Duration.zero]),
      throwsArgumentError,
    );
    expect(
      () => A2SpacedReviewScheduler(
        intervals: const [Duration(days: 2), Duration(days: 1)],
      ),
      throwsArgumentError,
    );
  });

  test('rejects blank material identifiers and out-of-order review times', () {
    expect(
      () => scheduler.start(materialId: '  ', at: startAt),
      throwsArgumentError,
    );

    final schedule = scheduler.start(
      materialId: 'synthetic-test-material',
      at: startAt,
    );
    final reviewed = scheduler.recordRecall(
      schedule: schedule,
      outcome: A2RecallOutcome.remembered,
      reviewedAt: startAt.add(const Duration(days: 1)),
    );

    expect(
      () => scheduler.recordRecall(
        schedule: reviewed,
        outcome: A2RecallOutcome.remembered,
        reviewedAt: startAt,
      ),
      throwsArgumentError,
    );
  });
}
