import '../models/parent_voice_story.dart';

typedef ParentVoiceStoryRootPathProvider = Future<String> Function();

/// Browser builds deliberately do not persist microphone recordings. A web
/// implementation needs a separately reviewed IndexedDB lifecycle and export
/// flow rather than pretending a transient blob is durable local storage.
class ParentVoiceStoryRepository {
  ParentVoiceStoryRepository({
    ParentVoiceStoryRootPathProvider? rootPathProvider,
  });

  bool get isSupported => false;

  static String audioFileNameForId(String id) {
    if (!RegExp(r'^[a-zA-Z0-9_-]{1,80}$').hasMatch(id)) {
      throw ArgumentError.value(id, 'id');
    }
    return 'story_$id.m4a';
  }

  Future<List<ParentVoiceStory>> list() async => const [];

  Future<String> pathForRecording(String id) => Future.error(
    UnsupportedError('Lokalne nagrania nie są obsługiwane w przeglądarce.'),
  );

  Future<void> add(ParentVoiceStory story) => Future.error(
    UnsupportedError('Lokalne nagrania nie są obsługiwane w przeglądarce.'),
  );

  Future<String> audioPath(ParentVoiceStory story) => Future.error(
    UnsupportedError('Lokalne nagrania nie są obsługiwane w przeglądarce.'),
  );

  Future<void> delete(ParentVoiceStory story) => Future.error(
    UnsupportedError('Lokalne nagrania nie są obsługiwane w przeglądarce.'),
  );

  Future<void> discardUnindexedAudio(String fileName) => Future.error(
    UnsupportedError('Lokalne nagrania nie są obsługiwane w przeglądarce.'),
  );
}
