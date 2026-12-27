import 'dart:io';

import 'package:lullabay/data/models/c8_video_project.dart';
import 'package:lullabay/data/repositories/c8_video_project_repository.dart';
import 'package:test/test.dart';

void main() {
  late Directory temporaryDirectory;
  late Directory projectDirectory;
  late C8VideoProjectRepository repository;
  late File captureFile;

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'c8-video-test-',
    );
    projectDirectory = Directory('${temporaryDirectory.path}/private-project');
    repository = C8VideoProjectRepository(
      directoryLoader: () async => projectDirectory,
    );
    captureFile = File('${temporaryDirectory.path}/capture.mp4');
    await captureFile.writeAsBytes([1, 2, 3, 4]);
  });

  tearDown(() async {
    if (await temporaryDirectory.exists()) {
      await temporaryDirectory.delete(recursive: true);
    }
  });

  test('stores clips locally and enforces one clip per local date', () async {
    final recordedAt = DateTime(2026, 12, 12, 12);
    final first = await repository.saveClip(
      sourcePath: captureFile.path,
      recordedAt: recordedAt,
      durationMilliseconds: 1000,
    );

    expect(first.localDateKey, '2026-12-12');
    expect(first.durationMilliseconds, 1000);
    expect(await (await repository.fileForClip(first)).exists(), isTrue);
    expect((await repository.load()).clips.map((clip) => clip.id), [first.id]);

    await expectLater(
      repository.saveClip(
        sourcePath: captureFile.path,
        recordedAt: DateTime(2026, 12, 12, 23, 59),
        durationMilliseconds: 900,
      ),
      throwsA(isA<C8VideoDailyLimitException>()),
    );

    final nextDay = await repository.saveClip(
      sourcePath: captureFile.path,
      recordedAt: DateTime(2026, 12, 13),
      durationMilliseconds: 800,
    );
    expect((await repository.load()).clips.map((clip) => clip.id), [
      first.id,
      nextDay.id,
    ]);
  });

  test('cleans orphaned managed media and stale manifest temp files', () async {
    await projectDirectory.create(recursive: true);
    final orphanClip = File('${projectDirectory.path}/clip_orphan.mp4');
    final orphanFilm = File('${projectDirectory.path}/film_orphan.mp4');
    final unrelated = File('${projectDirectory.path}/notes.mp4');
    final temporaryManifest = File(
      '${projectDirectory.path}/project_v1.json.tmp',
    );
    await orphanClip.writeAsBytes([1]);
    await orphanFilm.writeAsBytes([2]);
    await unrelated.writeAsBytes([3]);
    await temporaryManifest.writeAsString('partial');

    await repository.load();

    expect(await orphanClip.exists(), isFalse);
    expect(await orphanFilm.exists(), isFalse);
    expect(await unrelated.exists(), isTrue);
    expect(await temporaryManifest.exists(), isFalse);
  });

  test('rejects a clip longer than one second before persisting it', () async {
    await expectLater(
      repository.saveClip(
        sourcePath: captureFile.path,
        recordedAt: DateTime(2026, 12, 12),
        durationMilliseconds: 1001,
      ),
      throwsArgumentError,
    );
    expect((await repository.load()).clips, isEmpty);
  });

  test('deleting a clip frees its day and deletes the old film', () async {
    final clip = await repository.saveClip(
      sourcePath: captureFile.path,
      recordedAt: DateTime(2026, 12, 12, 9),
      durationMilliseconds: 950,
    );
    final renderedFile = File('${temporaryDirectory.path}/rendered.mp4');
    await renderedFile.writeAsBytes([5, 6, 7]);
    final draft = await repository.saveFilmDraft(
      sourcePath: renderedFile.path,
      sourceClipIds: [clip.id],
      createdAt: DateTime(2026, 12, 12, 10),
    );
    final storedDraft = await repository.fileForFilmDraft(draft);
    expect(await storedDraft!.exists(), isTrue);

    expect(await repository.deleteClip(clip.id), isTrue);
    expect(await storedDraft.exists(), isFalse);
    expect((await repository.load()).clips, isEmpty);
    expect((await repository.load()).filmDraft, isNull);

    final replacement = await repository.saveClip(
      sourcePath: captureFile.path,
      recordedAt: DateTime(2026, 12, 12, 16),
      durationMilliseconds: 700,
    );
    expect(replacement.localDateKey, clip.localDateKey);
  });

  test(
    'manual draft deletion suppresses auto-recreation until clips change',
    () async {
      final first = await repository.saveClip(
        sourcePath: captureFile.path,
        recordedAt: DateTime(2026, 12, 12, 9),
        durationMilliseconds: 1000,
      );
      final renderedFile = File('${temporaryDirectory.path}/draft.mp4');
      await renderedFile.writeAsBytes([3, 4, 5]);
      await repository.saveFilmDraft(
        sourcePath: renderedFile.path,
        sourceClipIds: [first.id],
        createdAt: DateTime(2026, 12, 12, 10),
      );

      expect(await repository.deleteFilmDraft(), isTrue);
      var project = await repository.load();
      expect(project.filmDraft, isNull);
      expect(project.birthdayDraftSuppressed, isTrue);

      await repository.saveClip(
        sourcePath: captureFile.path,
        recordedAt: DateTime(2026, 12, 13),
        durationMilliseconds: 900,
      );
      project = await repository.load();
      expect(project.birthdayDraftSuppressed, isFalse);
    },
  );

  test(
    'deleting the whole project removes only its private directory',
    () async {
      await repository.saveClip(
        sourcePath: captureFile.path,
        recordedAt: DateTime(2026, 12, 12),
        durationMilliseconds: 1000,
      );
      expect(await projectDirectory.exists(), isTrue);

      await repository.deleteProject();

      expect(await projectDirectory.exists(), isFalse);
      expect(await captureFile.exists(), isTrue);
    },
  );

  test('rejects unsafe file names from project metadata', () {
    expect(
      () => C8VideoClip(
        id: 'clip_1',
        recordedAt: DateTime(2026, 12, 12),
        localDateKey: '2026-12-12',
        fileName: '../outside.mp4',
        durationMilliseconds: 1000,
        sizeBytes: 4,
      ),
      throwsArgumentError,
    );
  });
}
