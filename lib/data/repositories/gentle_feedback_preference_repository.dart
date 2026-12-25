import 'package:shared_preferences/shared_preferences.dart';

import '../../core/settings/gentle_feedback_preference.dart';

class GentleFeedbackPreferenceRepository {
  final Future<SharedPreferences> Function() _preferencesLoader;

  GentleFeedbackPreferenceRepository({
    Future<SharedPreferences> Function()? preferencesLoader,
  }) : _preferencesLoader = preferencesLoader ?? SharedPreferences.getInstance;

  Future<GentleFeedbackPreference> load() async {
    final preferences = await _preferencesLoader();
    return GentleFeedbackPreference(
      enabled: preferences.getBool(GentleFeedbackPreference.storageKey) ?? false,
    );
  }

  Future<void> save(GentleFeedbackPreference preference) async {
    final preferences = await _preferencesLoader();
    final saved = await preferences.setBool(
      GentleFeedbackPreference.storageKey,
      preference.enabled,
    );
    if (!saved) {
      throw StateError('Nie udało się zapisać preferencji krótkich potwierdzeń.');
    }
  }
}
