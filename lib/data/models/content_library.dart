/// Stabilny identyfikator materiału w lokalnym katalogu Wiedza.
///
/// Każdy materiał wskazuje moduł oraz indeks etapu w JSON-ie modułu.
class ArticleReference {
  final String moduleId;
  final int stageIndex;

  const ArticleReference({required this.moduleId, required this.stageIndex});

  String get id => '$moduleId:$stageIndex';

  static ArticleReference? tryParse(String value) {
    final separator = value.lastIndexOf(':');
    if (separator <= 0 || separator == value.length - 1) return null;
    final moduleId = value.substring(0, separator);
    final stageIndex = int.tryParse(value.substring(separator + 1));
    if (moduleId.isEmpty || stageIndex == null || stageIndex < 0) return null;
    return ArticleReference(moduleId: moduleId, stageIndex: stageIndex);
  }
}

class RecentArticleEntry {
  final ArticleReference article;
  final DateTime lastOpenedAt;

  const RecentArticleEntry({
    required this.article,
    required this.lastOpenedAt,
  });
}

/// Lokalny stan biblioteki: ulubione i historia ostatnio otwieranych treści.
class ContentLibraryState {
  static const int maxRecentArticles = 50;

  final Set<String> favoriteArticleIds;
  final Map<String, DateTime> lastOpenedAtByArticleId;

  ContentLibraryState({
    Iterable<String> favoriteArticleIds = const <String>[],
    Map<String, DateTime> lastOpenedAtByArticleId = const <String, DateTime>{},
  })  : favoriteArticleIds = Set<String>.unmodifiable(favoriteArticleIds),
        lastOpenedAtByArticleId =
            Map<String, DateTime>.unmodifiable(lastOpenedAtByArticleId);

  static final empty = ContentLibraryState();

  bool isFavorite(ArticleReference article) =>
      favoriteArticleIds.contains(article.id);

  List<ArticleReference> get favoriteArticles {
    final articles = favoriteArticleIds
        .map(ArticleReference.tryParse)
        .whereType<ArticleReference>()
        .toList()
      ..sort((a, b) => a.id.compareTo(b.id));
    return articles;
  }

  List<RecentArticleEntry> recentArticles({int limit = maxRecentArticles}) {
    final entries = <RecentArticleEntry>[];
    for (final entry in lastOpenedAtByArticleId.entries) {
      final article = ArticleReference.tryParse(entry.key);
      if (article == null) continue;
      entries.add(RecentArticleEntry(
        article: article,
        lastOpenedAt: entry.value,
      ));
    }
    entries.sort((a, b) => b.lastOpenedAt.compareTo(a.lastOpenedAt));
    if (limit <= 0) return [];
    if (entries.length <= limit) return entries;
    return entries.take(limit).toList();
  }

  ContentLibraryState toggleFavorite(ArticleReference article) {
    final favorites = Set<String>.of(favoriteArticleIds);
    if (!favorites.add(article.id)) favorites.remove(article.id);
    return ContentLibraryState(
      favoriteArticleIds: favorites,
      lastOpenedAtByArticleId: lastOpenedAtByArticleId,
    );
  }

  ContentLibraryState recordOpened(
    ArticleReference article, {
    required DateTime openedAt,
  }) {
    final history = Map<String, DateTime>.of(lastOpenedAtByArticleId)
      ..[article.id] = openedAt;
    if (history.length > maxRecentArticles) {
      final oldestFirst = history.entries.toList()
        ..sort((a, b) => a.value.compareTo(b.value));
      for (final entry in oldestFirst.take(history.length - maxRecentArticles)) {
        history.remove(entry.key);
      }
    }
    return ContentLibraryState(
      favoriteArticleIds: favoriteArticleIds,
      lastOpenedAtByArticleId: history,
    );
  }

  factory ContentLibraryState.fromJson(Object? value) {
    if (value is! Map) return ContentLibraryState.empty;
    final json = Map<String, dynamic>.from(value);
    final favorites = <String>{};
    final rawFavorites = json['favorites'];
    if (rawFavorites is List) {
      for (final favoriteValue in rawFavorites) {
        if (favoriteValue is String &&
            ArticleReference.tryParse(favoriteValue) != null) {
          favorites.add(favoriteValue);
        }
      }
    }

    final history = <String, DateTime>{};
    final rawHistory = json['lastOpenedAt'];
    if (rawHistory is Map) {
      for (final entry in rawHistory.entries) {
        if (entry.key is! String || entry.value is! String) continue;
        final id = entry.key as String;
        if (ArticleReference.tryParse(id) == null) continue;
        final openedAt = DateTime.tryParse(entry.value as String);
        if (openedAt != null) history[id] = openedAt;
      }
    }
    if (history.length > maxRecentArticles) {
      final newestFirst = history.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      history
        ..clear()
        ..addEntries(newestFirst.take(maxRecentArticles));
    }

    return ContentLibraryState(
      favoriteArticleIds: favorites,
      lastOpenedAtByArticleId: history,
    );
  }

  Map<String, Object?> toJson() => {
        'favorites': favoriteArticleIds.toList()..sort(),
        'lastOpenedAt': {
          for (final entry in lastOpenedAtByArticleId.entries)
            entry.key: entry.value.toIso8601String(),
        },
      };
}
