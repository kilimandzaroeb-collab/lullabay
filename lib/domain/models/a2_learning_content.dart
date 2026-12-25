/// Workflow metadata for the A2 learning feature.
///
/// This model deliberately contains no lesson text, questions, or answers.
/// A release is only eligible for a future UI after its exact version has
/// guideline references and both clinical and safety sign-offs. The checks
/// below validate metadata completeness; they do not verify reviewer identity
/// or whether a guideline is still current. Those remain editorial duties.
enum A2ReleaseStatus { draft, approved, withdrawn }

class A2GuidelineReference {
  const A2GuidelineReference({
    required this.title,
    required this.uri,
    required this.version,
  });

  final String title;
  final Uri uri;

  /// Version, publication date, or other identifier used by the reviewer to
  /// distinguish the guideline revision that was checked.
  final String version;

  bool get isComplete =>
      title.trim().isNotEmpty &&
      version.trim().isNotEmpty &&
      uri.scheme.toLowerCase() == 'https' &&
      uri.host.trim().isNotEmpty;
}

/// One named review of an exact A2 content version.
///
/// `reviewerRole` records the claimed role for the editorial audit trail; it
/// is not an identity or credential verification mechanism.
class A2ReviewSignOff {
  const A2ReviewSignOff({
    required this.reviewer,
    required this.reviewerRole,
    required this.reviewedVersion,
    required this.reviewedAt,
  });

  final String reviewer;
  final String reviewerRole;
  final int reviewedVersion;
  final DateTime reviewedAt;

  bool isValidFor({
    required int version,
    required DateTime approvedAt,
    required DateTime asOf,
  }) {
    return reviewer.trim().isNotEmpty &&
        reviewerRole.trim().isNotEmpty &&
        reviewedVersion == version &&
        !reviewedAt.isAfter(approvedAt) &&
        !reviewedAt.isAfter(asOf);
  }
}

/// A versioned A2 content release descriptor, without the content payload.
///
/// Only metadata for a release is represented here. No A2 cards are currently
/// bundled or shown by the app. A new content revision must use a higher
/// version and receive fresh sign-offs; a withdrawn or incomplete latest
/// revision blocks fallback to an older revision.
class A2LearningRelease {
  A2LearningRelease({
    required String materialId,
    required this.version,
    required this.status,
    required Iterable<A2GuidelineReference> guidelines,
    required this.clinicalReview,
    required this.safetyReview,
    required this.approvedAt,
    required this.withdrawnAt,
  }) : materialId = materialId.trim(),
       guidelines = List<A2GuidelineReference>.unmodifiable(guidelines);

  /// Stable identifier for one learning topic; contains no learner data.
  final String materialId;
  final int version;
  final A2ReleaseStatus status;
  final List<A2GuidelineReference> guidelines;
  final A2ReviewSignOff? clinicalReview;
  final A2ReviewSignOff? safetyReview;
  final DateTime? approvedAt;
  final DateTime? withdrawnAt;

  /// Fail-closed activation check for future app integration.
  bool isActivatableAt(DateTime asOf) {
    final approvalTime = approvedAt;
    if (status != A2ReleaseStatus.approved ||
        materialId.isEmpty ||
        version <= 0 ||
        approvalTime == null ||
        approvalTime.isAfter(asOf) ||
        withdrawnAt != null ||
        guidelines.isEmpty ||
        guidelines.any((guideline) => !guideline.isComplete)) {
      return false;
    }

    return clinicalReview?.isValidFor(
              version: version,
              approvedAt: approvalTime,
              asOf: asOf,
            ) ==
            true &&
        safetyReview?.isValidFor(
              version: version,
              approvedAt: approvalTime,
              asOf: asOf,
            ) ==
            true;
  }
}

/// Immutable, local release index. It has no persistence or network access.
class A2LearningCatalog {
  factory A2LearningCatalog({
    Iterable<A2LearningRelease> releases = const <A2LearningRelease>[],
  }) {
    final snapshot = List<A2LearningRelease>.unmodifiable(releases);
    final seenVersions = <String>{};
    for (final release in snapshot) {
      if (release.materialId.isEmpty) continue;
      final key = '${release.materialId}\u0000${release.version}';
      if (!seenVersions.add(key)) {
        throw ArgumentError.value(
          releases,
          'releases',
          'A material version must have one release record.',
        );
      }
    }
    return A2LearningCatalog._(snapshot);
  }

  const A2LearningCatalog._(this.releases);

  /// The app intentionally starts with no A2 learning material.
  static const empty = A2LearningCatalog._(<A2LearningRelease>[]);

  final List<A2LearningRelease> releases;

  /// Returns the latest version per material only when every approval gate is
  /// met. An unapproved or withdrawn newer version suppresses older versions.
  List<A2LearningRelease> activeReleasesAt(DateTime asOf) {
    final latestByMaterial = <String, A2LearningRelease>{};
    for (final release in releases) {
      if (release.materialId.isEmpty) continue;
      final latest = latestByMaterial[release.materialId];
      if (latest == null || release.version > latest.version) {
        latestByMaterial[release.materialId] = release;
      }
    }

    final active =
        latestByMaterial.values
            .where((release) => release.isActivatableAt(asOf))
            .toList()
          ..sort((left, right) => left.materialId.compareTo(right.materialId));
    return List<A2LearningRelease>.unmodifiable(active);
  }

  bool isAvailableAt(DateTime asOf) => activeReleasesAt(asOf).isNotEmpty;
}
