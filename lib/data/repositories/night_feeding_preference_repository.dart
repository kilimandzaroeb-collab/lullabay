import 'package:shared_preferences/shared_preferences.dart';

import '../../core/settings/night_feeding_preference.dart';

/// Persists only the optional schedule; manual overrides remain in memory.
class NightFeedingPreferenceRepository {
  static const String storageKey = 'lullabay.night_feeding.v1';

  final Future<SharedPreferences> Function() _preferencesLoader;

  NightFeedingPreferenceRepository({
    Future<SharedPreferences> Function()? preferencesLoader,
  }) : _preferencesLoader = preferencesLoader ?? SharedPreferences.getInstance;

  Future<NightFeedingPreference> load() async {
    final preferences = await _preferencesLoader();
    return NightFeedingPreference.fromStorage(
      preferences.getString(storageKey),
    );
  }

  Future<void> save(NightFeedingPreference preference) async {
    if (!preference.isValid) {
      throw ArgumentError.value(
        preference,
        'preference',
        'Nieprawidłowy harmonogram.',
      );
    }

    final preferences = await _preferencesLoader();
    final saved = await preferences.setString(
      storageKey,
      preference.toStorage(),
    );
    if (!saved) {
      throw StateError('Nie udało się zapisać harmonogramu trybu karmienia.');
    }
  }
}
