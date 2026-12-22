import 'package:shared_preferences/shared_preferences.dart';

import '../../core/settings/theme_mode_preference.dart';

class ThemeModePreferenceRepository {
  static const String storageKey = 'lullabay.theme_mode.v1';

  final Future<SharedPreferences> Function() _preferencesLoader;

  ThemeModePreferenceRepository({
    Future<SharedPreferences> Function()? preferencesLoader,
  }) : _preferencesLoader = preferencesLoader ?? SharedPreferences.getInstance;

  Future<ThemeModePreference> load() async {
    final preferences = await _preferencesLoader();
    return ThemeModePreference.fromStorage(preferences.getString(storageKey));
  }

  Future<void> save(ThemeModePreference preference) async {
    final preferences = await _preferencesLoader();
    final saved = await preferences.setString(
      storageKey,
      preference.storageValue,
    );
    if (!saved) {
      throw StateError('Nie udało się zapisać preferencji motywu.');
    }
  }
}
