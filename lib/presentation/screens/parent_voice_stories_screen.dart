import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:record/record.dart';
import 'package:share_plus/share_plus.dart' show ShareResultStatus;

import '../../core/design/colors.dart';
import '../../core/design/typography.dart';
import '../../data/models/parent_voice_story.dart';
import '../../data/repositories/parent_voice_story_repository.dart';
import '../../data/services/parent_voice_story_export_service.dart';

class ParentVoiceStoriesScreen extends StatefulWidget {
  final ParentVoiceStoryRepository? repository;
  final ParentVoiceStoryExportService? exportService;

  const ParentVoiceStoriesScreen({
    super.key,
    this.repository,
    this.exportService,
  });

  @override
  State<ParentVoiceStoriesScreen> createState() =>
      _ParentVoiceStoriesScreenState();
}

class _ParentVoiceStoriesScreenState extends State<ParentVoiceStoriesScreen>
    with WidgetsBindingObserver {
  static const _recordConfig = RecordConfig(
    encoder: AudioEncoder.aacLc,
    bitRate: 64000,
    sampleRate: 44100,
    numChannels: 1,
    audioRouteChange: AudioRouteChangeMode.pause,
  );

  late final ParentVoiceStoryRepository _repository;
  late final ParentVoiceStoryExportService _exportService;
  final _titleController = TextEditingController();
  final _storyTextController = TextEditingController();
  final _stopwatch = Stopwatch();
  final _random = Random.secure();

  List<ParentVoiceStory> _stories = const [];
  bool _isLoading = true;
  bool _loadFailed = false;
  bool _formOpen = false;
  bool _rightsConfirmed = false;
  bool _isRecording = false;
  bool _isPaused = false;
  bool _isSaving = false;
  bool _cancelInProgress = false;
  String? _recordingNotice;
  Duration _elapsed = Duration.zero;
  Timer? _ticker;

  AudioRecorder? _recorder;
  StreamSubscription<RecordState>? _recordStateSubscription;
  StreamSubscription<RecordStop>? _recordStopSubscription;
  String? _recordingId;
  String? _recordingFileName;
  DateTime? _recordingStartedAt;

  AudioPlayer? _player;
  StreamSubscription<PlayerState>? _playerStateSubscription;
  PlayerState? _playerState;
  String? _activePlayerStoryId;

  bool get _isFeatureSupported =>
      _repository.isSupported &&
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.macOS);

  bool get _canExportFiles => _isFeatureSupported;

  bool get _canStartRecording =>
      _titleController.text.trim().isNotEmpty &&
      _storyTextController.text.trim().isNotEmpty &&
      _rightsConfirmed &&
      !_isSaving;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? ParentVoiceStoryRepository();
    _exportService = widget.exportService ?? ParentVoiceStoryExportService();
    WidgetsBinding.instance.addObserver(this);
    if (_isFeatureSupported) {
      unawaited(_loadStories());
    } else {
      _isLoading = false;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    _titleController.dispose();
    _storyTextController.dispose();
    unawaited(_recordStateSubscription?.cancel());
    unawaited(_recordStopSubscription?.cancel());
    unawaited(_playerStateSubscription?.cancel());

    final recorder = _recorder;
    if (recorder != null) {
      final fileName = _recordingFileName;
      if (_isRecording || fileName != null) {
        unawaited(_cancelAndCleanAfterDispose(recorder, fileName));
      } else {
        unawaited(recorder.dispose());
      }
    }
    final player = _player;
    if (player != null) unawaited(player.dispose());
    super.dispose();
  }

  Future<void> _cancelAndCleanAfterDispose(
    AudioRecorder recorder,
    String? fileName,
  ) async {
    try {
      await recorder.cancel();
    } catch (_) {
      // A recorder can already have stopped because the route was disposed.
    }
    try {
      await recorder.dispose();
    } catch (_) {
      // There is no UI to report cleanup errors after this route is gone.
    }
    if (fileName != null) {
      try {
        await _repository.discardUnindexedAudio(fileName);
      } catch (_) {
        // The next explicit delete can still remove any indexed story.
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) return;
    if (_isRecording && !_isSaving) {
      unawaited(_cancelRecording(showSnackBar: false));
    }
    final player = _player;
    if (player != null) unawaited(player.stop());
  }

  Future<void> _loadStories() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _loadFailed = false;
    });
    try {
      final stories = await _repository.list();
      if (!mounted) return;
      setState(() {
        _stories = stories;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadFailed = true;
        _isLoading = false;
      });
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _startRecording() async {
    if (_isSaving || !_canStartRecording || !_isFeatureSupported) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _isSaving = true;
      _recordingNotice = null;
    });

    final recorder = AudioRecorder();
    _recorder = recorder;
    String? fileName;
    try {
      // The OS permission prompt is reached only after the user filled the
      // script, confirmed their right to use it, and tapped this button.
      final permissionGranted = await recorder.hasPermission();
      if (!mounted) {
        await recorder.dispose();
        return;
      }
      if (!permissionGranted) {
        await recorder.dispose();
        _recorder = null;
        _showMessage('Nie przyznano dostępu do mikrofonu.');
        return;
      }

      await _player?.stop();
      _activePlayerStoryId = null;
      final id = _newId();
      fileName = ParentVoiceStoryRepository.audioFileNameForId(id);
      _recordingId = id;
      _recordingFileName = fileName;
      _recordingStartedAt = DateTime.now();
      final path = await _repository.pathForRecording(id);
      if (!mounted) {
        await _cancelAndCleanAfterDispose(recorder, fileName);
        _recorder = null;
        return;
      }
      await recorder.start(_recordConfig, path: path);
      if (!mounted) {
        await _cancelAndCleanAfterDispose(recorder, fileName);
        _recorder = null;
        return;
      }
      if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
        await _cancelAndCleanAfterDispose(recorder, fileName);
        _recorder = null;
        _recordingId = null;
        _recordingFileName = null;
        _recordingStartedAt = null;
        setState(() {
          _recordingNotice =
              'Nagrywanie przerwano po opuszczeniu ekranu. Niezapisany fragment odrzucono.';
        });
        return;
      }

      _stopwatch
        ..reset()
        ..start();
      _elapsed = Duration.zero;
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted && _isRecording && !_isPaused) {
          setState(() => _elapsed = _stopwatch.elapsed);
        }
      });
      _recordStateSubscription = recorder.onStateChanged().listen(
        _onRecordState,
      );
      _recordStopSubscription = recorder.onStopped().listen(_onRecordStopped);
      setState(() {
        _isRecording = true;
        _isPaused = false;
        _isSaving = false;
      });
    } catch (_) {
      if (fileName != null) {
        try {
          await recorder.cancel();
        } catch (_) {
          // The recorder may not have started.
        }
        try {
          await _repository.discardUnindexedAudio(fileName);
        } catch (_) {
          // Best-effort removal of an incomplete take.
        }
      }
      try {
        await recorder.dispose();
      } catch (_) {
        // Continue with a safe, user-facing status.
      }
      _recorder = null;
      if (mounted) {
        setState(() {
          _isRecording = false;
          _isPaused = false;
          _isSaving = false;
          _recordingId = null;
          _recordingFileName = null;
          _recordingStartedAt = null;
          _recordingNotice =
              'Nie udało się rozpocząć nagrywania. Sprawdź zgodę na mikrofon i spróbuj ponownie.';
        });
      }
      return;
    } finally {
      if (mounted && _isSaving) setState(() => _isSaving = false);
    }
  }

  String _newId() =>
      '${DateTime.now().microsecondsSinceEpoch}_${_random.nextInt(1 << 32)}';

  void _onRecordState(RecordState state) {
    if (!mounted || !_isRecording || _isSaving) return;
    if (state == RecordState.pause && !_isPaused) {
      _stopwatch.stop();
      setState(() {
        _isPaused = true;
        _elapsed = _stopwatch.elapsed;
      });
    } else if (state == RecordState.record && _isPaused) {
      _stopwatch.start();
      setState(() => _isPaused = false);
    }
  }

  void _onRecordStopped(RecordStop stop) {
    if (!mounted || !_isRecording || _isSaving) return;
    if (stop.reason != RecordStopReason.stop) {
      unawaited(_cancelRecording(showSnackBar: true));
    }
  }

  Future<void> _toggleRecordingPause() async {
    final recorder = _recorder;
    if (recorder == null || _isSaving) return;
    try {
      if (_isPaused) {
        await recorder.resume();
        if (!mounted) return;
        _stopwatch.start();
        setState(() => _isPaused = false);
      } else {
        await recorder.pause();
        if (!mounted) return;
        _stopwatch.stop();
        setState(() {
          _isPaused = true;
          _elapsed = _stopwatch.elapsed;
        });
      }
    } catch (_) {
      _showMessage('Nie udało się zmienić stanu nagrywania.');
    }
  }

  Future<void> _stopAndSaveRecording() async {
    final recorder = _recorder;
    final id = _recordingId;
    final fileName = _recordingFileName;
    final startedAt = _recordingStartedAt;
    if (recorder == null ||
        id == null ||
        fileName == null ||
        startedAt == null) {
      return;
    }
    setState(() {
      _isSaving = true;
      _elapsed = _stopwatch.elapsed;
    });
    _ticker?.cancel();
    _stopwatch.stop();

    var indexed = false;
    try {
      await recorder.stop();
      await _closeRecorderSubscriptions();
      await recorder.dispose();
      _recorder = null;

      final story = ParentVoiceStory(
        id: id,
        title: _titleController.text.trim(),
        storyText: _storyTextController.text.trim(),
        audioFileName: fileName,
        createdAt: startedAt,
        durationMilliseconds: _elapsed.inMilliseconds,
      );
      if (!story.isValid) {
        throw StateError('Nieprawidłowe nagranie.');
      }
      await _repository.add(story);
      indexed = true;
      final stories = await _repository.list();
      if (!mounted) return;
      setState(() {
        _stories = stories;
        _isRecording = false;
        _isPaused = false;
        _isSaving = false;
        _formOpen = false;
        _rightsConfirmed = false;
        _recordingId = null;
        _recordingFileName = null;
        _recordingStartedAt = null;
        _recordingNotice = null;
      });
      _titleController.clear();
      _storyTextController.clear();
      _showMessage('Bajka została zapisana na tym urządzeniu.');
    } catch (_) {
      await _closeRecorderSubscriptions();
      try {
        await recorder.cancel();
      } catch (_) {
        // The recorder may already have stopped.
      }
      try {
        await recorder.dispose();
      } catch (_) {
        // Continue with best-effort local file cleanup.
      }
      _recorder = null;
      if (!indexed) {
        try {
          await _repository.discardUnindexedAudio(fileName);
        } catch (_) {
          // Best effort; no unindexed take is intentionally retained.
        }
      }
      if (mounted) {
        setState(() {
          _isRecording = false;
          _isPaused = false;
          _isSaving = false;
          _recordingId = null;
          _recordingFileName = null;
          _recordingStartedAt = null;
          _recordingNotice = indexed
              ? 'Nagranie zapisano, ale nie udało się odświeżyć listy. Odśwież ją ponownie.'
              : 'Nie udało się zapisać nagrania. Niezapisany plik został usunięty, jeśli było to możliwe.';
        });
        if (indexed) unawaited(_loadStories());
      }
    } finally {
      if (mounted && _isSaving) setState(() => _isSaving = false);
    }
  }

  Future<void> _closeRecorderSubscriptions() async {
    final stateSubscription = _recordStateSubscription;
    final stopSubscription = _recordStopSubscription;
    _recordStateSubscription = null;
    _recordStopSubscription = null;
    await stateSubscription?.cancel();
    await stopSubscription?.cancel();
  }

  Future<void> _confirmCancelRecording() async {
    if (!_isRecording || _isSaving) return;
    final shouldDiscard = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Odrzucić to nagranie?'),
        content: const Text(
          'Niezapisany fragment zostanie usunięty z tego urządzenia.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Wróć do nagrywania'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Odrzuć nagranie'),
          ),
        ],
      ),
    );
    if (shouldDiscard == true) await _cancelRecording();
  }

  Future<void> _cancelRecording({bool showSnackBar = true}) async {
    if (_cancelInProgress || _isSaving) return;
    final recorder = _recorder;
    final fileName = _recordingFileName;
    if (recorder == null) return;

    _cancelInProgress = true;
    _ticker?.cancel();
    _stopwatch.stop();
    if (mounted) setState(() => _isSaving = true);
    await _closeRecorderSubscriptions();
    try {
      await recorder.cancel();
    } catch (_) {
      // Continue to remove the local file even if capture already stopped.
    }
    try {
      await recorder.dispose();
    } catch (_) {
      // The audio file cleanup below is still attempted.
    }
    if (fileName != null) {
      try {
        await _repository.discardUnindexedAudio(fileName);
      } catch (_) {
        // No indexed story is created for an abandoned take.
      }
    }
    _recorder = null;
    _cancelInProgress = false;
    if (!mounted) return;
    setState(() {
      _isRecording = false;
      _isPaused = false;
      _isSaving = false;
      _elapsed = Duration.zero;
      _recordingId = null;
      _recordingFileName = null;
      _recordingStartedAt = null;
      _recordingNotice = showSnackBar
          ? null
          : 'Nagrywanie przerwano po opuszczeniu ekranu. Niezapisany fragment odrzucono.';
    });
    if (showSnackBar) _showMessage('Niezapisane nagranie zostało odrzucone.');
  }

  Future<void> _handleBlockedBack() async {
    if (_isSaving) {
      _showMessage('Poczekaj, aż bieżąca czynność się zakończy.');
      return;
    }
    if (_isRecording) await _confirmLeaveWhileRecording();
  }

  Future<void> _confirmLeaveWhileRecording() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Zakończyć nagrywanie?'),
        content: const Text(
          'Bieżące, niezapisane nagranie zostanie odrzucone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Zostań'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Odrzuć i wyjdź'),
          ),
        ],
      ),
    );
    if (leave == true && mounted) {
      await _cancelRecording(showSnackBar: false);
      if (mounted) Navigator.of(context).pop();
    }
  }

  Future<void> _togglePlayback(ParentVoiceStory story) async {
    try {
      final currentPlayer = _player;
      if (currentPlayer != null && _activePlayerStoryId == story.id) {
        if (currentPlayer.playing) {
          await currentPlayer.pause();
        } else {
          unawaited(_playAndReport(currentPlayer));
        }
        return;
      }

      await currentPlayer?.stop();
      final path = await _repository.audioPath(story);
      final player = currentPlayer ?? AudioPlayer();
      if (currentPlayer == null) {
        _player = player;
        _playerStateSubscription = player.playerStateStream.listen((state) {
          if (!mounted) return;
          setState(() {
            _playerState = state;
            if (state.processingState == ProcessingState.completed) {
              _activePlayerStoryId = null;
            }
          });
        });
      }
      await player.setFilePath(path);
      if (!mounted) return;
      setState(() {
        _activePlayerStoryId = story.id;
        _playerState = player.playerState;
      });
      unawaited(_playAndReport(player));
    } catch (_) {
      _showMessage('Nie udało się odtworzyć tego nagrania.');
    }
  }

  Future<void> _playAndReport(AudioPlayer player) async {
    try {
      await player.play();
    } catch (_) {
      _showMessage('Nie udało się odtworzyć tego nagrania.');
    }
  }

  Future<void> _deleteStory(ParentVoiceStory story) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Usunąć nagranie?'),
        content: const Text(
          'Usuniemy nagranie i zapisany tekst z tego urządzenia. Tej czynności nie można cofnąć.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Anuluj'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Usuń'),
          ),
        ],
      ),
    );
    if (shouldDelete != true) return;
    try {
      if (_activePlayerStoryId == story.id) {
        await _player?.stop();
        if (mounted) {
          setState(() {
            _activePlayerStoryId = null;
            _playerState = _player?.playerState;
          });
        }
      }
      await _repository.delete(story);
      if (!mounted) return;
      setState(() => _stories.removeWhere((entry) => entry.id == story.id));
      _showMessage('Nagranie i tekst zostały usunięte.');
    } catch (_) {
      _showMessage('Nie udało się usunąć nagrania. Spróbuj ponownie.');
    }
  }

  Future<void> _exportStory(ParentVoiceStory story) async {
    if (!_canExportFiles) return;
    final shouldExport = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Otworzyć udostępnianie?'),
        content: const Text(
          'Otworzy się systemowy arkusz. Dopiero wybór aplikacji lub odbiorcy przekazuje kopię poza Lullabay; odbiorca może ją dalej zapisać lub wysłać.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Anuluj'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Otwórz arkusz'),
          ),
        ],
      ),
    );
    if (shouldExport != true) return;

    try {
      final path = await _repository.audioPath(story);
      Rect? sharePositionOrigin;
      final renderObject = context.findRenderObject();
      if (renderObject is RenderBox && renderObject.hasSize) {
        sharePositionOrigin =
            renderObject.localToGlobal(Offset.zero) & renderObject.size;
      }
      final result = await _exportService.shareAudio(
        path,
        sharePositionOrigin: sharePositionOrigin,
      );
      if (!mounted) return;
      _showMessage(switch (result) {
        ShareResultStatus.dismissed =>
          'Udostępnianie anulowano. Niczego nie wysłano.',
        ShareResultStatus.unavailable =>
          'System nie zgłosił wyniku udostępniania. Sprawdź wybraną aplikację.',
        ShareResultStatus.success =>
          'Systemowy arkusz udostępniania został zamknięty.',
      });
    } catch (_) {
      _showMessage('Nie udało się otworzyć udostępniania tego pliku.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.lullabayColors;
    return PopScope<Object?>(
      canPop: !_isRecording && !_isSaving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_handleBlockedBack());
      },
      child: Scaffold(
        backgroundColor: palette.sand,
        appBar: AppBar(
          title: const Text('Bajka głosem rodzica'),
          backgroundColor: palette.sand,
          foregroundColor: palette.charcoal,
          elevation: 0,
        ),
        body: SafeArea(
          child: !_isFeatureSupported
              ? _buildUnsupportedContent()
              : _buildSupportedContent(),
        ),
      ),
    );
  }

  Widget _buildUnsupportedContent() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: _noticeCard(
          icon: Icons.phonelink_erase_rounded,
          title: 'Funkcja nie jest dostępna na tej platformie',
          message:
              'Pełna obsługa nagrywania, lokalnego odsłuchu i eksportu jest obecnie włączona w aplikacji na Androidzie i macOS. Tutaj nie używamy mikrofonu ani nie przechowujemy dźwięku.',
        ),
      ),
    );
  }

  Widget _buildSupportedContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _privacyNotice(),
          if (_recordingNotice != null) ...[
            const SizedBox(height: 12),
            _noticeCard(
              icon: Icons.info_outline_rounded,
              title: 'Informacja',
              message: _recordingNotice!,
            ),
          ],
          const SizedBox(height: 18),
          if (_isRecording)
            _recordingPanel()
          else if (_formOpen)
            _recordingForm()
          else
            _newRecordingButton(),
          const SizedBox(height: 24),
          _storiesSection(),
          if (!_canExportFiles && _stories.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              'Eksport przez systemowy arkusz nie jest dostępny na tej platformie.',
              style: LullabayTypography.labelSmall.copyWith(
                color: context.lullabayColors.mutedText,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _privacyNotice() {
    final palette = context.lullabayColors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.mint,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.sage.withOpacity(0.65)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.lock_outline_rounded, color: palette.primaryDark),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Ręczne nagranie zapisywane lokalnie',
                  style: LullabayTypography.bodyMedium.copyWith(
                    fontWeight: FontWeight.w700,
                    color: palette.charcoal,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Nie ma syntezy ani klonowania głosu. Mikrofon włączamy dopiero po Twoim działaniu; tekst i nagrania zapisujemy na tym urządzeniu. Niczego nie wysyłamy automatycznie.',
            style: LullabayTypography.bodyMedium.copyWith(
              color: palette.charcoal,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Wpisz własny tekst lub inny, do którego użycia masz zgodę. Eksport otwiera systemowy arkusz i wymaga osobnego wyboru odbiorcy.',
            style: LullabayTypography.labelSmall.copyWith(
              color: palette.mutedText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _newRecordingButton() {
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: () {
          setState(() {
            _formOpen = true;
            _recordingNotice = null;
          });
        },
        icon: const Icon(Icons.mic_none_rounded),
        label: const Text('Przygotuj nową bajkę'),
      ),
    );
  }

  Widget _recordingForm() {
    final palette = context.lullabayColors;
    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Przygotuj tekst',
            style: LullabayTypography.displayLarge.copyWith(
              fontSize: 21,
              color: palette.charcoal,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _titleController,
            maxLength: 80,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Tytuł bajki',
              hintText: 'Na przykład: Leśna wyprawa',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _storyTextController,
            minLines: 7,
            maxLines: 14,
            keyboardType: TextInputType.multiline,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Tekst, który przeczytasz',
              hintText: 'Wpisz własny tekst lub taki, którego możesz użyć.',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          Material(
            color: palette.cream,
            child: CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _rightsConfirmed,
              onChanged: _isSaving
                  ? null
                  : (value) =>
                        setState(() => _rightsConfirmed = value ?? false),
              title: Text(
                'Potwierdzam, że mogę użyć tego tekstu i zgadzam się nagrać własny głos do tej bajki.',
                style: LullabayTypography.bodyMedium.copyWith(
                  color: palette.charcoal,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Nagrywanie działa tylko na tym ekranie. Jeśli go opuścisz, niezapisany fragment zostanie odrzucony.',
            style: LullabayTypography.labelSmall.copyWith(
              color: palette.mutedText,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _canStartRecording ? _startRecording : null,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.fiber_manual_record_rounded),
                  label: Text(
                    _isSaving ? 'Przygotowuję…' : 'Rozpocznij nagrywanie',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: _isSaving
                    ? null
                    : () => setState(() => _formOpen = false),
                child: const Text('Anuluj'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _recordingPanel() {
    final palette = context.lullabayColors;
    return _sectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _isPaused ? Icons.pause_circle_outline : Icons.mic_rounded,
                color: palette.primaryDark,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _isPaused ? 'Nagrywanie wstrzymane' : 'Nagrywanie trwa',
                  style: LullabayTypography.bodyMedium.copyWith(
                    fontWeight: FontWeight.w700,
                    color: palette.charcoal,
                  ),
                ),
              ),
              Text(
                _formatDuration(_elapsed),
                style: LullabayTypography.bodyMedium.copyWith(
                  fontWeight: FontWeight.w700,
                  color: palette.primaryDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            _titleController.text.trim(),
            style: LullabayTypography.bodyMedium.copyWith(
              fontWeight: FontWeight.w700,
              color: palette.charcoal,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            constraints: const BoxConstraints(maxHeight: 280),
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: palette.sand,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: palette.border),
            ),
            child: Scrollbar(
              child: SingleChildScrollView(
                child: Text(
                  _storyTextController.text,
                  style: LullabayTypography.bodyMedium.copyWith(
                    color: palette.charcoal,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: _isSaving ? null : _toggleRecordingPause,
                icon: Icon(_isPaused ? Icons.play_arrow_rounded : Icons.pause),
                label: Text(_isPaused ? 'Wznów' : 'Pauza'),
              ),
              FilledButton.icon(
                onPressed: _isSaving ? null : _stopAndSaveRecording,
                icon: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.stop_rounded),
                label: Text(_isSaving ? 'Zapisuję…' : 'Zatrzymaj i zapisz'),
              ),
              TextButton.icon(
                onPressed: _isSaving ? null : _confirmCancelRecording,
                icon: const Icon(Icons.delete_outline_rounded),
                label: const Text('Odrzuć'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _storiesSection() {
    final palette = context.lullabayColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Zapisane bajki',
          style: LullabayTypography.displayLarge.copyWith(
            fontSize: 21,
            color: palette.charcoal,
          ),
        ),
        const SizedBox(height: 10),
        if (_isLoading)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: CircularProgressIndicator(),
            ),
          )
        else if (_loadFailed)
          _sectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Nie udało się wczytać lokalnych nagrań.'),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: _loadStories,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Spróbuj ponownie'),
                ),
              ],
            ),
          )
        else if (_stories.isEmpty)
          _sectionCard(
            child: Text(
              'Nie masz jeszcze nagranych bajek. Po zapisaniu znajdziesz je tutaj.',
              style: LullabayTypography.bodyMedium.copyWith(
                color: palette.mutedText,
              ),
            ),
          )
        else
          ..._stories.map(_storyCard),
      ],
    );
  }

  Widget _storyCard(ParentVoiceStory story) {
    final palette = context.lullabayColors;
    final isActive = _activePlayerStoryId == story.id;
    final isPlaying = isActive && (_playerState?.playing ?? false);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: _sectionCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    story.title,
                    style: LullabayTypography.bodyMedium.copyWith(
                      fontWeight: FontWeight.w700,
                      color: palette.charcoal,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Usuń nagranie',
                  onPressed: () => _deleteStory(story),
                  icon: const Icon(Icons.delete_outline_rounded),
                ),
              ],
            ),
            Text(
              '${_formatDate(story.createdAt)} · ${_formatDuration(story.duration)}',
              style: LullabayTypography.labelSmall.copyWith(
                color: palette.mutedText,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              story.storyText,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: LullabayTypography.bodyMedium.copyWith(
                color: palette.charcoal,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _togglePlayback(story),
                  icon: Icon(
                    isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  ),
                  label: Text(
                    isPlaying
                        ? 'Wstrzymaj odsłuch'
                        : isActive
                        ? 'Wznów odsłuch'
                        : 'Odsłuchaj',
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: _canExportFiles ? () => _exportStory(story) : null,
                  icon: const Icon(Icons.ios_share_rounded),
                  label: const Text('Eksportuj'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionCard({required Widget child}) {
    final palette = context.lullabayColors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.cream,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.border),
      ),
      child: child,
    );
  }

  Widget _noticeCard({
    required IconData icon,
    required String title,
    required String message,
  }) {
    final palette = context.lullabayColors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.cream,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 30, color: palette.primaryDark),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: LullabayTypography.bodyMedium.copyWith(
              color: palette.charcoal,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: LullabayTypography.bodyMedium.copyWith(
              color: palette.mutedText,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (duration.inHours > 0) return '${duration.inHours}:$minutes:$seconds';
    return '$minutes:$seconds';
  }

  String _formatDate(DateTime date) {
    final localDate = date.toLocal();
    final day = localDate.day.toString().padLeft(2, '0');
    final month = localDate.month.toString().padLeft(2, '0');
    return '$day.$month.${localDate.year}';
  }
}
