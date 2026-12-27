import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

import '../../domain/use_cases/c8_video_project_policy.dart';
import '../models/c8_video_project.dart';
import '../repositories/c8_video_project_repository.dart';
import 'c8_video_capture_exception.dart';
import 'c8_video_project_service.dart';

/// Validates audio and writes only a locally trimmed, <=1-second MP4 clip.
class ProVideoEditorCaptureProcessor implements C8VideoCaptureProcessor {
  final C8VideoProjectRepository _repository;
  final Future<Directory> Function() _temporaryDirectoryLoader;

  ProVideoEditorCaptureProcessor({
    required C8VideoProjectRepository repository,
    Future<Directory> Function()? temporaryDirectoryLoader,
  }) : _repository = repository,
       _temporaryDirectoryLoader =
           temporaryDirectoryLoader ?? getTemporaryDirectory;

  @override
  Future<C8VideoClip> processAndSave({
    required String capturedPath,
    required DateTime recordedAt,
  }) async {
    final capturedFile = File(capturedPath);
    File? normalizedFile;
    try {
      if (!await capturedFile.exists() || await capturedFile.length() == 0) {
        throw const C8VideoCaptureException(
          'Nie znaleziono nagrania. Spróbuj jeszcze raz.',
        );
      }

      final source = EditorVideo.file(capturedPath);
      final metadata = await ProVideoEditor.instance.getMetadata(source);
      if (metadata.duration <= Duration.zero) {
        throw const C8VideoCaptureException(
          'Nie udało się odczytać czasu nagrania.',
        );
      }
      if (!await ProVideoEditor.instance.hasAudioTrack(source)) {
        throw const C8VideoCaptureException(
          'Nie zapisano klipu, bo nie ma dźwięku. Zezwól aplikacji na mikrofon i nagraj ponownie.',
        );
      }

      final sourceDuration = metadata.duration;
      final trimDuration =
          sourceDuration > C8VideoProjectPolicy.maximumClipDuration
          ? C8VideoProjectPolicy.maximumClipDuration
          : sourceDuration;
      final temporaryDirectory = await _temporaryDirectoryLoader();
      normalizedFile = File(
        '${temporaryDirectory.path}/lullabay_c8_clip_${DateTime.now().microsecondsSinceEpoch}.mp4',
      );
      await ProVideoEditor.instance.renderVideoToFile(
        normalizedFile.path,
        VideoRenderData(
          videoSegments: [
            VideoSegment(
              video: source,
              startTime: Duration.zero,
              endTime: trimDuration,
            ),
          ],
          outputFormat: VideoOutputFormat.mp4,
          enableAudio: true,
          shouldOptimizeForNetworkUse: false,
        ),
      );
      if (!await normalizedFile.exists() ||
          await normalizedFile.length() == 0) {
        throw const C8VideoCaptureException(
          'Nie udało się przygotować klipu do zapisu.',
        );
      }

      final normalizedSource = EditorVideo.file(normalizedFile.path);
      final normalizedMetadata = await ProVideoEditor.instance.getMetadata(
        normalizedSource,
      );
      if (!C8VideoProjectPolicy.isValidClipDuration(
        normalizedMetadata.duration,
      )) {
        throw const C8VideoCaptureException(
          'Klip przekracza limit 1 sekundy. Nie został zapisany; spróbuj ponownie.',
        );
      }
      if (!await ProVideoEditor.instance.hasAudioTrack(normalizedSource)) {
        throw const C8VideoCaptureException(
          'Nie udało się zachować dźwięku w klipie. Nie został on zapisany.',
        );
      }

      return await _repository.saveClip(
        sourcePath: normalizedFile.path,
        recordedAt: recordedAt,
        durationMilliseconds: normalizedMetadata.duration.inMilliseconds,
      );
    } on C8VideoDailyLimitException {
      rethrow;
    } on C8VideoCaptureException {
      rethrow;
    } catch (_) {
      throw const C8VideoCaptureException(
        'Nie udało się przygotować klipu lokalnie. Spróbuj ponownie.',
      );
    } finally {
      if (normalizedFile != null && await normalizedFile.exists()) {
        await normalizedFile.delete();
      }
      if (await capturedFile.exists()) await capturedFile.delete();
    }
  }
}
