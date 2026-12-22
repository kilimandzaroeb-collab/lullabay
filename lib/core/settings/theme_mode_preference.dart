import 'package:flutter/material.dart';

/// Persistent app-level theme choice exposed in Profile settings.
enum ThemeModePreference {
  light,
  dark,
  system;

  ThemeMode toThemeMode() => switch (this) {
        ThemeModePreference.light => ThemeMode.light,
        ThemeModePreference.dark => ThemeMode.dark,
        ThemeModePreference.system => ThemeMode.system,
      };

  String get storageValue => name;

  String get label => switch (this) {
        ThemeModePreference.light => 'Jasny',
        ThemeModePreference.dark => 'Ciemny',
        ThemeModePreference.system => 'System',
      };

  static ThemeModePreference fromStorage(String? value) =>
      ThemeModePreference.values.firstWhere(
        (preference) => preference.storageValue == value,
        orElse: () => ThemeModePreference.system,
      );
}
