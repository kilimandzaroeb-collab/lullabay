import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lullabay/data/models/content_library.dart';
import 'package:lullabay/data/repositories/content_library_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('ContentLibraryState', () {
    const pregnancyArticle =
        ArticleReference(moduleId: 'pregnancy', stageIndex: 1);
    const sleepArticle = ArticleReference(moduleId: 'sleep', stageIndex: 0);

    test('dodaje i usuwa materiał z ulubionych', () {
      final saved = ContentLibraryState.empty.toggleFavorite(pregnancyArticle);
      expect(saved.isFavorite(pregnancyArticle), isTrue);

      final removed = saved.toggleFavorite(pregnancyArticle);
      expect(removed.isFavorite(pregnancyArticle), isFalse);
    });

    test('ostatnio otwierane sortuje malejąco i aktualizuje ten sam materiał', () {
      final earlier = DateTime.utc(2026, 12, 10, 9);
      final later = DateTime.utc(2026, 12, 11, 9);
      final state = ContentLibraryState.empty
          .recordOpened(pregnancyArticle, openedAt: earlier)
          .recordOpened(sleepArticle, openedAt: later)
          .recordOpened(pregnancyArticle, openedAt: later.add(const Duration(hours: 2)));

      final recent = state.recentArticles();
      expect(recent, hasLength(2));
      expect(recent.first.article.id, pregnancyArticle.id);
      expect(recent.first.lastOpenedAt, later.add(const Duration(hours: 2)));
    });

    test('serializuje stan i ignoruje niepoprawne identyfikatory', () {
      final state = ContentLibraryState.fromJson({
        'favorites': ['sleep:0', 'niepoprawne'],
        'lastOpenedAt': {
          'sleep:0': '2026-12-11T09:00:00.000Z',
          'bad-id': '2026-12-11T09:00:00.000Z',
          'pregnancy:2': 'nie jest datą',
        },
      });

      expect(state.favoriteArticleIds, {'sleep:0'});
      expect(state.lastOpenedAtByArticleId.keys.toSet(), {'sleep:0'});

      final restored = ContentLibraryState.fromJson(state.toJson());
      expect(restored.favoriteArticleIds, state.favoriteArticleIds);
      expect(restored.lastOpenedAtByArticleId, state.lastOpenedAtByArticleId);
    });

    test('historia ma ograniczony rozmiar', () {
      var state = ContentLibraryState.empty;
      for (var index = 0; index < ContentLibraryState.maxRecentArticles + 5; index++) {
        state = state.recordOpened(
          ArticleReference(moduleId: 'sleep', stageIndex: index),
          openedAt: DateTime.utc(2026, 1, 1).add(Duration(minutes: index)),
        );
      }

      expect(state.lastOpenedAtByArticleId,
          hasLength(ContentLibraryState.maxRecentArticles));
      expect(state.recentArticles().last.article.stageIndex, 5);
    });
  });

  test('zapisuje i odczytuje ulubione oraz historię offline', () async {
    final repository = ContentLibraryRepository();
    const article = ArticleReference(moduleId: 'nutrition', stageIndex: 2);
    final state = ContentLibraryState.empty
        .toggleFavorite(article)
        .recordOpened(article, openedAt: DateTime.utc(2026, 12, 12, 10));

    await repository.save(state);
    final restored = await repository.load();

    expect(restored.isFavorite(article), isTrue);
    expect(restored.recentArticles().single.article.id, article.id);
  });

  test('uszkodzony zapis nie blokuje dostępu do biblioteki', () async {
    SharedPreferences.setMockInitialValues({
      ContentLibraryRepository.storageKey: '{not-json',
    });
    final repository = ContentLibraryRepository();

    final state = await repository.load();

    expect(state.favoriteArticleIds, isEmpty);
    expect(state.lastOpenedAtByArticleId, isEmpty);
  });
}
