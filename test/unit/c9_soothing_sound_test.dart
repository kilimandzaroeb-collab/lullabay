import 'dart:io';
import 'dart:typed_data';

import 'package:lullabay/data/repositories/c9_generated_sound_repository.dart';
import 'package:lullabay/domain/use_cases/c9_soothing_sound.dart';
import 'package:test/test.dart';

void main() {
  final generator = C9SyntheticSoundGenerator();

  group('C9SyntheticSoundGenerator', () {
    for (final preset in C9SoundPreset.values) {
      test('creates bounded 16-bit mono WAV for ${preset.name}', () {
        final bytes = generator.generateWav(
          preset,
          durationSeconds: 1,
          seed: 42,
        );
        final header = ByteData.sublistView(bytes);

        expect(_ascii(bytes, 0, 4), 'RIFF');
        expect(_ascii(bytes, 8, 4), 'WAVE');
        expect(_ascii(bytes, 12, 4), 'fmt ');
        expect(header.getUint16(20, Endian.little), 1);
        expect(header.getUint16(22, Endian.little), 1);
        expect(header.getUint32(24, Endian.little), 16000);
        expect(header.getUint16(34, Endian.little), 16);
        expect(_ascii(bytes, 36, 4), 'data');
        expect(bytes.length, 44 + 16000 * 2);
        expect(header.getUint32(40, Endian.little), 16000 * 2);

        var largestSample = 0;
        for (var offset = 44; offset < bytes.length; offset += 2) {
          final sample = header.getInt16(offset, Endian.little).abs();
          if (sample > largestSample) largestSample = sample;
        }
        expect(largestSample, greaterThan(0));
        expect(
          largestSample,
          lessThanOrEqualTo(
            (C9SyntheticSoundGenerator.maximumPeak * 32767).ceil(),
          ),
        );
      });
    }

    test('rejects a zero-length or oversized loop', () {
      expect(
        () =>
            generator.generateWav(C9SoundPreset.whiteNoise, durationSeconds: 0),
        throwsRangeError,
      );
      expect(
        () => generator.generateWav(
          C9SoundPreset.whiteNoise,
          durationSeconds: C9SyntheticSoundGenerator.maximumSegmentSeconds + 1,
        ),
        throwsRangeError,
      );
    });
  });

  group('C9PlaybackPolicy', () {
    test('defaults to 15 minutes and exposes finite timer choices', () {
      expect(C9PlaybackPolicy.defaultDuration, const Duration(minutes: 15));
      expect(C9PlaybackPolicy.fadeDuration, const Duration(seconds: 30));
      expect(
        C9PlaybackPolicy.isAllowed(C9PlaybackPolicy.defaultDuration),
        isTrue,
      );
      expect(C9PlaybackPolicy.isAllowed(Duration.zero), isFalse);
    });

    test('fades linearly only during the last 30 seconds', () {
      expect(C9PlaybackPolicy.fadeMultiplier(const Duration(seconds: 31)), 1);
      expect(
        C9PlaybackPolicy.fadeMultiplier(const Duration(seconds: 15)),
        closeTo(0.5, 0.0001),
      );
      expect(C9PlaybackPolicy.fadeMultiplier(Duration.zero), 0);
      expect(C9PlaybackPolicy.fadeMultiplier(const Duration(seconds: -1)), 0);
    });
  });

  group('C9GeneratedSoundRepository', () {
    late Directory temporaryDirectory;
    late C9GeneratedSoundRepository repository;

    setUp(() async {
      temporaryDirectory = await Directory.systemTemp.createTemp('c9-audio-');
      repository = C9GeneratedSoundRepository(
        directoryLoader: () async => temporaryDirectory,
      );
    });

    tearDown(() async {
      if (await temporaryDirectory.exists()) {
        await temporaryDirectory.delete(recursive: true);
      }
    });

    test('creates and reuses a private local WAV file', () async {
      final first = await repository.fileFor(C9SoundPreset.pinkNoise);
      final second = await repository.fileFor(C9SoundPreset.pinkNoise);

      expect(first.path, second.path);
      expect(first.path.startsWith(temporaryDirectory.path), isTrue);
      expect(await first.exists(), isTrue);
      expect(await first.length(), greaterThan(44));
      expect(first.uri.pathSegments.last, 'lullabay_c9_pink-noise_v1.wav');
    });
  });
}

String _ascii(Uint8List bytes, int offset, int length) =>
    String.fromCharCodes(bytes.sublist(offset, offset + length));
