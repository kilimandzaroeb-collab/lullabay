import 'dart:math' as math;
import 'dart:typed_data';

enum C9SoundPreset { whiteNoise, pinkNoise, wombInspired }

extension C9SoundPresetDetails on C9SoundPreset {
  String get id => switch (this) {
    C9SoundPreset.whiteNoise => 'white-noise',
    C9SoundPreset.pinkNoise => 'pink-noise',
    C9SoundPreset.wombInspired => 'womb-inspired-synthetic',
  };

  String get title => switch (this) {
    C9SoundPreset.whiteNoise => 'Szum biały',
    C9SoundPreset.pinkNoise => 'Szum różowy',
    C9SoundPreset.wombInspired => 'Szum macicy · stylizowany',
  };

  String get description => switch (this) {
    C9SoundPreset.whiteNoise => 'Równy, syntetyczny szum.',
    C9SoundPreset.pinkNoise =>
      'Syntetyczny szum z łagodniejszymi wysokimi tonami.',
    C9SoundPreset.wombInspired =>
      'Całkowicie syntetyczny, stylizowany dźwięk; nie jest nagraniem biologicznym.',
  };
}

/// Product timer choices. They are convenience limits, not medical advice.
class C9PlaybackPolicy {
  static const defaultDuration = Duration(minutes: 15);
  static const fadeDuration = Duration(seconds: 30);
  static const allowedDurations = <Duration>[
    Duration(minutes: 5),
    Duration(minutes: 10),
    Duration(minutes: 15),
    Duration(minutes: 30),
  ];

  static bool isAllowed(Duration duration) =>
      allowedDurations.contains(duration);

  /// Returns a linear gain multiplier for the final 30 seconds.
  static double fadeMultiplier(Duration remaining) {
    if (remaining <= Duration.zero) return 0;
    if (remaining >= fadeDuration) return 1;
    return remaining.inMicroseconds / fadeDuration.inMicroseconds;
  }
}

/// Generates short, local-only PCM loops. The womb-inspired preset is an
/// intentionally synthetic low-pass texture, not a biological recording.
class C9SyntheticSoundGenerator {
  static const sampleRate = 16000;
  static const channels = 1;
  static const bitsPerSample = 16;
  static const maximumPeak = 0.18;
  static const defaultSegmentSeconds = 20;
  static const maximumSegmentSeconds = 60;

  Uint8List generateWav(
    C9SoundPreset preset, {
    int durationSeconds = defaultSegmentSeconds,
    int? seed,
  }) {
    if (durationSeconds < 1 || durationSeconds > maximumSegmentSeconds) {
      throw RangeError.range(
        durationSeconds,
        1,
        maximumSegmentSeconds,
        'durationSeconds',
      );
    }

    final sampleCount = sampleRate * durationSeconds;
    final dataBytes = sampleCount * channels * (bitsPerSample ~/ 8);
    final bytes = Uint8List(44 + dataBytes);
    final header = ByteData.sublistView(bytes);
    _writeAscii(bytes, 0, 'RIFF');
    header.setUint32(4, 36 + dataBytes, Endian.little);
    _writeAscii(bytes, 8, 'WAVE');
    _writeAscii(bytes, 12, 'fmt ');
    header.setUint32(16, 16, Endian.little);
    header.setUint16(20, 1, Endian.little); // PCM
    header.setUint16(22, channels, Endian.little);
    header.setUint32(24, sampleRate, Endian.little);
    header.setUint32(
      28,
      sampleRate * channels * (bitsPerSample ~/ 8),
      Endian.little,
    );
    header.setUint16(32, channels * (bitsPerSample ~/ 8), Endian.little);
    header.setUint16(34, bitsPerSample, Endian.little);
    _writeAscii(bytes, 36, 'data');
    header.setUint32(40, dataBytes, Endian.little);

    final random = math.Random(seed);
    final pinkNoise = _PinkNoiseFilter();
    var lowPass = 0.0;

    for (var index = 0; index < sampleCount; index++) {
      final white = random.nextDouble() * 2 - 1;
      final seconds = index / sampleRate;
      lowPass += 0.035 * (white - lowPass);
      final sample = switch (preset) {
        C9SoundPreset.whiteNoise => white * 0.14,
        C9SoundPreset.pinkNoise => pinkNoise.next(white),
        C9SoundPreset.wombInspired => _wombInspiredSample(
          white,
          seconds,
          lowPass,
        ),
      };

      final bounded = sample.clamp(-maximumPeak, maximumPeak).toDouble();
      header.setInt16(44 + index * 2, (bounded * 32767).round(), Endian.little);
    }

    return bytes;
  }

  static double _wombInspiredSample(
    double white,
    double seconds,
    double lowPass,
  ) {
    final slowPulse = 0.88 + 0.12 * math.sin(2 * math.pi * 0.12 * seconds);
    final lowHum = 0.025 * math.sin(2 * math.pi * 72 * seconds);
    return (0.55 * lowPass + 0.035 * white + lowHum) * slowPulse;
  }

  void _writeAscii(Uint8List bytes, int offset, String value) {
    for (var i = 0; i < value.length; i++) {
      bytes[offset + i] = value.codeUnitAt(i);
    }
  }
}

class _PinkNoiseFilter {
  double _b0 = 0;
  double _b1 = 0;
  double _b2 = 0;
  double _b3 = 0;
  double _b4 = 0;
  double _b5 = 0;
  double _b6 = 0;

  double next(double white) {
    final pink =
        (_b0 + _b1 + _b2 + _b3 + _b4 + _b5 + _b6 + white * 0.5362) * 0.075;
    _b0 = 0.99886 * _b0 + white * 0.0555179;
    _b1 = 0.99332 * _b1 + white * 0.0750759;
    _b2 = 0.96900 * _b2 + white * 0.1538520;
    _b3 = 0.86650 * _b3 + white * 0.3104856;
    _b4 = 0.55000 * _b4 + white * 0.5329522;
    _b5 = -0.7616 * _b5 - white * 0.0168980;
    _b6 = white * 0.115926;
    return pink;
  }
}
