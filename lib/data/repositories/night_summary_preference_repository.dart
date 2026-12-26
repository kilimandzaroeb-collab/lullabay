import 'package:shared_preferences/shared_preferences.dart';

import '../../core/settings/night_summary_preference.dart';

class NightSummaryPreferenceRepository {
  final Future<SharedPreferences> Function() _preferencesLoader;

  NightSummaryPreferenceRepository({
    Future<SharedPreferences> Function()? preferencesLoader,
  }) : _preferencesLoader = preferencesLoader ?? SharedPreferences.getInstance;

  Future<NightSummaryPreference> load() async {
    final preferences = await _preferencesLoader();
    return NightSummaryPreference.fromStorage(
      preferences.getString(NightSummaryPreference.storageKey),
    );
  }

  Future<void> save(NightSummaryPreference preference) async {
    if (!preference.isValid) {
      throw ArgumentError.value(
        preference,
        'preference',
        'Nieprawidłowe ustawienia podsumowania nocy.',
      );
    }

    final preferences = await _preferencesLoader();
    final saved = await preferences.setString(
      NightSummaryPreference.storageKey,
      preference.toStorage(),
    );
    if (!saved) {
      throw StateError('Nie udało się zapisać ustawień podsumowania nocy.');
    }
  }
}
