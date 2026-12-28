import 'package:flutter/material.dart';

/// Persistent app-level theme choice exposed in Profile settings.
enum ThemeModePreference {
  light,
  dark;

  ThemeMode toThemeMode() => switch (this) {
    ThemeModePreference.light => ThemeMode.light,
    ThemeModePreference.dark => ThemeMode.dark,
  };

  String get storageValue => name;

  String get label => switch (this) {
    ThemeModePreference.light => 'Jasny',
    ThemeModePreference.dark => 'Ciemny',
  };

  /// Old or unknown values fall back to the stable light theme.
  static ThemeModePreference fromStorage(String? value) =>
      value == ThemeModePreference.dark.storageValue
      ? ThemeModePreference.dark
      : ThemeModePreference.light;
}
