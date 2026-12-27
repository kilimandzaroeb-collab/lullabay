import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

import 'c8_video_capture_exception.dart';
import 'c8_video_film_renderer.dart';

/// Android implementation using the package's local Media3-based rendering.
class ProVideoEditorFilmRenderer implements C8VideoFilmRenderer {
  final Future<Directory> Function() _temporaryDirectoryLoader;

  ProVideoEditorFilmRenderer({
    Future<Directory> Function()? temporaryDirectoryLoader,
  }) : _temporaryDirectoryLoader =
           temporaryDirectoryLoader ?? getTemporaryDirectory;

  @override
  Future<File> render(List<C8VideoFilmInput> inputs) async {
    if (inputs.isEmpty) {
      throw ArgumentError.value(inputs, 'inputs', 'Brak klipów do połączenia.');
    }

    final temporaryDirectory = await _temporaryDirectoryLoader();
    final output = File(
      '${temporaryDirectory.path}/lullabay_c8_${DateTime.now().microsecondsSinceEpoch}.mp4',
    );
    try {
      final segments = inputs
          .map(
            (input) => VideoSegment(
              video: EditorVideo.file(input.path),
              startTime: Duration.zero,
              endTime: Duration(milliseconds: input.durationMilliseconds),
            ),
          )
          .toList(growable: false);
      final renderData = VideoRenderData(
        videoSegments: segments,
        outputFormat: VideoOutputFormat.mp4,
        enableAudio: true,
        shouldOptimizeForNetworkUse: false,
      );
      await ProVideoEditor.instance.renderVideoToFile(output.path, renderData);
      if (!await output.exists() || await output.length() == 0) {
        throw const C8VideoCaptureException(
          'Nie udało się przygotować lokalnego szkicu filmu.',
        );
      }
      final hasAudio = await ProVideoEditor.instance.hasAudioTrack(
        EditorVideo.file(output.path),
      );
      if (!hasAudio) {
        throw const C8VideoCaptureException(
          'W szkicu nie ma ścieżki dźwiękowej. Sprawdź zgodę na mikrofon i spróbuj ponownie.',
        );
      }
      return output;
    } catch (_) {
      if (await output.exists()) await output.delete();
      rethrow;
    }
  }
}
