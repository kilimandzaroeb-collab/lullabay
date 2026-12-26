import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/night_summary_preference_repository.dart';
import '../settings/night_summary_preference.dart';

final nightSummaryPreferenceRepositoryProvider =
    Provider<NightSummaryPreferenceRepository>(
      (ref) => NightSummaryPreferenceRepository(),
    );

final nightSummaryPreferenceProvider =
    AsyncNotifierProvider<
      NightSummaryPreferenceNotifier,
      NightSummaryPreference
    >(NightSummaryPreferenceNotifier.new);

class NightSummaryPreferenceNotifier
    extends AsyncNotifier<NightSummaryPreference> {
  Future<void> _writeQueue = Future<void>.value();

  @override
  Future<NightSummaryPreference> build() {
    return ref.watch(nightSummaryPreferenceRepositoryProvider).load();
  }

  Future<void> updateSettings(
    NightSummaryPreference Function(NightSummaryPreference current) update,
  ) {
    final operation = _writeQueue.then((_) async {
      final previous = state.asData?.value ?? await future;
      final next = update(previous);
      if (!next.isValid) {
        throw ArgumentError.value(next, 'preference', 'Nieprawidłowe okno.');
      }
      if (previous == next) return;

      state = AsyncData(next);
      try {
        await ref.read(nightSummaryPreferenceRepositoryProvider).save(next);
      } catch (_) {
        state = AsyncData(previous);
        rethrow;
      }
    });
    _writeQueue = operation.catchError((Object _) {});
    return operation;
  }
}
