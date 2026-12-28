import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/typography.dart';
import 'package:lullabay/core/providers/c8_video_providers.dart';
import 'package:lullabay/data/repositories/c8_video_project_repository.dart';
import 'package:lullabay/data/services/c8_video_capture_exception.dart';
import 'package:lullabay/data/services/c8_video_project_service.dart';

/// Camera and microphone are initialized only after the user presses the
/// explicit consent/action button. Recording is never started in the background.
class C8VideoCaptureScreen extends ConsumerStatefulWidget {
  const C8VideoCaptureScreen({super.key});

  @override
  ConsumerState<C8VideoCaptureScreen> createState() =>
      _C8VideoCaptureScreenState();
}

class _C8VideoCaptureScreenState extends ConsumerState<C8VideoCaptureScreen>
    with WidgetsBindingObserver {
  CameraController? _controller;
  Timer? _autoStopTimer;
  bool _initializing = false;
  bool _startingRecording = false;
  bool _recording = false;
  bool _saving = false;
  bool _appInactive = false;
  String? _message;
  DateTime? _recordedAt;

  bool get _androidSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _autoStopTimer?.cancel();
    final controller = _controller;
    _controller = null;
    if (controller != null) unawaited(controller.dispose());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _appInactive = false;
      return;
    }

    _appInactive = true;
    _autoStopTimer?.cancel();
    if (_startingRecording) return;
    final controller = _controller;
    if (_recording && controller?.value.isRecordingVideo == true) {
      unawaited(_stopRecording(returnToProject: false));
    } else {
      unawaited(_disposeCamera());
    }
  }

  Future<void> _initializeCamera() async {
    if (_initializing || _controller != null || !_androidSupported) return;
    setState(() {
      _initializing = true;
      _message = null;
    });

    CameraController? nextController;
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        throw const C8VideoCaptureException(
          'Nie znaleziono kamery w tym urządzeniu.',
        );
      }
      final selectedCamera = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      nextController = CameraController(
        selectedCamera,
        ResolutionPreset.medium,
        enableAudio: true,
      );
      await nextController.initialize();
      if (!mounted || _appInactive) {
        await nextController.dispose();
        return;
      }
      setState(() {
        _controller = nextController;
        _message = null;
      });
    } on CameraException catch (error) {
      if (nextController != null) await nextController.dispose();
      if (!mounted) return;
      setState(() => _message = _cameraPermissionMessage(error));
    } on C8VideoCaptureException catch (error) {
      if (nextController != null) await nextController.dispose();
      if (!mounted) return;
      setState(() => _message = error.message);
    } catch (_) {
      if (nextController != null) await nextController.dispose();
      if (!mounted) return;
      setState(
        () => _message = 'Nie udało się uruchomić aparatu. Spróbuj ponownie.',
      );
    } finally {
      if (mounted) setState(() => _initializing = false);
    }
  }

  String _cameraPermissionMessage(CameraException error) {
    if (error.code.contains('AudioAccessDenied')) {
      return 'Do nagrania z dźwiękiem potrzebna jest zgoda na mikrofon. '
          'Możesz zmienić ją w ustawieniach Androida.';
    }
    if (error.code.contains('CameraAccessDenied')) {
      return 'Potrzebna jest zgoda na aparat. Możesz zmienić ją w ustawieniach Androida.';
    }
    return 'Nie udało się uruchomić aparatu i mikrofonu. Sprawdź uprawnienia i spróbuj ponownie.';
  }

  Future<void> _startRecording() async {
    final controller = _controller;
    if (controller == null ||
        !controller.value.isInitialized ||
        _startingRecording ||
        _recording ||
        _saving) {
      return;
    }

    setState(() {
      _startingRecording = true;
      _message = null;
    });
    try {
      await controller.startVideoRecording(enablePersistentRecording: false);
      if (!mounted || _appInactive) {
        if (controller.value.isRecordingVideo) {
          final abandonedCapture = await controller.stopVideoRecording();
          final abandonedFile = File(abandonedCapture.path);
          if (await abandonedFile.exists()) await abandonedFile.delete();
        }
        await _disposeCamera();
        return;
      }
      _recordedAt = DateTime.now();
      setState(() {
        _recording = true;
        _startingRecording = false;
      });
      _autoStopTimer = Timer(const Duration(seconds: 1), () {
        unawaited(_stopRecording());
      });
    } on CameraException catch (error) {
      if (!mounted) {
        await _disposeCamera();
        return;
      }
      setState(() {
        _startingRecording = false;
        _recording = false;
        _message = _cameraPermissionMessage(error);
      });
      if (_appInactive) await _disposeCamera();
    } catch (_) {
      if (!mounted) {
        await _disposeCamera();
        return;
      }
      setState(() {
        _startingRecording = false;
        _recording = false;
        _message = 'Nie udało się rozpocząć nagrania. Spróbuj ponownie.';
      });
      if (_appInactive) await _disposeCamera();
    }
  }

  Future<void> _stopRecording({bool returnToProject = true}) async {
    if (_saving) return;
    _autoStopTimer?.cancel();
    final controller = _controller;
    if (controller == null || !controller.value.isRecordingVideo) {
      if (mounted) {
        setState(() {
          _recording = false;
          _startingRecording = false;
        });
      }
      return;
    }

    setState(() {
      _saving = true;
      _recording = false;
      _message = 'Sprawdzam dźwięk i przygotowuję klip do 1 sekundy…';
    });

    try {
      final capturedFile = await controller.stopVideoRecording();
      final recordedAt = _recordedAt ?? DateTime.now();
      await _disposeCamera();
      final clip = await ref
          .read(c8VideoCaptureProcessorProvider)
          .processAndSave(
            capturedPath: capturedFile.path,
            recordedAt: recordedAt,
          );
      if (!mounted) return;
      ref.invalidate(c8VideoProjectProvider);
      if (returnToProject && !_appInactive) {
        context.pop(true);
      } else {
        setState(() {
          _saving = false;
          _message =
              'Klip zapisano lokalnie (${clip.durationMilliseconds} ms). '
              'Wróć do projektu, aby obejrzeć sekwencję.';
        });
      }
    } on C8VideoDailyLimitException {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _message =
            'Na tę lokalną datę jest już zapisany klip. '
            'Usuń go w projekcie, jeśli chcesz nagrać ponownie.';
      });
      await _disposeCamera();
    } on C8VideoCaptureException catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _message = error.message;
      });
      await _disposeCamera();
    } on CameraException catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _message = _cameraPermissionMessage(error);
      });
      await _disposeCamera();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _message = 'Nie udało się zapisać klipu lokalnie. Spróbuj ponownie.';
      });
      await _disposeCamera();
    }
  }

  Future<void> _disposeCamera() async {
    final controller = _controller;
    _controller = null;
    if (mounted) {
      setState(() {
        _recording = false;
        _startingRecording = false;
      });
    }
    if (controller != null) await controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.lullabayColors;
    final controller = _controller;

    return PopScope<Object?>(
      canPop: !_startingRecording && !_recording && !_saving,
      child: Scaffold(
        backgroundColor: palette.sand,
        appBar: AppBar(title: const Text('Nagraj jeden klip')),
        body: SafeArea(
          child: !_androidSupported
              ? const _UnsupportedVideoPlatform()
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                      child: Text(
                        'Nagranie uruchamiasz ręcznie. Klip zatrzyma się automatycznie po maksymalnie 1 sekundzie i musi zawierać dźwięk.',
                        style: LullabayTypography.bodyMedium.copyWith(
                          color: palette.mutedText,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Center(
                        child:
                            controller != null && controller.value.isInitialized
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(22),
                                child: AspectRatio(
                                  aspectRatio: controller.value.aspectRatio,
                                  child: CameraPreview(controller),
                                ),
                              )
                            : _CameraPlaceholder(
                                initializing: _initializing,
                                message: _message,
                              ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_message != null &&
                              controller != null &&
                              !_saving)
                            Text(
                              _message!,
                              textAlign: TextAlign.center,
                              style: LullabayTypography.labelSmall.copyWith(
                                color: palette.mutedText,
                              ),
                            ),
                          if (_message != null &&
                              controller != null &&
                              !_saving)
                            const SizedBox(height: 8),
                          if (controller == null)
                            FilledButton.icon(
                              onPressed: _initializing
                                  ? null
                                  : _initializeCamera,
                              icon: _initializing
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.videocam_outlined),
                              label: Text(
                                _initializing
                                    ? 'Uruchamiam…'
                                    : 'Włącz aparat i mikrofon',
                              ),
                            )
                          else if (_saving)
                            const Center(child: CircularProgressIndicator())
                          else if (_recording)
                            FilledButton.icon(
                              onPressed: () => _stopRecording(),
                              icon: const Icon(Icons.stop_circle_outlined),
                              label: const Text('Zatrzymaj teraz'),
                            )
                          else
                            FilledButton.icon(
                              onPressed: _startingRecording
                                  ? null
                                  : _startRecording,
                              icon: _startingRecording
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.fiber_manual_record),
                              label: Text(
                                _startingRecording
                                    ? 'Przygotowuję…'
                                    : 'Nagraj do 1 sekundy',
                              ),
                            ),
                          const SizedBox(height: 10),
                          Text(
                            'Po nagraniu zapisujemy wyłącznie przycięty klip w pamięci aplikacji. Nie dodajemy lokalizacji ani nie wysyłamy pliku.',
                            textAlign: TextAlign.center,
                            style: LullabayTypography.labelSmall.copyWith(
                              color: palette.mutedText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _CameraPlaceholder extends StatelessWidget {
  final bool initializing;
  final String? message;

  const _CameraPlaceholder({required this.initializing, required this.message});

  @override
  Widget build(BuildContext context) {
    final palette = context.lullabayColors;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: palette.cream,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.videocam_outlined, size: 42, color: palette.primaryDark),
          const SizedBox(height: 14),
          Text(
            initializing
                ? 'Oczekuję na systemową zgodę na aparat i mikrofon…'
                : message ??
                      'Podgląd kamery uruchomi się dopiero po Twoim wyborze.',
            textAlign: TextAlign.center,
            style: LullabayTypography.bodyMedium.copyWith(
              color: palette.mutedText,
            ),
          ),
        ],
      ),
    );
  }
}

class _UnsupportedVideoPlatform extends StatelessWidget {
  const _UnsupportedVideoPlatform();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          'Nagrywanie filmów jest obecnie dostępne tylko na Androidzie.',
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
