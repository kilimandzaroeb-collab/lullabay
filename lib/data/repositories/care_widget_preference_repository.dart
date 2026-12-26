import 'package:shared_preferences/shared_preferences.dart';

/// Stores only whether this device may show the optional feeding-time widget.
/// The widget stays disabled unless the user explicitly enables it.
class CareWidgetPreferenceRepository {
  static const String storageKey = 'lullabay.care_feeding_widget_enabled.v1';

  final Future<SharedPreferences> Function() _preferencesLoader;

  CareWidgetPreferenceRepository({
    Future<SharedPreferences> Function()? preferencesLoader,
  }) : _preferencesLoader = preferencesLoader ?? SharedPreferences.getInstance;

  Future<bool> loadEnabled() async {
    final preferences = await _preferencesLoader();
    return preferences.getBool(storageKey) ?? false;
  }

  Future<void> saveEnabled(bool enabled) async {
    final preferences = await _preferencesLoader();
    final saved = await preferences.setBool(storageKey, enabled);
    if (!saved) {
      throw StateError('Nie udało się zapisać ustawienia widgetu karmienia.');
    }
  }
}
