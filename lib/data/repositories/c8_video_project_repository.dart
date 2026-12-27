import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../../domain/use_cases/c8_video_project_policy.dart';
import '../models/c8_video_project.dart';

/// Local app-private file store for C8. No network or shared-folder writes.
class C8VideoProjectRepository {
  final Future<Directory> Function() _directoryLoader;
  Future<void> _writeQueue = Future<void>.value();
  int _fileSequence = 0;

  C8VideoProjectRepository({
    required Future<Directory> Function() directoryLoader,
  }) : _directoryLoader = directoryLoader;

  Future<C8VideoProject> load() {
    return _exclusive(() async {
      final directory = await _getDirectory();
      return _readProject(directory);
    });
  }

  Future<File> fileForClip(C8VideoClip clip) async {
    final directory = await _getDirectory();
    return File('${directory.path}/${clip.fileName}');
  }

  Future<File?> fileForFilmDraft(C8VideoFilmDraft? draft) async {
    if (draft == null) return null;
    final directory = await _getDirectory();
    return File('${directory.path}/${draft.fileName}');
  }

  /// Copies a validated, trimmed source into private app storage and enforces
  /// one saved clip per local date. The caller retains responsibility for its
  /// temporary capture file.
  Future<C8VideoClip> saveClip({
    required String sourcePath,
    required DateTime recordedAt,
    required int durationMilliseconds,
  }) {
    return _exclusive(() async {
      if (durationMilliseconds < 1 ||
          durationMilliseconds > C8VideoClip.maximumDurationMilliseconds) {
        throw ArgumentError.value(
          durationMilliseconds,
          'durationMilliseconds',
          'Klip musi trwać maksymalnie 1 sekundę.',
        );
      }
      final source = File(sourcePath);
      if (!await source.exists() || await source.length() == 0) {
        throw FileSystemException('Nie znaleziono pliku nagrania.', sourcePath);
      }

      final directory = await _getDirectory();
      final current = await _readProject(directory);
      final localDateKey = C8VideoProjectPolicy.localDateKey(recordedAt);
      if (current.hasClipForLocalDate(localDateKey)) {
        throw C8VideoDailyLimitException(localDateKey);
      }

      late String id;
      late String fileName;
      late File target;
      do {
        id =
            '${localDateKey.replaceAll('-', '')}_${DateTime.now().microsecondsSinceEpoch}_${_fileSequence++}';
        fileName = 'clip_$id.mp4';
        target = File('${directory.path}/$fileName');
      } while (await target.exists());
      await source.copy(target.path);
      final sizeBytes = await target.length();
      final clip = C8VideoClip(
        id: id,
        recordedAt: recordedAt.toLocal(),
        localDateKey: localDateKey,
        fileName: fileName,
        durationMilliseconds: durationMilliseconds,
        sizeBytes: sizeBytes,
      );
      final clips = [...current.clips, clip]
        ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
      final next = C8VideoProject(clips: clips);

      try {
        await _deleteDraftFile(directory, current.filmDraft);
        await _writeProject(directory, next);
      } catch (_) {
        if (await target.exists()) await target.delete();
        rethrow;
      }
      return clip;
    });
  }

  /// Deleting a source clip also removes the compiled draft because it could
  /// still contain that clip. The daily slot becomes available again.
  Future<bool> deleteClip(String clipId) {
    return _exclusive(() async {
      final directory = await _getDirectory();
      final current = await _readProject(directory);
      final clipIndex = current.clips.indexWhere((item) => item.id == clipId);
      if (clipIndex < 0) return false;
      final clip = current.clips[clipIndex];

      final clipFile = File('${directory.path}/${clip.fileName}');
      if (await clipFile.exists()) await clipFile.delete();
      await _deleteDraftFile(directory, current.filmDraft);
      final next = C8VideoProject(
        clips: current.clips.where((item) => item.id != clipId).toList(),
      );
      await _writeProject(directory, next);
      return true;
    });
  }

  Future<bool> deleteFilmDraft() {
    return _exclusive(() async {
      final directory = await _getDirectory();
      final current = await _readProject(directory);
      if (current.filmDraft == null) return false;
      await _deleteDraftFile(directory, current.filmDraft);
      await _writeProject(
        directory,
        C8VideoProject(clips: current.clips, birthdayDraftSuppressed: true),
      );
      return true;
    });
  }

  /// Stores a freshly rendered film only if its source list still matches the
  /// current project. This prevents a stale render from reintroducing deleted
  /// footage after a concurrent user action.
  Future<C8VideoFilmDraft> saveFilmDraft({
    required String sourcePath,
    required List<String> sourceClipIds,
    required DateTime createdAt,
  }) {
    return _exclusive(() async {
      if (sourceClipIds.isEmpty) {
        throw ArgumentError.value(
          sourceClipIds,
          'sourceClipIds',
          'Nie ma klipów do połączenia.',
        );
      }
      final source = File(sourcePath);
      if (!await source.exists() || await source.length() == 0) {
        throw FileSystemException(
          'Nie znaleziono wygenerowanego filmu.',
          sourcePath,
        );
      }

      final directory = await _getDirectory();
      final current = await _readProject(directory);
      if (!_sameIds(current.orderedClipIds, sourceClipIds)) {
        throw StateError(
          'Lista klipów zmieniła się podczas przygotowywania filmu. Spróbuj ponownie.',
        );
      }

      late String fileName;
      late File target;
      do {
        fileName =
            'film_${DateTime.now().microsecondsSinceEpoch}_${_fileSequence++}.mp4';
        target = File('${directory.path}/$fileName');
      } while (await target.exists());
      await source.copy(target.path);
      final draft = C8VideoFilmDraft(
        fileName: fileName,
        createdAt: createdAt.toLocal(),
        sourceClipIds: sourceClipIds,
        sizeBytes: await target.length(),
      );
      try {
        await _deleteDraftFile(directory, current.filmDraft);
        await _writeProject(
          directory,
          C8VideoProject(clips: current.clips, filmDraft: draft),
        );
      } catch (_) {
        if (await target.exists()) await target.delete();
        rethrow;
      }
      return draft;
    });
  }

  /// Removes the complete local project, including source clips, draft video,
  /// and its manifest. No other app data is touched.
  Future<void> deleteProject() {
    return _exclusive(() async {
      final directory = await _directoryLoader();
      if (await directory.exists()) await directory.delete(recursive: true);
    });
  }

  Future<Directory> _getDirectory() async {
    final directory = await _directoryLoader();
    await directory.create(recursive: true);
    return directory;
  }

  Future<C8VideoProject> _readProject(Directory directory) async {
    final manifest = File('${directory.path}/project_v1.json');
    if (!await manifest.exists()) {
      final empty = C8VideoProject();
      await _cleanupOrphanedMedia(directory, empty);
      return empty;
    }

    final decoded = jsonDecode(await manifest.readAsString());
    if (decoded is! Map<String, dynamic> || decoded['version'] != 1) {
      throw const FormatException('Nieobsługiwany format projektu wideo.');
    }
    final rawClips = decoded['clips'];
    if (rawClips is! List) {
      throw const FormatException('Nieprawidłowa lista klipów projektu wideo.');
    }

    var changed = false;
    final birthdayDraftSuppressed = decoded['birthdayDraftSuppressed'] == true;
    final clips = <C8VideoClip>[];
    for (final rawClip in rawClips) {
      try {
        if (rawClip is! Map<String, dynamic>) {
          changed = true;
          continue;
        }
        final clip = C8VideoClip.fromJson(rawClip);
        final file = File('${directory.path}/${clip.fileName}');
        if (!await file.exists() || await file.length() == 0) {
          changed = true;
          continue;
        }
        clips.add(clip);
      } catch (_) {
        changed = true;
      }
    }
    clips.sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
    final seenLocalDates = <String>{};
    clips.removeWhere((clip) {
      final duplicateDay = !seenLocalDates.add(clip.localDateKey);
      if (duplicateDay) changed = true;
      return duplicateDay;
    });

    C8VideoFilmDraft? draft;
    final rawDraft = decoded['filmDraft'];
    if (rawDraft != null) {
      try {
        if (rawDraft is! Map<String, dynamic>) {
          changed = true;
        } else {
          final parsed = C8VideoFilmDraft.fromJson(rawDraft);
          final file = File('${directory.path}/${parsed.fileName}');
          final isCurrent =
              await file.exists() &&
              await file.length() > 0 &&
              _sameIds(
                clips.map((clip) => clip.id).toList(),
                parsed.sourceClipIds,
              );
          if (!isCurrent) {
            changed = true;
            if (await file.exists()) await file.delete();
          } else {
            draft = parsed;
          }
        }
      } catch (_) {
        changed = true;
      }
    }

    final project = C8VideoProject(
      clips: clips,
      filmDraft: draft,
      birthdayDraftSuppressed: birthdayDraftSuppressed,
    );
    if (changed) await _writeProject(directory, project);
    await _cleanupOrphanedMedia(directory, project);
    return project;
  }

  Future<void> _cleanupOrphanedMedia(
    Directory directory,
    C8VideoProject project,
  ) async {
    final retained = <String>{
      ...project.clips.map((clip) => clip.fileName),
      if (project.filmDraft != null) project.filmDraft!.fileName,
    };
    await for (final entity in directory.list(followLinks: false)) {
      if (entity is! File) continue;
      final name = entity.uri.pathSegments.last;
      final isManagedVideo =
          (name.startsWith('clip_') || name.startsWith('film_')) &&
          name.endsWith('.mp4');
      if (isManagedVideo && !retained.contains(name)) {
        try {
          await entity.delete();
        } catch (_) {
          // Leave unreferenced data inaccessible to the UI if the OS refuses
          // deletion; a later project load will try cleanup again.
        }
      }
    }
    final abandonedManifest = File('${directory.path}/project_v1.json.tmp');
    if (await abandonedManifest.exists()) {
      try {
        await abandonedManifest.delete();
      } catch (_) {
        // Keep the valid manifest as source of truth.
      }
    }
  }

  Future<void> _writeProject(
    Directory directory,
    C8VideoProject project,
  ) async {
    await directory.create(recursive: true);
    final manifest = File('${directory.path}/project_v1.json');
    final temporary = File('${manifest.path}.tmp');
    final payload = jsonEncode({
      'version': 1,
      'clips': project.clips.map((clip) => clip.toJson()).toList(),
      'filmDraft': project.filmDraft?.toJson(),
      'birthdayDraftSuppressed': project.birthdayDraftSuppressed,
    });
    await temporary.writeAsString(payload, flush: true);
    try {
      await temporary.rename(manifest.path);
    } on FileSystemException {
      if (await manifest.exists()) await manifest.delete();
      await temporary.rename(manifest.path);
    }
  }

  Future<void> _deleteDraftFile(
    Directory directory,
    C8VideoFilmDraft? draft,
  ) async {
    if (draft == null) return;
    final file = File('${directory.path}/${draft.fileName}');
    if (await file.exists()) await file.delete();
  }

  bool _sameIds(List<String> first, List<String> second) {
    if (first.length != second.length) return false;
    for (var index = 0; index < first.length; index++) {
      if (first[index] != second[index]) return false;
    }
    return true;
  }

  Future<T> _exclusive<T>(Future<T> Function() operation) {
    final completer = Completer<T>();
    final previous = _writeQueue;
    _writeQueue = () async {
      try {
        await previous;
        completer.complete(await operation());
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    }();
    return completer.future;
  }
}

class C8VideoDailyLimitException implements Exception {
  final String localDateKey;

  const C8VideoDailyLimitException(this.localDateKey);

  @override
  String toString() => 'A clip is already saved for $localDateKey.';
}
