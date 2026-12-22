import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lullabay/core/settings/theme_mode_preference.dart';
import 'package:lullabay/data/repositories/theme_mode_preference_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('motyw domyślny i nieznana wartość używają ustawienia System', () async {
    final repository = ThemeModePreferenceRepository();

    expect(await repository.load(), ThemeModePreference.system);
    expect(
      ThemeModePreference.fromStorage('future-value'),
      ThemeModePreference.system,
    );
  });

  test('każda opcja mapuje się na prawidłowy ThemeMode', () {
    expect(ThemeModePreference.light.toThemeMode(), ThemeMode.light);
    expect(ThemeModePreference.dark.toThemeMode(), ThemeMode.dark);
    expect(ThemeModePreference.system.toThemeMode(), ThemeMode.system);
    expect(
      ThemeModePreference.values.map((mode) => mode.label).toList(),
      ['Jasny', 'Ciemny', 'System'],
    );
  });

  test('wybrany motyw jest zapisywany i odczytywany lokalnie', () async {
    final repository = ThemeModePreferenceRepository();

    for (final preference in ThemeModePreference.values) {
      await repository.save(preference);
      expect(await repository.load(), preference);
    }
  });
}
