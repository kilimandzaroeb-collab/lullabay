/// A learner's self-reported recall, not a scored test or competency check.
enum A2RecallOutcome { remembered, needsAnotherLook }

class A2ReviewSchedule {
  const A2ReviewSchedule({
    required this.materialId,
    required this.intervalIndex,
    required this.nextReviewAt,
    required this.lastReviewedAt,
  });

  final String materialId;
  final int intervalIndex;
  final DateTime nextReviewAt;
  final DateTime? lastReviewedAt;

  bool isDueAt(DateTime now) => !nextReviewAt.isAfter(now);
}

/// Pure, deterministic interval scheduler for a future A2 review flow.
///
/// Intervals are injected intentionally: the product has not approved a
/// production cadence. This class does not supply cards, answers, reminders,
/// storage, or a claim that the learner is competent.
class A2SpacedReviewScheduler {
  factory A2SpacedReviewScheduler({required Iterable<Duration> intervals}) {
    final values = List<Duration>.unmodifiable(intervals);
    if (values.isEmpty) {
      throw ArgumentError.value(intervals, 'intervals', 'Must not be empty.');
    }
    for (var index = 0; index < values.length; index++) {
      if (values[index].inMicroseconds <= 0) {
        throw ArgumentError.value(
          intervals,
          'intervals',
          'Every interval must be positive.',
        );
      }
      if (index > 0 &&
          values[index].inMicroseconds <= values[index - 1].inMicroseconds) {
        throw ArgumentError.value(
          intervals,
          'intervals',
          'Intervals must be strictly increasing.',
        );
      }
    }
    return A2SpacedReviewScheduler._(values);
  }

  const A2SpacedReviewScheduler._(this.intervals);

  final List<Duration> intervals;

  /// Starts an optional review schedule after a learner chooses to begin.
  A2ReviewSchedule start({required String materialId, required DateTime at}) {
    final normalizedId = materialId.trim();
    if (normalizedId.isEmpty) {
      throw ArgumentError.value(materialId, 'materialId', 'Must not be empty.');
    }
    return A2ReviewSchedule(
      materialId: normalizedId,
      intervalIndex: 0,
      nextReviewAt: at.add(intervals.first),
      lastReviewedAt: null,
    );
  }

  /// Advances or resets the interval from the time of the learner's review.
  /// A missed recall returns to the shortest configured interval; a remembered
  /// item moves forward and stays at the longest interval once reached.
  A2ReviewSchedule recordRecall({
    required A2ReviewSchedule schedule,
    required A2RecallOutcome outcome,
    required DateTime reviewedAt,
  }) {
    if (schedule.materialId.trim().isEmpty ||
        schedule.intervalIndex < 0 ||
        schedule.intervalIndex >= intervals.length) {
      throw ArgumentError.value(schedule, 'schedule', 'Invalid schedule.');
    }
    final previousReview = schedule.lastReviewedAt;
    if (previousReview != null && reviewedAt.isBefore(previousReview)) {
      throw ArgumentError.value(
        reviewedAt,
        'reviewedAt',
        'Review time cannot precede the previous review.',
      );
    }

    final nextIndex = switch (outcome) {
      A2RecallOutcome.remembered =>
        schedule.intervalIndex < intervals.length - 1
            ? schedule.intervalIndex + 1
            : schedule.intervalIndex,
      A2RecallOutcome.needsAnotherLook => 0,
    };
    return A2ReviewSchedule(
      materialId: schedule.materialId,
      intervalIndex: nextIndex,
      nextReviewAt: reviewedAt.add(intervals[nextIndex]),
      lastReviewedAt: reviewedAt,
    );
  }
}
