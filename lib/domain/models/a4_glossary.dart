/// Local glossary metadata for A4; no medical advice or learner result data.
///
/// Sources and review fields are editorial metadata only. The model cannot
/// verify reviewer identity, source currency, or the correctness of a
/// definition. The app currently ships an empty A4 catalog.
enum A4GlossaryStatus { draft, approved, withdrawn }

class A4GlossarySource {
  const A4GlossarySource({
    required this.title,
    required this.uri,
    required this.version,
  });

  final String title;
  final Uri uri;

  /// Publication date, guideline revision, or other identifier reviewed.
  final String version;

  bool get isComplete =>
      title.trim().isNotEmpty &&
      version.trim().isNotEmpty &&
      uri.scheme.toLowerCase() == 'https' &&
      uri.host.trim().isNotEmpty;
}

/// Named review metadata for an exact glossary term version.
///
/// `reviewerRole` is a claimed editorial role, not an identity credential.
class A4GlossaryReview {
  const A4GlossaryReview({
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

/// One short, general definition; never an interpretation of a person's test
/// result. No A4 entries are currently bundled in the application.
class A4GlossaryEntry {
  A4GlossaryEntry({
    required String termId,
    required this.version,
    required this.term,
    required this.definition,
    required Iterable<String> aliases,
    required Iterable<A4GlossarySource> sources,
    required this.status,
    required this.review,
    required this.approvedAt,
    required this.withdrawnAt,
  }) : termId = termId.trim(),
       aliases = List<String>.unmodifiable(aliases),
       sources = List<A4GlossarySource>.unmodifiable(sources);

  /// Stable identifier across revisions of one glossary term.
  final String termId;
  final int version;
  final String term;
  final String definition;
  final List<String> aliases;
  final List<A4GlossarySource> sources;
  final A4GlossaryStatus status;
  final A4GlossaryReview? review;
  final DateTime? approvedAt;
  final DateTime? withdrawnAt;

  /// A fail-closed metadata gate for future local catalog integration.
  bool isPublishableAt(DateTime asOf) {
    final approvalTime = approvedAt;
    if (status != A4GlossaryStatus.approved ||
        termId.isEmpty ||
        term.trim().isEmpty ||
        definition.trim().isEmpty ||
        version <= 0 ||
        approvalTime == null ||
        approvalTime.isAfter(asOf) ||
        withdrawnAt != null ||
        sources.isEmpty ||
        sources.any((source) => !source.isComplete)) {
      return false;
    }

    return review?.isValidFor(
          version: version,
          approvedAt: approvalTime,
          asOf: asOf,
        ) ==
        true;
  }
}

/// Immutable in-memory glossary index; it has no network or persistence code.
class A4GlossaryCatalog {
  factory A4GlossaryCatalog({
    Iterable<A4GlossaryEntry> entries = const <A4GlossaryEntry>[],
  }) {
    final snapshot = List<A4GlossaryEntry>.unmodifiable(entries);
    final seenVersions = <String>{};
    for (final entry in snapshot) {
      if (entry.termId.isEmpty) continue;
      final key = '${entry.termId}\u0000${entry.version}';
      if (!seenVersions.add(key)) {
        throw ArgumentError.value(
          entries,
          'entries',
          'A term version must have one glossary record.',
        );
      }
    }
    return A4GlossaryCatalog._(snapshot);
  }

  const A4GlossaryCatalog._(this.entries);

  /// No glossary entry is active until reviewed content is supplied.
  static const empty = A4GlossaryCatalog._(<A4GlossaryEntry>[]);

  final List<A4GlossaryEntry> entries;

  /// Only the latest version of each term can be published. A newer draft or
  /// withdrawn revision suppresses any older approved revision.
  List<A4GlossaryEntry> publishableEntriesAt(DateTime asOf) {
    final latestByTerm = <String, A4GlossaryEntry>{};
    for (final entry in entries) {
      if (entry.termId.isEmpty) continue;
      final latest = latestByTerm[entry.termId];
      if (latest == null || entry.version > latest.version) {
        latestByTerm[entry.termId] = entry;
      }
    }

    final publishable =
        latestByTerm.values
            .where((entry) => entry.isPublishableAt(asOf))
            .toList()
          ..sort((left, right) => left.term.compareTo(right.term));
    return List<A4GlossaryEntry>.unmodifiable(publishable);
  }
}
