import '../models/a4_glossary.dart';

class A4GlossarySearchResult {
  const A4GlossarySearchResult({required this.entry, required this.relevance});

  final A4GlossaryEntry entry;
  final int relevance;
}

/// In-memory search over the supplied local A4 catalog.
///
/// The query is neither persisted nor sent to a network service. Search only
/// finds general glossary entries; it does not interpret individual results,
/// symptoms, or health data.
class A4LocalGlossarySearch {
  static List<A4GlossarySearchResult> search(
    String query,
    A4GlossaryCatalog catalog, {
    required DateTime asOf,
    int limit = 8,
  }) {
    if (limit <= 0) return const <A4GlossarySearchResult>[];
    final normalizedQuery = _normalize(query);
    if (normalizedQuery.isEmpty) return const <A4GlossarySearchResult>[];

    final queryTerms = _tokens(normalizedQuery);
    if (queryTerms.isEmpty) return const <A4GlossarySearchResult>[];

    final results = <A4GlossarySearchResult>[];
    for (final entry in catalog.publishableEntriesAt(asOf)) {
      final normalizedTerm = _normalize(entry.term);
      final normalizedAliases = entry.aliases
          .map(_normalize)
          .where((alias) => alias.isNotEmpty)
          .toList(growable: false);
      final normalizedDefinition = _normalize(entry.definition);
      final termTokens = _tokens(normalizedTerm);
      final aliasTokens = normalizedAliases.map(_tokens).toList();
      final definitionTokens = _tokens(normalizedDefinition);

      var relevance = 0;
      if (normalizedTerm == normalizedQuery) {
        relevance = 100;
      } else if (normalizedAliases.contains(normalizedQuery)) {
        relevance = 90;
      } else if (normalizedTerm.startsWith(normalizedQuery)) {
        relevance = 80;
      } else if (normalizedAliases.any(
        (alias) => alias.startsWith(normalizedQuery),
      )) {
        relevance = 70;
      } else if (_containsAll(termTokens, queryTerms)) {
        relevance = 60;
      } else if (aliasTokens.any(
        (tokens) => _containsAll(tokens, queryTerms),
      )) {
        relevance = 50;
      } else if (normalizedDefinition.contains(normalizedQuery)) {
        relevance = 40;
      } else if (_containsAll(definitionTokens, queryTerms)) {
        relevance = 30;
      }

      if (relevance > 0) {
        results.add(A4GlossarySearchResult(entry: entry, relevance: relevance));
      }
    }

    results.sort((left, right) {
      final byRelevance = right.relevance.compareTo(left.relevance);
      if (byRelevance != 0) return byRelevance;
      return left.entry.term.compareTo(right.entry.term);
    });
    return List<A4GlossarySearchResult>.unmodifiable(results.take(limit));
  }

  static bool _containsAll(Set<String> available, Set<String> requested) =>
      requested.isNotEmpty && requested.every(available.contains);

  static Set<String> _tokens(String value) => value
      .split(RegExp(r'[^a-z0-9]+'))
      .where((token) => token.isNotEmpty)
      .toSet();

  static String _normalize(String value) => value
      .toLowerCase()
      .replaceAll('ą', 'a')
      .replaceAll('ć', 'c')
      .replaceAll('ę', 'e')
      .replaceAll('ł', 'l')
      .replaceAll('ń', 'n')
      .replaceAll('ó', 'o')
      .replaceAll('ś', 's')
      .replaceAll('ż', 'z')
      .replaceAll('ź', 'z')
      .replaceAll(RegExp(r'[\u0300-\u036f]'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}
