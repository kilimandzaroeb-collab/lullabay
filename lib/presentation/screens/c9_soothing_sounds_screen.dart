import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart'
    show MediaItem;
import 'package:path_provider/path_provider.dart';

import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/typography.dart';
import 'package:lullabay/data/repositories/c9_generated_sound_repository.dart';
import 'package:lullabay/domain/use_cases/c9_soothing_sound.dart';

/// Android-only, local synthetic ambient sounds with a finite sleep timer.
class C9SoothingSoundsScreen extends StatefulWidget {
  const C9SoothingSoundsScreen({super.key});

  @override
  State<C9SoothingSoundsScreen> createState() => _C9SoothingSoundsScreenState();
}

class _C9SoothingSoundsScreenState extends State<C9SoothingSoundsScreen> {
  final C9GeneratedSoundRepository _soundRepository =
      C9GeneratedSoundRepository(directoryLoader: getTemporaryDirectory);

  AudioPlayer? _player;
  StreamSubscription<PlayerState>? _playerStateSubscription;
  StreamSubscription<PlayerException>? _playerErrorSubscription;
  Timer? _countdownTimer;
  Timer? _stopTimer;
  Timer? _fadeStartTimer;
  Stopwatch? _playbackClock;

  C9SoundPreset _selectedPreset = C9SoundPreset.whiteNoise;
  Duration _selectedDuration = C9PlaybackPolicy.defaultDuration;
  Duration _remaining = C9PlaybackPolicy.defaultDuration;
  double _signalGain = 0.08;
  int _runId = 0;
  bool _loading = false;
  bool _playing = false;
  bool _pausedBySystem = false;
  bool _hasActuallyPlayed = false;
  String? _message;

  bool get _androidSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  bool get _busy => _loading || _playing;

  @override
  void dispose() {
    _runId++;
    _cancelTimers();
    unawaited(_playerStateSubscription?.cancel());
    unawaited(_playerErrorSubscription?.cancel());
    final player = _player;
    _player = null;
    if (player != null) unawaited(_releasePlayer(player));
    super.dispose();
  }

  Future<void> _startPlayback() async {
    if (!_androidSupported || _busy) return;
    final runId = ++_runId;
    final preset = _selectedPreset;
    final duration = _selectedDuration;
    final startingGain = _signalGain;
    _hasActuallyPlayed = false;
    setState(() {
      _loading = true;
      _message = null;
      _remaining = duration;
    });

    AudioPlayer? player;
    try {
      final file = await _soundRepository.fileFor(preset);
      if (!mounted || runId != _runId) return;

      player = AudioPlayer();
      _player = player;
      await player.setAudioSource(
        AudioSource.file(
          file.path,
          tag: MediaItem(
            id: 'c9_${preset.id}_${DateTime.now().microsecondsSinceEpoch}',
            album: 'Lullabay · dźwięki syntetyczne',
            title: preset.title,
          ),
        ),
      );
      await player.setLoopMode(LoopMode.one);
      await player.setVolume(startingGain);
      if (!mounted || runId != _runId || !identical(_player, player)) {
        if (identical(_player, player)) _player = null;
        await _releasePlayer(player);
        return;
      }

      _playerStateSubscription = player.playerStateStream.listen((state) {
        if (!mounted || runId != _runId) return;
        if (state.playing) {
          _hasActuallyPlayed = true;
          if (_pausedBySystem) setState(() => _pausedBySystem = false);
          return;
        }
        final paused =
            _hasActuallyPlayed &&
            state.processingState == ProcessingState.ready;
        if (paused != _pausedBySystem) {
          setState(() => _pausedBySystem = paused);
        }
      });
      _playerErrorSubscription = player.errorStream.listen((_) {
        if (runId == _runId) {
          unawaited(
            _finishPlayback(
              runId,
              message: 'Nie udało się odtworzyć dźwięku. Spróbuj ponownie.',
            ),
          );
        }
      });

      _playbackClock = Stopwatch()..start();
      setState(() {
        _loading = false;
        _playing = true;
        _pausedBySystem = false;
      });
      _countdownTimer = Timer.periodic(
        const Duration(seconds: 1),
        (_) => _refreshCountdown(runId, duration),
      );
      _fadeStartTimer = Timer(
        duration - C9PlaybackPolicy.fadeDuration,
        () => unawaited(_fadeToSilence(runId, player!, startingGain, duration)),
      );
      _stopTimer = Timer(
        duration,
        () => unawaited(_finishPlayback(runId, completed: true)),
      );
      unawaited(_playAndHandle(player, runId));
    } catch (_) {
      if (!mounted || runId != _runId) {
        if (player != null) {
          if (identical(_player, player)) _player = null;
          await _releasePlayer(player);
        }
        return;
      }
      await _finishPlayback(
        runId,
        message: 'Nie udało się przygotować dźwięku. Spróbuj ponownie.',
      );
    }
  }

  Future<void> _playAndHandle(AudioPlayer player, int runId) async {
    try {
      await player.play();
    } catch (_) {
      if (mounted && runId == _runId) {
        await _finishPlayback(
          runId,
          message: 'Nie udało się odtworzyć dźwięku. Spróbuj ponownie.',
        );
      }
    }
  }

  Future<void> _fadeToSilence(
    int runId,
    AudioPlayer player,
    double startingGain,
    Duration duration,
  ) async {
    while (mounted && runId == _runId) {
      final clock = _playbackClock;
      if (clock == null) return;
      final remaining = duration - clock.elapsed;
      if (remaining <= Duration.zero) {
        await _finishPlayback(runId, completed: true);
        return;
      }

      try {
        await player.setVolume(
          startingGain * C9PlaybackPolicy.fadeMultiplier(remaining),
        );
      } catch (_) {
        await _finishPlayback(
          runId,
          message: 'Nie udało się płynnie wyciszyć dźwięku.',
        );
        return;
      }
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
  }

  void _refreshCountdown(int runId, Duration duration) {
    if (!mounted || runId != _runId) return;
    final clock = _playbackClock;
    if (clock == null) return;
    final remaining = duration - clock.elapsed;
    if (remaining <= Duration.zero) {
      unawaited(_finishPlayback(runId, completed: true));
      return;
    }
    setState(() => _remaining = remaining);
  }

  Future<void> _finishPlayback(
    int runId, {
    bool completed = false,
    String? message,
  }) async {
    if (runId != _runId) return;
    _runId++;
    _cancelTimers();
    _playbackClock?.stop();
    _playbackClock = null;

    final stateSubscription = _playerStateSubscription;
    final errorSubscription = _playerErrorSubscription;
    _playerStateSubscription = null;
    _playerErrorSubscription = null;
    await stateSubscription?.cancel();
    await errorSubscription?.cancel();

    final player = _player;
    _player = null;
    if (player != null) await _releasePlayer(player);

    if (!mounted) return;
    setState(() {
      _loading = false;
      _playing = false;
      _pausedBySystem = false;
      _hasActuallyPlayed = false;
      _remaining = Duration.zero;
      _message =
          message ??
          (completed ? 'Wyłącznik czasowy zakończył odtwarzanie.' : null);
    });
  }

  Future<void> _stopPlayback() async {
    if (!_loading && !_playing) return;
    await _finishPlayback(_runId, message: 'Odtwarzanie zatrzymane.');
  }

  void _cancelTimers() {
    _countdownTimer?.cancel();
    _stopTimer?.cancel();
    _fadeStartTimer?.cancel();
    _countdownTimer = null;
    _stopTimer = null;
    _fadeStartTimer = null;
  }

  Future<void> _releasePlayer(AudioPlayer player) async {
    try {
      await player.stop();
    } catch (_) {
      // The platform player may already have stopped during a route change.
    }
    try {
      await player.dispose();
    } catch (_) {
      // There is no UI to report a late native disposal error.
    }
  }

  String _formatDuration(Duration value) {
    final safe = value.isNegative ? Duration.zero : value;
    final minutes = safe.inMinutes.toString().padLeft(2, '0');
    final seconds = safe.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.lullabayColors;
    if (!_androidSupported) {
      return Scaffold(
        backgroundColor: palette.sand,
        appBar: AppBar(title: const Text('Dźwięki tła')),
        body: const SafeArea(
          child: Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Ta funkcja jest obecnie dostępna tylko na Androidzie.',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      );
    }

    final isFading = _playing && _remaining <= C9PlaybackPolicy.fadeDuration;
    return Scaffold(
      backgroundColor: palette.sand,
      appBar: AppBar(title: const Text('Dźwięki tła')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            _IntroCard(palette: palette),
            const SizedBox(height: 18),
            Text(
              'Wybierz syntetyczny dźwięk',
              style: LullabayTypography.displayLarge.copyWith(
                fontSize: 19,
                color: palette.leaf,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final preset in C9SoundPreset.values)
                  ChoiceChip(
                    label: Text(preset.title),
                    selected: _selectedPreset == preset,
                    onSelected: _busy
                        ? null
                        : (_) => setState(() {
                            _selectedPreset = preset;
                            _message = null;
                          }),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              _selectedPreset.description,
              style: LullabayTypography.bodyMedium.copyWith(
                color: palette.mutedText,
              ),
            ),
            const SizedBox(height: 22),
            Text(
              'Czas odtwarzania',
              style: LullabayTypography.displayLarge.copyWith(
                fontSize: 19,
                color: palette.leaf,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final duration in C9PlaybackPolicy.allowedDurations)
                  ChoiceChip(
                    label: Text('${duration.inMinutes} min'),
                    selected: _selectedDuration == duration,
                    onSelected: _busy
                        ? null
                        : (_) => setState(() {
                            _selectedDuration = duration;
                            _remaining = duration;
                          }),
                  ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              'Domyślnie 15 minut. Przez ostatnie 30 sekund głośność stopniowo maleje; nie ma trybu ciągłego.',
              style: LullabayTypography.labelSmall.copyWith(
                color: palette.mutedText,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Poziom sygnału w aplikacji: ${(_signalGain * 100).round()}%',
              style: LullabayTypography.bodyMedium.copyWith(
                color: palette.leaf,
              ),
            ),
            Slider(
              value: _signalGain,
              min: 0,
              max: 0.20,
              divisions: 20,
              label: '${(_signalGain * 100).round()}%',
              onChanged: _busy
                  ? null
                  : (value) => setState(() => _signalGain = value),
            ),
            Text(
              'Procent sygnału nie jest pomiarem decybeli. Rzeczywista głośność zależy od telefonu, głośnika i ustawień systemu.',
              style: LullabayTypography.labelSmall.copyWith(
                color: palette.mutedText,
              ),
            ),
            const SizedBox(height: 18),
            _SafetyNote(palette: palette),
            const SizedBox(height: 20),
            if (_loading) ...[
              const Center(child: CircularProgressIndicator()),
              const SizedBox(height: 10),
              const Text(
                'Przygotowuję lokalny dźwięk…',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
            ],
            if (_playing) ...[
              Text(
                _pausedBySystem
                    ? 'Dźwięk wstrzymano przez ustawienia systemu. Czas nadal upływa: ${_formatDuration(_remaining)}.'
                    : isFading
                    ? 'Łagodne wyciszanie · ${_formatDuration(_remaining)}'
                    : 'Odtwarzanie · ${_formatDuration(_remaining)} do końca',
                textAlign: TextAlign.center,
                style: LullabayTypography.bodyMedium.copyWith(
                  color: palette.leaf,
                ),
              ),
              const SizedBox(height: 10),
            ],
            if (_message != null) ...[
              Text(
                _message!,
                textAlign: TextAlign.center,
                style: LullabayTypography.bodyMedium.copyWith(
                  color: palette.mutedText,
                ),
              ),
              const SizedBox(height: 10),
            ],
            FilledButton.icon(
              onPressed: _loading
                  ? null
                  : _playing
                  ? () => unawaited(_stopPlayback())
                  : () => unawaited(_startPlayback()),
              icon: Icon(
                _playing ? Icons.stop_circle_outlined : Icons.play_arrow,
              ),
              label: Text(_playing ? 'Zatrzymaj dźwięk' : 'Odtwarzaj'),
            ),
          ],
        ),
      ),
    );
  }
}

class _IntroCard extends StatelessWidget {
  final LullabayPalette palette;

  const _IntroCard({required this.palette});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.cream,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: palette.sage.withOpacity(0.38)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Opcjonalny dźwięk tła',
            style: LullabayTypography.displayLarge.copyWith(
              fontSize: 21,
              color: palette.leaf,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            'Dźwięki są tworzone lokalnie przez aplikację. Nie są nagraniami ani metodą leczenia i nie obiecują zaśnięcia.',
            style: LullabayTypography.bodyMedium.copyWith(
              color: palette.mutedText,
            ),
          ),
        ],
      ),
    );
  }
}

class _SafetyNote extends StatelessWidget {
  final LullabayPalette palette;

  const _SafetyNote({required this.palette});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.cream,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.sage.withOpacity(0.48)),
      ),
      child: Text(
        'Ustaw możliwie najniższą głośność i umieść urządzenie jak najdalej od dziecka — nigdy w łóżeczku. Automatyczne wyłączenie dźwięku po wybranym czasie nie jest medycznie zatwierdzonym limitem ekspozycji. Aplikacja nie mierzy poziomu dźwięku; zachowanie zależy od urządzenia i miejsca odtwarzania.',
        style: LullabayTypography.labelSmall.copyWith(
          color: palette.mutedText,
          height: 1.45,
        ),
      ),
    );
  }
}
