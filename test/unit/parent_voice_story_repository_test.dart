import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lullabay/data/models/parent_voice_story.dart';
import 'package:lullabay/data/repositories/parent_voice_story_repository.dart';

void main() {
  late Directory root;
  late ParentVoiceStoryRepository repository;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('parent-voice-stories-test-');
    repository = ParentVoiceStoryRepository(
      rootPathProvider: () async => root.path,
    );
  });

  tearDown(() async {
    if (await root.exists()) await root.delete(recursive: true);
  });

  ParentVoiceStory story({String id = 'recording_1', DateTime? createdAt}) =>
      ParentVoiceStory(
        id: id,
        title: 'Bajka testowa',
        storyText: 'Własny tekst użytkownika.',
        audioFileName: ParentVoiceStoryRepository.audioFileNameForId(id),
        createdAt: createdAt ?? DateTime.utc(2026, 12, 12),
        durationMilliseconds: 45000,
      );

  Future<void> createAudioFile(ParentVoiceStory entry) async {
    final path = await repository.pathForRecording(entry.id);
    await File(path).writeAsBytes([0x00, 0x01, 0x02]);
  }

  test('stores metadata locally and resolves only a safe audio path', () async {
    final entry = story();
    await createAudioFile(entry);
    await repository.add(entry);

    final loaded = await repository.list();
    expect(loaded.single.toJson(), entry.toJson());
    expect(
      await repository.audioPath(loaded.single),
      endsWith('story_recording_1.m4a'),
    );
  });

  test('sorts newest first', () async {
    final older = story(id: 'older', createdAt: DateTime.utc(2026, 12, 1));
    final newer = story(id: 'newer', createdAt: DateTime.utc(2026, 12, 11));
    await createAudioFile(older);
    await createAudioFile(newer);
    await repository.add(older);
    await repository.add(newer);

    expect((await repository.list()).map((entry) => entry.id), [
      'newer',
      'older',
    ]);
  });

  test('delete removes both index entry and audio file', () async {
    final entry = story();
    await createAudioFile(entry);
    await repository.add(entry);
    final audioPath = await repository.audioPath(entry);

    await repository.delete(entry);

    expect(await repository.list(), isEmpty);
    expect(await File(audioPath).exists(), isFalse);
  });

  test(
    'refuses path traversal, missing audio, and an empty audio file',
    () async {
      await expectLater(
        repository.pathForRecording('../outside'),
        throwsArgumentError,
      );
      await expectLater(repository.add(story()), throwsStateError);

      final emptyStory = story(id: 'empty');
      final emptyPath = await repository.pathForRecording(emptyStory.id);
      await File(emptyPath).create(recursive: true);
      await expectLater(repository.add(emptyStory), throwsStateError);
    },
  );

  test('discards an abandoned recording file without indexing it', () async {
    final entry = story();
    await createAudioFile(entry);
    final path = await repository.pathForRecording(entry.id);

    await repository.discardUnindexedAudio(entry.audioFileName);

    expect(await File(path).exists(), isFalse);
    expect(await repository.list(), isEmpty);
  });
}
