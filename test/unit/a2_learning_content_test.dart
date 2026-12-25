import 'package:flutter_test/flutter_test.dart';
import 'package:lullabay/domain/models/a2_learning_content.dart';

void main() {
  final now = DateTime.utc(2026, 12, 12, 12);

  A2LearningRelease release({
    int version = 1,
    A2ReleaseStatus status = A2ReleaseStatus.approved,
    DateTime? approvedAt,
    DateTime? withdrawnAt,
    List<A2GuidelineReference>? guidelines,
    A2ReviewSignOff? clinicalReview,
    A2ReviewSignOff? safetyReview,
    bool omitClinicalReview = false,
    bool omitSafetyReview = false,
  }) {
    final approvalTime = approvedAt ?? now.subtract(const Duration(days: 1));
    return A2LearningRelease(
      materialId: 'synthetic-test-material',
      version: version,
      status: status,
      guidelines:
          guidelines ??
          [
            A2GuidelineReference(
              title: 'Synthetic test reference',
              uri: Uri.parse('https://example.invalid/guide'),
              version: 'fixture-v1',
            ),
          ],
      clinicalReview: omitClinicalReview
          ? null
          : clinicalReview ??
                A2ReviewSignOff(
                  reviewer: 'Synthetic reviewer A',
                  reviewerRole: 'test clinical reviewer',
                  reviewedVersion: version,
                  reviewedAt: approvalTime.subtract(const Duration(hours: 1)),
                ),
      safetyReview: omitSafetyReview
          ? null
          : safetyReview ??
                A2ReviewSignOff(
                  reviewer: 'Synthetic reviewer B',
                  reviewerRole: 'test safety reviewer',
                  reviewedVersion: version,
                  reviewedAt: approvalTime.subtract(
                    const Duration(minutes: 30),
                  ),
                ),
      approvedAt: approvalTime,
      withdrawnAt: withdrawnAt,
    );
  }

  test('synthetic complete approval metadata passes the activation gate', () {
    final candidate = release();

    expect(candidate.isActivatableAt(now), isTrue);
  });

  test('the empty catalog is inactive and exposes no learning releases', () {
    expect(A2LearningCatalog.empty.isAvailableAt(now), isFalse);
    expect(A2LearningCatalog.empty.activeReleasesAt(now), isEmpty);
  });

  test(
    'drafts and releases missing required review metadata stay inactive',
    () {
      final draft = release(status: A2ReleaseStatus.draft);
      final noGuidelines = release(guidelines: const []);
      final noClinicalReview = release(omitClinicalReview: true);
      final noSafetyReview = release(omitSafetyReview: true);

      expect(draft.isActivatableAt(now), isFalse);
      expect(noGuidelines.isActivatableAt(now), isFalse);
      expect(noClinicalReview.isActivatableAt(now), isFalse);
      expect(noSafetyReview.isActivatableAt(now), isFalse);
    },
  );

  test('sign-offs must match the release version and precede approval', () {
    final wrongVersion = release(
      clinicalReview: A2ReviewSignOff(
        reviewer: 'Synthetic reviewer',
        reviewerRole: 'test clinical reviewer',
        reviewedVersion: 2,
        reviewedAt: now.subtract(const Duration(days: 2)),
      ),
    );
    final futureSignOff = release(
      clinicalReview: A2ReviewSignOff(
        reviewer: 'Synthetic reviewer',
        reviewerRole: 'test clinical reviewer',
        reviewedVersion: 1,
        reviewedAt: now,
      ),
    );

    expect(wrongVersion.isActivatableAt(now), isFalse);
    expect(futureSignOff.isActivatableAt(now), isFalse);
  });

  test('only complete HTTPS guideline references can be activated', () {
    final insecureSource = release(
      guidelines: [
        A2GuidelineReference(
          title: 'Synthetic test reference',
          uri: Uri.parse('http://example.invalid/guide'),
          version: 'fixture-v1',
        ),
      ],
    );
    final missingSourceVersion = release(
      guidelines: [
        A2GuidelineReference(
          title: 'Synthetic test reference',
          uri: Uri.parse('https://example.invalid/guide'),
          version: ' ',
        ),
      ],
    );

    expect(insecureSource.isActivatableAt(now), isFalse);
    expect(missingSourceVersion.isActivatableAt(now), isFalse);
  });

  test('withdrawn releases cannot be activated', () {
    final withdrawn = release(
      status: A2ReleaseStatus.withdrawn,
      withdrawnAt: now.subtract(const Duration(hours: 1)),
    );

    expect(withdrawn.isActivatableAt(now), isFalse);
  });

  test('an unapproved newer version suppresses an older approved version', () {
    final catalog = A2LearningCatalog(
      releases: [
        release(version: 1),
        release(version: 2, status: A2ReleaseStatus.draft),
      ],
    );

    expect(catalog.activeReleasesAt(now), isEmpty);
    expect(catalog.isAvailableAt(now), isFalse);
  });

  test('catalog exposes only the latest approved version per material', () {
    final catalog = A2LearningCatalog(
      releases: [release(version: 1), release(version: 2)],
    );

    final active = catalog.activeReleasesAt(now);
    expect(active, hasLength(1));
    expect(active.single.version, 2);
  });

  test('an approval timestamp in the future is not activatable yet', () {
    final futureApproval = release(
      approvedAt: now.add(const Duration(minutes: 1)),
    );

    expect(futureApproval.isActivatableAt(now), isFalse);
  });

  test('a catalog rejects duplicate records for one material version', () {
    final candidate = release();

    expect(
      () => A2LearningCatalog(releases: [candidate, candidate]),
      throwsArgumentError,
    );
  });
}
