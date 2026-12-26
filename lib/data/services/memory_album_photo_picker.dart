import 'package:image_picker/image_picker.dart';

/// User-initiated local photo selection for the memory-album composer.
abstract interface class MemoryAlbumPhotoPicker {
  Future<List<XFile>> pickImages({required int limit});
  Future<List<XFile>> retrieveLostImages();
}

class SystemMemoryAlbumPhotoPicker implements MemoryAlbumPhotoPicker {
  final ImagePicker _picker;

  SystemMemoryAlbumPhotoPicker({ImagePicker? picker})
    : _picker = picker ?? ImagePicker();

  static const _maxDimension = 1800.0;
  static const _imageQuality = 86;

  @override
  Future<List<XFile>> pickImages({required int limit}) async {
    if (limit <= 0) return const [];
    if (limit == 1) {
      final image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: _maxDimension,
        maxHeight: _maxDimension,
        imageQuality: _imageQuality,
      );
      return image == null ? const [] : [image];
    }

    return _picker.pickMultiImage(
      maxWidth: _maxDimension,
      maxHeight: _maxDimension,
      imageQuality: _imageQuality,
      limit: limit,
    );
  }

  @override
  Future<List<XFile>> retrieveLostImages() async {
    final result = await _picker.retrieveLostData();
    if (result.exception != null) {
      throw result.exception!;
    }
    return result.files ?? const [];
  }
}
