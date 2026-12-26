import 'dart:ui';

import 'package:share_plus/share_plus.dart';

/// Opens the OS share sheet for a local recording. This app does not upload
/// anything; a copy leaves the app only if the user selects a destination.
class ParentVoiceStoryExportService {
  Future<ShareResultStatus> shareAudio(
    String audioPath, {
    Rect? sharePositionOrigin,
  }) async {
    final result = await SharePlus.instance.share(
      ShareParams(
        title: 'Eksport nagrania bajki',
        files: [XFile(audioPath, mimeType: 'audio/mp4')],
        fileNameOverrides: const ['bajka.m4a'],
        sharePositionOrigin: sharePositionOrigin,
      ),
    );
    return result.status;
  }
}
