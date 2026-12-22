import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/theme_mode_preference_repository.dart';
import '../settings/theme_mode_preference.dart';

final themeModePreferenceRepositoryProvider =
    Provider<ThemeModePreferenceRepository>(
  (ref) => ThemeModePreferenceRepository(),
);

final themeModePreferenceProvider =
    AsyncNotifierProvider<ThemeModePreferenceNotifier, ThemeModePreference>(
  ThemeModePreferenceNotifier.new,
);

class ThemeModePreferenceNotifier extends AsyncNotifier<ThemeModePreference> {
  Future<void> _writeQueue = Future<void>.value();

  @override
  Future<ThemeModePreference> build() {
    return ref.watch(themeModePreferenceRepositoryProvider).load();
  }

  Future<void> setPreference(ThemeModePreference preference) {
    final operation = _writeQueue.then((_) async {
      final previous = state.asData?.value ?? await future;
      if (previous == preference) return;

      // Apply immediately; restore the previous setting if persistence fails.
      state = AsyncData(preference);
      try {
        await ref
            .read(themeModePreferenceRepositoryProvider)
            .save(preference);
      } catch (_) {
        state = AsyncData(previous);
        rethrow;
      }
    });
    _writeQueue = operation.catchError((Object _) {});
    return operation;
  }
}
