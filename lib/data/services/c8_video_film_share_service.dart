import 'dart:ui';

import 'package:share_plus/share_plus.dart';

/// Shares a film only after the preview screen explicitly calls this service.
/// This hands the local file to Android's system chooser; it does not upload it.
class C8VideoFilmShareService {
  Future<ShareResultStatus> share(
    String filmPath, {
    Rect? sharePositionOrigin,
  }) async {
    final result = await SharePlus.instance.share(
      ShareParams(
        title: 'Udostępnij film z Lullabay',
        files: [XFile(filmPath, mimeType: 'video/mp4')],
        fileNameOverrides: const ['film-roku.mp4'],
        sharePositionOrigin: sharePositionOrigin,
      ),
    );
    return result.status;
  }
}
