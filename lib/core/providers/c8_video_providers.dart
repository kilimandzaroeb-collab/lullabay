import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../data/repositories/c8_video_project_repository.dart';
import '../../data/services/c8_pro_video_capture_processor.dart';
import '../../data/services/c8_pro_video_editor_film_renderer.dart';
import '../../data/services/c8_video_project_service.dart';

final c8VideoProjectRepositoryProvider = Provider<C8VideoProjectRepository>(
  (ref) => C8VideoProjectRepository(
    directoryLoader: () async {
      final documents = await getApplicationDocumentsDirectory();
      return Directory('${documents.path}/c8_video_year');
    },
  ),
);

final c8VideoProjectProvider = FutureProvider((ref) {
  return ref.watch(c8VideoProjectRepositoryProvider).load();
});

final c8VideoFilmRendererProvider = Provider<ProVideoEditorFilmRenderer>(
  (ref) => ProVideoEditorFilmRenderer(),
);

final c8VideoProjectServiceProvider = Provider<C8VideoProjectService>((ref) {
  return C8VideoProjectService(
    repository: ref.watch(c8VideoProjectRepositoryProvider),
    renderer: ref.watch(c8VideoFilmRendererProvider),
  );
});

final c8VideoCaptureProcessorProvider =
    Provider<ProVideoEditorCaptureProcessor>((ref) {
      return ProVideoEditorCaptureProcessor(
        repository: ref.watch(c8VideoProjectRepositoryProvider),
      );
    });
