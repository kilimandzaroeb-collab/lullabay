import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/night_feeding_preference_repository.dart';
import '../settings/night_feeding_preference.dart';

final nightFeedingPreferenceRepositoryProvider =
    Provider<NightFeedingPreferenceRepository>(
      (ref) => NightFeedingPreferenceRepository(),
    );

final nightFeedingModeProvider =
    AsyncNotifierProvider<NightFeedingModeNotifier, NightFeedingModeState>(
      NightFeedingModeNotifier.new,
    );

/// Emits local wall-clock readings so a configured schedule updates while the
/// app remains open, and re-reads the system zone after clock/DST changes.
final localClockProvider = StreamProvider<DateTime>((ref) {
  final controller = StreamController<DateTime>();
  void emitLocalTime() {
    if (!controller.isClosed) controller.add(DateTime.now());
  }

  emitLocalTime();
  final timer = Timer.periodic(
    const Duration(seconds: 30),
    (_) => emitLocalTime(),
  );
  final lifecycleObserver = _LocalClockLifecycleObserver(emitLocalTime);
  WidgetsBinding.instance.addObserver(lifecycleObserver);
  ref.onDispose(() {
    timer.cancel();
    WidgetsBinding.instance.removeObserver(lifecycleObserver);
    controller.close();
  });
  return controller.stream;
});

class _LocalClockLifecycleObserver with WidgetsBindingObserver {
  final VoidCallback _onResume;

  _LocalClockLifecycleObserver(this._onResume);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _onResume();
  }
}

class NightFeedingModeNotifier extends AsyncNotifier<NightFeedingModeState> {
  Future<void> _writeQueue = Future<void>.value();

  @override
  Future<NightFeedingModeState> build() async {
    final preference = await ref
        .watch(nightFeedingPreferenceRepositoryProvider)
        .load();
    return NightFeedingModeState(preference: preference);
  }

  Future<void> setPreference(NightFeedingPreference preference) {
    if (!preference.isValid) {
      return Future<void>.error(
        ArgumentError.value(
          preference,
          'preference',
          'Nieprawidłowy harmonogram.',
        ),
      );
    }

    final operation = _writeQueue.then((_) async {
      final previous = state.asData?.value ?? await future;
      if (previous.preference == preference) return;

      final updated = previous.copyWith(preference: preference);
      state = AsyncData(updated);
      try {
        await ref
            .read(nightFeedingPreferenceRepositoryProvider)
            .save(preference);
      } catch (_) {
        final latest = state.asData?.value ?? updated;
        state = AsyncData(latest.copyWith(preference: previous.preference));
        rethrow;
      }
    });
    _writeQueue = operation.catchError((Object _) {});
    return operation;
  }

  /// A manual choice applies to this app session only; it never changes the
  /// saved schedule and returns to automatic mode after process restart.
  Future<void> setManualOverride(NightFeedingManualOverride override) async {
    final current = state.asData?.value ?? await future;
    state = AsyncData(current.copyWith(manualOverride: override));
  }
}
