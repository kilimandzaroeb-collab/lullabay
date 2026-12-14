import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:lullabay/data/models/content_library.dart';
import 'package:lullabay/data/repositories/content_library_repository.dart';

final contentLibraryRepositoryProvider = Provider<ContentLibraryRepository>(
  (ref) => ContentLibraryRepository(),
);

final contentLibraryProvider =
    AsyncNotifierProvider<ContentLibraryNotifier, ContentLibraryState>(
  ContentLibraryNotifier.new,
);

class ContentLibraryNotifier extends AsyncNotifier<ContentLibraryState> {
  Future<void> _mutationQueue = Future<void>.value();

  @override
  Future<ContentLibraryState> build() {
    return ref.watch(contentLibraryRepositoryProvider).load();
  }

  Future<void> toggleFavorite(ArticleReference article) {
    return _queueMutation((current) => current.toggleFavorite(article));
  }

  Future<void> recordOpened(ArticleReference article, {DateTime? openedAt}) {
    return _queueMutation(
      (current) => current.recordOpened(
        article,
        openedAt: openedAt ?? DateTime.now(),
      ),
    );
  }

  Future<void> _queueMutation(
    ContentLibraryState Function(ContentLibraryState current) update,
  ) {
    final operation = _mutationQueue.then((_) async {
      final current = state.asData?.value ?? await future;
      final updated = update(current);
      state = AsyncData(updated);
      try {
        await ref.read(contentLibraryRepositoryProvider).save(updated);
      } catch (_) {
        state = AsyncData(current);
        rethrow;
      }
    });
    // A failed write is reported to its caller but does not poison later writes.
    _mutationQueue = operation.catchError((Object _) {});
    return operation;
  }
}
