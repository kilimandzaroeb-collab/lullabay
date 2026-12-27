import 'package:share_plus/share_plus.dart';

/// Opens the system share sheet only for text already shown in an in-app
/// preview. The caller must construct that preview with the redacting formatter.
class C11MemoryPlaceExportService {
  Future<ShareResultStatus> sharePreview(String previewText) async {
    final result = await SharePlus.instance.share(
      ShareParams(title: 'Wybrane wspomnienia z Lullabay', text: previewText),
    );
    return result.status;
  }
}
