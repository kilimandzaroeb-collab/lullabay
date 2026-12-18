import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/daily_suggestion_settings.dart';

class DailySuggestionSettingsRepository {
  static const String storageKey = 'lullabay.daily_suggestion_settings.v1';

  final Future<SharedPreferences> Function() _preferencesLoader;

  DailySuggestionSettingsRepository({
    Future<SharedPreferences> Function()? preferencesLoader,
  }) : _preferencesLoader =
            preferencesLoader ?? SharedPreferences.getInstance;

  Future<DailySuggestionSettings> load() async {
    final preferences = await _preferencesLoader();
    final raw = preferences.getString(storageKey);
    if (raw == null || raw.isEmpty) return DailySuggestionSettings.defaults;
    try {
      return DailySuggestionSettings.fromJson(jsonDecode(raw));
    } on FormatException {
      return DailySuggestionSettings.defaults;
    }
  }

  Future<void> save(DailySuggestionSettings settings) async {
    final preferences = await _preferencesLoader();
    final saved = await preferences.setString(
      storageKey,
      jsonEncode(settings.toJson()),
    );
    if (!saved) {
      throw StateError('Nie udało się zapisać ustawień podpowiedzi.');
    }
  }
}
