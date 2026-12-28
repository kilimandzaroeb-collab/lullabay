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

  test(
    'brak preferencji, stary motyw systemowy i błędna wartość dają jasny',
    () async {
      final repository = ThemeModePreferenceRepository();

      expect(await repository.load(), ThemeModePreference.light);
      expect(
        ThemeModePreference.fromStorage('system'),
        ThemeModePreference.light,
      );
      expect(
        ThemeModePreference.fromStorage('future-value'),
        ThemeModePreference.light,
      );
    },
  );

  test('dostępne są tylko jawne motywy jasny i ciemny', () {
    expect(ThemeModePreference.light.toThemeMode(), ThemeMode.light);
    expect(ThemeModePreference.dark.toThemeMode(), ThemeMode.dark);
    expect(ThemeModePreference.values.map((mode) => mode.label).toList(), [
      'Jasny',
      'Ciemny',
    ]);
  });

  test('wybrany motyw jest zapisywany i odczytywany lokalnie', () async {
    final repository = ThemeModePreferenceRepository();

    for (final preference in ThemeModePreference.values) {
      await repository.save(preference);
      expect(await repository.load(), preference);
    }
  });
}
