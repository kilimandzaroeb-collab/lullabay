import 'dart:io';

import 'package:lullabay/data/models/c8_video_project.dart';
import 'package:lullabay/data/repositories/c8_video_project_repository.dart';
import 'package:lullabay/data/services/c8_video_film_renderer.dart';
import 'package:lullabay/data/services/c8_video_project_service.dart';
import 'package:test/test.dart';

void main() {
  late Directory temporaryDirectory;
  late Directory projectDirectory;
  late C8VideoProjectRepository repository;
  late _FakeFilmRenderer renderer;
  late C8VideoProjectService service;
  late File captureFile;

  setUp(() async {
    temporaryDirectory = await Directory.systemTemp.createTemp(
      'c8-service-test-',
    );
    projectDirectory = Directory('${temporaryDirectory.path}/project');
    repository = C8VideoProjectRepository(
      directoryLoader: () async => projectDirectory,
    );
    renderer = _FakeFilmRenderer(temporaryDirectory);
    service = C8VideoProjectService(repository: repository, renderer: renderer);
    captureFile = File('${temporaryDirectory.path}/capture.mp4');
    await captureFile.writeAsBytes([1, 2, 3]);
  });

  tearDown(() async {
    if (await temporaryDirectory.exists()) {
      await temporaryDirectory.delete(recursive: true);
    }
  });

  test(
    'creates one birthday draft after age one and refreshes when clips change',
    () async {
      final firstClip = await _saveClip(
        repository,
        captureFile,
        DateTime(2025, 4, 10),
      );
      final birthDate = DateTime(2025, 4, 10);

      expect(
        await service.ensureBirthdayDraft(
          birthDate: birthDate,
          now: DateTime(2026, 4, 9, 23, 59),
        ),
        isNull,
      );
      expect(renderer.renderCount, 0);

      final firstDraft = await service.ensureBirthdayDraft(
        birthDate: birthDate,
        now: DateTime(2026, 4, 10),
      );
      expect(firstDraft, isNotNull);
      expect(firstDraft!.sourceClipIds, [firstClip.id]);
      expect(renderer.renderCount, 1);

      final sameDraft = await service.ensureBirthdayDraft(
        birthDate: birthDate,
        now: DateTime(2026, 4, 11),
      );
      expect(sameDraft?.fileName, firstDraft.fileName);
      expect(renderer.renderCount, 1);

      await repository.deleteFilmDraft();
      expect(
        await service.ensureBirthdayDraft(
          birthDate: birthDate,
          now: DateTime(2026, 4, 11, 12),
        ),
        isNull,
      );
      expect(renderer.renderCount, 1);

      final secondClip = await _saveClip(
        repository,
        captureFile,
        DateTime(2025, 4, 11),
      );
      expect((await repository.load()).filmDraft, isNull);

      final updatedDraft = await service.ensureBirthdayDraft(
        birthDate: birthDate,
        now: DateTime(2026, 4, 12),
      );
      expect(updatedDraft?.sourceClipIds, [firstClip.id, secondClip.id]);
      expect(renderer.renderCount, 2);
    },
  );

  test(
    'does not render without a birth date or before the first birthday',
    () async {
      await _saveClip(repository, captureFile, DateTime(2025, 4, 10));

      expect(
        await service.ensureBirthdayDraft(birthDate: null, now: DateTime(2027)),
        isNull,
      );
      expect(
        await service.ensureBirthdayDraft(
          birthDate: DateTime(2025, 4, 10),
          now: DateTime(2026, 4, 9),
        ),
        isNull,
      );
      expect(renderer.renderCount, 0);
    },
  );

  test(
    'manual film creation does not need a birth date or open sharing',
    () async {
      final clip = await _saveClip(
        repository,
        captureFile,
        DateTime(2026, 12, 12),
      );

      final draft = await service.createFilm(now: DateTime(2026, 12, 12, 15));

      expect(draft.sourceClipIds, [clip.id]);
      expect(renderer.renderCount, 1);
      expect(
        await (await repository.fileForFilmDraft(draft))!.exists(),
        isTrue,
      );
    },
  );
}

Future<C8VideoClip> _saveClip(
  C8VideoProjectRepository repository,
  File captureFile,
  DateTime recordedAt,
) {
  return repository.saveClip(
    sourcePath: captureFile.path,
    recordedAt: recordedAt,
    durationMilliseconds: 1000,
  );
}

class _FakeFilmRenderer implements C8VideoFilmRenderer {
  final Directory _directory;
  int renderCount = 0;

  _FakeFilmRenderer(this._directory);

  @override
  Future<File> render(List<C8VideoFilmInput> inputs) async {
    renderCount++;
    expect(inputs, isNotEmpty);
    for (final input in inputs) {
      expect(await File(input.path).exists(), isTrue);
      expect(input.durationMilliseconds, inInclusiveRange(1, 1000));
    }
    final output = File('${_directory.path}/render-$renderCount.mp4');
    await output.writeAsBytes([renderCount, 8, 9]);
    return output;
  }
}
