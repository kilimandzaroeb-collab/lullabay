import 'dart:io';

import '../../domain/use_cases/c9_soothing_sound.dart';

/// Caches synthesized WAV loops in the app's private temporary directory.
/// No bundled recordings or network resources are used.
class C9GeneratedSoundRepository {
  final Future<Directory> Function() _directoryLoader;
  final C9SyntheticSoundGenerator _generator;
  final Map<C9SoundPreset, Future<File>> _pending = {};

  C9GeneratedSoundRepository({
    required Future<Directory> Function() directoryLoader,
    C9SyntheticSoundGenerator? generator,
  }) : _directoryLoader = directoryLoader,
       _generator = generator ?? C9SyntheticSoundGenerator();

  Future<File> fileFor(C9SoundPreset preset) {
    return _pending
        .putIfAbsent(preset, () => _loadOrCreate(preset))
        .whenComplete(() => _pending.remove(preset));
  }

  Future<File> _loadOrCreate(C9SoundPreset preset) async {
    final directory = await _directoryLoader();
    await directory.create(recursive: true);
    final file = File('${directory.path}/lullabay_c9_${preset.id}_v1.wav');
    if (await file.exists() && await file.length() > 44) return file;

    final temporary = File('${file.path}.tmp');
    final bytes = _generator.generateWav(preset);
    await temporary.writeAsBytes(bytes, flush: true);
    try {
      await temporary.rename(file.path);
    } on FileSystemException {
      if (await file.exists()) await file.delete();
      await temporary.rename(file.path);
    }
    return file;
  }
}
