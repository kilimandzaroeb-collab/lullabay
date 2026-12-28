import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:just_audio_background/just_audio_background.dart';

import 'core/design/app_theme.dart';
import 'core/providers/c8_video_providers.dart';
import 'core/providers/night_feeding_provider.dart';
import 'core/providers/profile_providers.dart';
import 'core/providers/theme_mode_provider.dart';
import 'core/settings/theme_mode_preference.dart';
import 'data/models/user_profile.dart';
import 'presentation/routing/app_router.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    await JustAudioBackground.init(
      androidNotificationChannelId: 'lullabay.c9.audio.playback',
      androidNotificationChannelName: 'Odtwarzanie dźwięku',
      androidNotificationChannelDescription:
          'Sterowanie aktywnym odtwarzaniem dźwięku w tle.',
      androidNotificationOngoing: false,
      androidStopForegroundOnPause: false,
    );
  }
  runApp(const ProviderScope(child: LullabayApp()));
}

class LullabayApp extends ConsumerStatefulWidget {
  const LullabayApp({super.key});

  @override
  ConsumerState<LullabayApp> createState() => _LullabayAppState();
}

class _LullabayAppState extends ConsumerState<LullabayApp>
    with WidgetsBindingObserver {
  late final GoRouter _router = AppRouter().router;
  bool _checkingC8Draft = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_maybeCreateBirthdayVideoDraft());
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_maybeCreateBirthdayVideoDraft());
    }
  }

  Future<void> _maybeCreateBirthdayVideoDraft() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    if (_checkingC8Draft) return;
    _checkingC8Draft = true;
    try {
      final profile = await ref.read(userProfileProvider.future);
      // Do not infer an age or use retained dates while the profile is paused.
      if (!mounted || profile?.status != ProfileStatus.baby) return;
      final birthDate = profile!.birthDate;
      if (birthDate == null) return;
      final draft = await ref
          .read(c8VideoProjectServiceProvider)
          .ensureBirthdayDraft(birthDate: birthDate, now: DateTime.now());
      if (draft != null && mounted) ref.invalidate(c8VideoProjectProvider);
    } catch (_) {
      debugPrint('C8 local birthday draft was not prepared.');
    } finally {
      _checkingC8Draft = false;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(userProfileProvider, (previous, next) {
      if (next.asData?.value != null) {
        unawaited(_maybeCreateBirthdayVideoDraft());
      }
    });
    final preference =
        ref.watch(themeModePreferenceProvider).asData?.value ??
        ThemeModePreference.system;
    final nightMode = ref.watch(nightFeedingModeProvider).asData?.value;
    final localNow =
        ref.watch(localClockProvider).asData?.value ?? DateTime.now();
    final nightModeActive = nightMode?.isActiveAt(localNow) ?? false;

    return MaterialApp.router(
      title: 'Lullabay',
      theme: buildLullabayTheme(dark: false),
      darkTheme: buildLullabayTheme(
        dark: true,
        nightFeedingMode: nightModeActive,
      ),
      themeMode: nightModeActive ? ThemeMode.dark : preference.toThemeMode(),
      themeAnimationDuration: nightModeActive
          ? Duration.zero
          : const Duration(milliseconds: 200),
      themeAnimationStyle: nightModeActive ? AnimationStyle.noAnimation : null,
      routerConfig: _router,
      debugShowCheckedModeBanner: false,
      builder: (context, child) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(
            disableAnimations: media.disableAnimations || nightModeActive,
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
