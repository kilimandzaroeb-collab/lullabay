import 'package:flutter_test/flutter_test.dart';
import 'package:lullabay/domain/models/a4_glossary.dart';
import 'package:lullabay/domain/use_cases/a4_local_glossary_search.dart';

void main() {
  final now = DateTime.utc(2026, 12, 12, 12);

  A4GlossaryEntry entry({
    String termId = 'synthetic-term',
    int version = 1,
    String term = 'Hasło testowe',
    String definition = 'Krótki opis testowy.',
    Iterable<String> aliases = const <String>[],
    List<A4GlossarySource>? sources,
    A4GlossaryStatus status = A4GlossaryStatus.approved,
    DateTime? approvedAt,
    DateTime? withdrawnAt,
    A4GlossaryReview? review,
    bool omitReview = false,
  }) {
    final approvalTime = approvedAt ?? now.subtract(const Duration(days: 1));
    return A4GlossaryEntry(
      termId: termId,
      version: version,
      term: term,
      definition: definition,
      aliases: aliases,
      sources:
          sources ??
          [
            A4GlossarySource(
              title: 'Synthetic test source',
              uri: Uri.parse('https://example.invalid/glossary'),
              version: 'fixture-v1',
            ),
          ],
      status: status,
      review: omitReview
          ? null
          : review ??
                A4GlossaryReview(
                  reviewer: 'Synthetic reviewer',
                  reviewerRole: 'test reviewer',
                  reviewedVersion: version,
                  reviewedAt: approvalTime.subtract(const Duration(hours: 1)),
                ),
      approvedAt: approvalTime,
      withdrawnAt: withdrawnAt,
    );
  }

  test('empty local catalog exposes no glossary results', () {
    expect(A4GlossaryCatalog.empty.publishableEntriesAt(now), isEmpty);
    expect(
      A4LocalGlossarySearch.search('test', A4GlossaryCatalog.empty, asOf: now),
      isEmpty,
    );
  });

  test('complete synthetic metadata passes the publishability gate', () {
    final candidate = entry();

    expect(candidate.isPublishableAt(now), isTrue);
    expect(
      A4GlossaryCatalog(entries: [candidate]).publishableEntriesAt(now),
      hasLength(1),
    );
  });

  test(
    'drafts and incomplete source or review metadata are not publishable',
    () {
      final draft = entry(status: A4GlossaryStatus.draft);
      final noSources = entry(sources: const []);
      final insecureSource = entry(
        sources: [
          A4GlossarySource(
            title: 'Synthetic test source',
            uri: Uri.parse('http://example.invalid/glossary'),
            version: 'fixture-v1',
          ),
        ],
      );
      final noSourceRevision = entry(
        sources: [
          A4GlossarySource(
            title: 'Synthetic test source',
            uri: Uri.parse('https://example.invalid/glossary'),
            version: ' ',
          ),
        ],
      );
      final noReview = entry(omitReview: true);

      expect(draft.isPublishableAt(now), isFalse);
      expect(noSources.isPublishableAt(now), isFalse);
      expect(insecureSource.isPublishableAt(now), isFalse);
      expect(noSourceRevision.isPublishableAt(now), isFalse);
      expect(noReview.isPublishableAt(now), isFalse);
    },
  );

  test('reviews must match the term version and precede approval', () {
    final wrongVersion = entry(
      review: A4GlossaryReview(
        reviewer: 'Synthetic reviewer',
        reviewerRole: 'test reviewer',
        reviewedVersion: 2,
        reviewedAt: now.subtract(const Duration(days: 2)),
      ),
    );
    final futureReview = entry(
      review: A4GlossaryReview(
        reviewer: 'Synthetic reviewer',
        reviewerRole: 'test reviewer',
        reviewedVersion: 1,
        reviewedAt: now,
      ),
    );
    final futureApproval = entry(
      approvedAt: now.add(const Duration(minutes: 1)),
    );

    expect(wrongVersion.isPublishableAt(now), isFalse);
    expect(futureReview.isPublishableAt(now), isFalse);
    expect(futureApproval.isPublishableAt(now), isFalse);
  });

  test('withdrawals and newer unapproved versions fail closed', () {
    final withdrawn = entry(
      status: A4GlossaryStatus.withdrawn,
      withdrawnAt: now.subtract(const Duration(hours: 1)),
    );
    final catalog = A4GlossaryCatalog(
      entries: [
        entry(version: 1),
        entry(version: 2, status: A4GlossaryStatus.draft),
      ],
    );

    expect(withdrawn.isPublishableAt(now), isFalse);
    expect(catalog.publishableEntriesAt(now), isEmpty);
  });

  test('catalog rejects duplicate records for one term version', () {
    final candidate = entry();

    expect(
      () => A4GlossaryCatalog(entries: [candidate, candidate]),
      throwsArgumentError,
    );
  });

  test('search is local, accent-insensitive, and matches aliases', () {
    final catalog = A4GlossaryCatalog(
      entries: [
        entry(
          term: 'Żółć testowa',
          definition: 'Krótki opis testowy.',
          aliases: const ['hasło pomocnicze'],
        ),
      ],
    );

    final byTerm = A4LocalGlossarySearch.search(
      'zolc testowa',
      catalog,
      asOf: now,
    );
    final byAlias = A4LocalGlossarySearch.search(
      'haslo pomocnicze',
      catalog,
      asOf: now,
    );

    expect(byTerm, hasLength(1));
    expect(byTerm.single.entry.term, 'Żółć testowa');
    expect(byAlias, hasLength(1));
    expect(byAlias.single.entry.term, 'Żółć testowa');
  });

  test('search skips drafts and returns stable, limited results', () {
    final catalog = A4GlossaryCatalog(
      entries: [
        entry(
          termId: 'draft',
          term: 'Hasło szkicowe',
          status: A4GlossaryStatus.draft,
        ),
        entry(termId: 'one', term: 'Hasło alfa'),
        entry(termId: 'two', term: 'Hasło beta'),
      ],
    );

    final results = A4LocalGlossarySearch.search(
      'haslo',
      catalog,
      asOf: now,
      limit: 1,
    );

    expect(results, hasLength(1));
    expect(results.single.entry.term, 'Hasło alfa');
  });

  test(
    'blank, unmatched, and non-positive-limit queries return no results',
    () {
      final catalog = A4GlossaryCatalog(entries: [entry()]);

      expect(A4LocalGlossarySearch.search('  ', catalog, asOf: now), isEmpty);
      expect(
        A4LocalGlossarySearch.search('brak dopasowania', catalog, asOf: now),
        isEmpty,
      );
      expect(
        A4LocalGlossarySearch.search('test', catalog, asOf: now, limit: 0),
        isEmpty,
      );
    },
  );
}
