import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:lullabay/core/services/care_widget_platform_bridge.dart';
import 'package:lullabay/data/repositories/care_widget_preference_repository.dart';

final careWidgetPreferenceRepositoryProvider =
    Provider<CareWidgetPreferenceRepository>(
      (ref) => CareWidgetPreferenceRepository(),
    );

final careWidgetPlatformBridgeProvider = Provider<CareWidgetPlatformBridge>(
  (ref) => const CareWidgetPlatformBridge(),
);

final careWidgetEnabledProvider =
    AsyncNotifierProvider<CareWidgetEnabledNotifier, bool>(
      CareWidgetEnabledNotifier.new,
    );

/// Explicit, local opt-in. Disabled is the storage and first-run default.
class CareWidgetEnabledNotifier extends AsyncNotifier<bool> {
  Future<void> _writeQueue = Future<void>.value();

  @override
  Future<bool> build() {
    return ref.read(careWidgetPreferenceRepositoryProvider).loadEnabled();
  }

  Future<void> setEnabled(bool enabled) {
    final operation = _writeQueue.then((_) async {
      final previous = state.asData?.value ?? await future;
      if (previous == enabled) return;

      state = AsyncData(enabled);
      try {
        await ref
            .read(careWidgetPreferenceRepositoryProvider)
            .saveEnabled(enabled);
        await ref.read(careWidgetPlatformBridgeProvider).refreshWidget();
      } catch (_) {
        state = AsyncData(previous);
        rethrow;
      }
    });
    _writeQueue = operation.catchError((Object _) {});
    return operation;
  }
}
