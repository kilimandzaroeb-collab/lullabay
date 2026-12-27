import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';

import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/typography.dart';
import 'package:lullabay/core/providers/c8_video_providers.dart';
import 'package:lullabay/data/models/c8_video_project.dart';
import 'package:lullabay/data/services/c8_video_film_share_service.dart';

/// Preview of the source sequence or the separately generated local film.
/// Sharing is available only for a film, after playback has visibly begun.
class C8VideoPreviewScreen extends ConsumerStatefulWidget {
  final List<C8VideoClip> clips;
  final C8VideoFilmDraft? filmDraft;

  const C8VideoPreviewScreen.sequence({super.key, required this.clips})
    : filmDraft = null;

  const C8VideoPreviewScreen.film({super.key, required C8VideoFilmDraft draft})
    : clips = const [],
      filmDraft = draft;

  @override
  ConsumerState<C8VideoPreviewScreen> createState() =>
      _C8VideoPreviewScreenState();
}

class _C8VideoPreviewScreenState extends ConsumerState<C8VideoPreviewScreen>
    with WidgetsBindingObserver {
  final PageController _pageController = PageController();
  final C8VideoFilmShareService _shareService = C8VideoFilmShareService();
  VideoPlayerController? _videoController;
  List<_PreviewItem> _items = const [];
  int _currentIndex = 0;
  bool _loadingFiles = true;
  bool _loadingVideo = false;
  bool _hasPreviewedFilm = false;
  bool _sharing = false;
  String? _error;

  bool get _isFilm => widget.filmDraft != null;
  bool get _androidSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_loadItems());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) return;
    final controller = _videoController;
    if (controller?.value.isPlaying == true) unawaited(controller!.pause());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pageController.dispose();
    final controller = _videoController;
    _videoController = null;
    if (controller != null) {
      controller.removeListener(_handleVideoProgress);
      unawaited(controller.dispose());
    }
    super.dispose();
  }

  Future<void> _loadItems() async {
    try {
      final repository = ref.read(c8VideoProjectRepositoryProvider);
      final items = <_PreviewItem>[];
      if (widget.filmDraft != null) {
        final file = await repository.fileForFilmDraft(widget.filmDraft);
        if (file == null || !await file.exists()) {
          throw const FileSystemException(
            'Nie znaleziono lokalnego szkicu filmu.',
          );
        }
        items.add(_PreviewItem(path: file.path, label: 'Lokalny szkic filmu'));
      } else {
        for (var index = 0; index < widget.clips.length; index++) {
          final clip = widget.clips[index];
          final file = await repository.fileForClip(clip);
          if (!await file.exists()) continue;
          items.add(
            _PreviewItem(
              path: file.path,
              label:
                  '${index + 1} z ${widget.clips.length} · ${_formatDate(clip.localDateKey)}',
            ),
          );
        }
      }
      if (!mounted) return;
      if (items.isEmpty) {
        setState(() {
          _loadingFiles = false;
          _error = 'Nie ma lokalnych plików do podglądu.';
        });
        return;
      }
      setState(() {
        _items = items;
        _loadingFiles = false;
      });
      await _loadVideo(0);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingFiles = false;
        _error = 'Nie udało się otworzyć lokalnego podglądu. Spróbuj ponownie.';
      });
    }
  }

  Future<void> _loadVideo(int index) async {
    if (index < 0 || index >= _items.length) return;
    final previous = _videoController;
    _videoController = null;
    if (previous != null) {
      previous.removeListener(_handleVideoProgress);
      await previous.dispose();
    }
    if (!mounted) return;

    setState(() {
      _currentIndex = index;
      _loadingVideo = true;
      _error = null;
      if (_isFilm) _hasPreviewedFilm = false;
    });

    final controller = VideoPlayerController.file(File(_items[index].path));
    _videoController = controller;
    controller.addListener(_handleVideoProgress);
    try {
      await controller.initialize();
      await controller.setLooping(false);
      if (!mounted || _videoController != controller) return;
      setState(() => _loadingVideo = false);
    } catch (_) {
      if (!mounted || _videoController != controller) return;
      setState(() {
        _loadingVideo = false;
        _error = 'Nie udało się odtworzyć tego pliku na urządzeniu.';
      });
    }
  }

  void _handleVideoProgress() {
    if (!_isFilm || _hasPreviewedFilm || !mounted) return;
    final value = _videoController?.value;
    if (value == null || !value.isInitialized) return;
    final durationMs = value.duration.inMilliseconds;
    if (durationMs <= 0) return;
    final endToleranceMs = math.min(200, durationMs ~/ 10);
    final requiredMilliseconds = durationMs - endToleranceMs;
    if (value.position.inMilliseconds >= requiredMilliseconds) {
      setState(() => _hasPreviewedFilm = true);
    }
  }

  Future<void> _togglePlayback() async {
    final controller = _videoController;
    if (controller == null || !controller.value.isInitialized) return;
    if (controller.value.isPlaying) {
      await controller.pause();
    } else {
      if (controller.value.position >= controller.value.duration) {
        await controller.seekTo(Duration.zero);
      }
      await controller.play();
    }
    if (mounted) setState(() {});
  }

  Future<void> _shareFilm() async {
    final controller = _videoController;
    final draft = widget.filmDraft;
    if (draft == null ||
        !_hasPreviewedFilm ||
        controller == null ||
        !controller.value.isInitialized ||
        _sharing) {
      return;
    }
    setState(() => _sharing = true);
    try {
      final result = await _shareService.share(_items.first.path);
      if (!mounted) return;
      if (result == ShareResultStatus.success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Systemowe udostępnianie zostało otwarte.'),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Nie udało się otworzyć systemowego udostępniania.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.lullabayColors;
    if (!_androidSupported) {
      return Scaffold(
        appBar: AppBar(title: const Text('Podgląd wideo')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Podgląd filmów C8 w pierwszym wycinku jest dostępny tylko na Androidzie.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    final controller = _videoController;
    final isPlaying = controller?.value.isPlaying ?? false;

    return Scaffold(
      backgroundColor: palette.sand,
      appBar: AppBar(
        title: Text(_isFilm ? 'Podgląd filmu' : 'Sekwencja klipów'),
      ),
      body: SafeArea(
        child: _loadingFiles
            ? const Center(child: CircularProgressIndicator())
            : _error != null && _items.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(_error!, textAlign: TextAlign.center),
                ),
              )
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                    child: Text(
                      _isFilm
                          ? 'Najpierw odtwórz niemal cały film. Dopiero potem możesz osobno otworzyć systemowy arkusz udostępniania.'
                          : 'Klipy są ułożone chronologicznie. Przesuń w bok, aby przejść do kolejnego; każdy odtwarza się dopiero po Twoim wyborze.',
                      style: LullabayTypography.bodyMedium.copyWith(
                        color: palette.mutedText,
                      ),
                    ),
                  ),
                  Expanded(
                    child: PageView.builder(
                      controller: _pageController,
                      itemCount: _items.length,
                      onPageChanged: (index) => unawaited(_loadVideo(index)),
                      itemBuilder: (context, index) {
                        final selected = index == _currentIndex;
                        final activeController = selected ? controller : null;
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Container(
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: Colors.black,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Center(
                              child: !selected || _loadingVideo
                                  ? const CircularProgressIndicator()
                                  : activeController != null &&
                                        activeController.value.isInitialized
                                  ? AspectRatio(
                                      aspectRatio:
                                          activeController.value.aspectRatio,
                                      child: VideoPlayer(activeController),
                                    )
                                  : Text(
                                      _error ??
                                          'Nie udało się wczytać podglądu.',
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: Colors.white,
                                      ),
                                    ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _items.isEmpty ? '' : _items[_currentIndex].label,
                    style: LullabayTypography.labelSmall.copyWith(
                      color: palette.mutedText,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: LullabayTypography.labelSmall.copyWith(
                          color: palette.mutedText,
                        ),
                      ),
                    ),
                  IconButton.filledTonal(
                    onPressed:
                        _loadingVideo ||
                            controller == null ||
                            !controller.value.isInitialized
                        ? null
                        : _togglePlayback,
                    icon: Icon(
                      isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                    ),
                    tooltip: isPlaying ? 'Wstrzymaj' : 'Odtwórz podgląd',
                  ),
                  if (_isFilm) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
                      child: Text(
                        _hasPreviewedFilm
                            ? 'Podgląd obejrzany niemal do końca. Możesz teraz jawnie otworzyć arkusz udostępniania.'
                            : 'Odtwórz niemal cały film przed udostępnieniem.',
                        textAlign: TextAlign.center,
                        style: LullabayTypography.labelSmall.copyWith(
                          color: palette.mutedText,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _hasPreviewedFilm && !_sharing
                              ? _shareFilm
                              : null,
                          icon: _sharing
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.ios_share_rounded),
                          label: Text(
                            _sharing
                                ? 'Otwieram systemowe udostępnianie…'
                                : 'Udostępnij przez systemowy arkusz',
                          ),
                        ),
                      ),
                    ),
                  ] else
                    const SizedBox(height: 16),
                ],
              ),
      ),
    );
  }
}

class _PreviewItem {
  final String path;
  final String label;

  const _PreviewItem({required this.path, required this.label});
}

String _formatDate(String key) {
  final parts = key.split('-');
  if (parts.length != 3) return key;
  return '${parts[2]}.${parts[1]}.${parts[0]}';
}
