import '../../domain/use_cases/c8_video_project_policy.dart';
import '../models/c8_video_project.dart';
import '../repositories/c8_video_project_repository.dart';
import 'c8_video_film_renderer.dart';

/// Coordinates local film rendering and the first-birthday draft rule.
class C8VideoProjectService {
  final C8VideoProjectRepository _repository;
  final C8VideoFilmRenderer _renderer;

  const C8VideoProjectService({
    required C8VideoProjectRepository repository,
    required C8VideoFilmRenderer renderer,
  }) : _repository = repository,
       _renderer = renderer;

  Future<C8VideoFilmDraft?> ensureBirthdayDraft({
    required DateTime? birthDate,
    required DateTime now,
  }) async {
    if (!C8VideoProjectPolicy.hasReachedFirstBirthday(
      birthDate: birthDate,
      now: now,
    )) {
      return null;
    }

    final project = await _repository.load();
    if (project.clips.isEmpty || project.birthdayDraftSuppressed) return null;
    if (project.filmDraft != null) return project.filmDraft;

    return createFilm(now: now);
  }

  /// Manually creates/refreshes a local draft from every saved clip in date
  /// order. It never opens a share sheet.
  Future<C8VideoFilmDraft> createFilm({required DateTime now}) async {
    final project = await _repository.load();
    if (project.clips.isEmpty) {
      throw StateError('Najpierw nagraj co najmniej jeden klip.');
    }

    final inputs = <C8VideoFilmInput>[];
    for (final clip in project.clips) {
      final file = await _repository.fileForClip(clip);
      inputs.add(
        C8VideoFilmInput(
          path: file.path,
          durationMilliseconds: clip.durationMilliseconds,
        ),
      );
    }

    final rendered = await _renderer.render(inputs);
    try {
      return await _repository.saveFilmDraft(
        sourcePath: rendered.path,
        sourceClipIds: project.orderedClipIds,
        createdAt: now,
      );
    } finally {
      if (await rendered.exists()) await rendered.delete();
    }
  }
}

/// A platform-neutral capture processor contract for the Android UI.
abstract interface class C8VideoCaptureProcessor {
  /// Validates that a recording has audio, trims it to at most one second, and
  /// stores the resulting clip in the local project.
  Future<C8VideoClip> processAndSave({
    required String capturedPath,
    required DateTime recordedAt,
  });
}
