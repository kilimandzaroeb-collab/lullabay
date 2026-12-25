import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/gentle_feedback_preference_repository.dart';
import '../settings/gentle_feedback_preference.dart';

final gentleFeedbackPreferenceRepositoryProvider =
    Provider<GentleFeedbackPreferenceRepository>(
  (ref) => GentleFeedbackPreferenceRepository(),
);

final gentleFeedbackPreferenceProvider =
    AsyncNotifierProvider<GentleFeedbackPreferenceNotifier,
        GentleFeedbackPreference>(
  GentleFeedbackPreferenceNotifier.new,
);

class GentleFeedbackPreferenceNotifier
    extends AsyncNotifier<GentleFeedbackPreference> {
  Future<void> _writeQueue = Future<void>.value();

  @override
  Future<GentleFeedbackPreference> build() {
    return ref.watch(gentleFeedbackPreferenceRepositoryProvider).load();
  }

  Future<void> setEnabled(bool enabled) {
    final operation = _writeQueue.then((_) async {
      final previous = state.asData?.value ?? await future;
      final next = previous.copyWith(enabled: enabled);
      if (previous == next) return;

      state = AsyncData(next);
      try {
        await ref.read(gentleFeedbackPreferenceRepositoryProvider).save(next);
      } catch (_) {
        state = AsyncData(previous);
        rethrow;
      }
    });
    _writeQueue = operation.catchError((Object _) {});
    return operation;
  }
}
