import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/content_library.dart';

/// Offline-first zapis ulubionych i historii czytania.
class ContentLibraryRepository {
  static const String storageKey = 'lullabay.content_library.v1';

  final Future<SharedPreferences> Function() _preferencesLoader;

  ContentLibraryRepository({
    Future<SharedPreferences> Function()? preferencesLoader,
  }) : _preferencesLoader =
            preferencesLoader ?? SharedPreferences.getInstance;

  Future<ContentLibraryState> load() async {
    final preferences = await _preferencesLoader();
    final raw = preferences.getString(storageKey);
    if (raw == null || raw.isEmpty) return ContentLibraryState.empty;

    try {
      return ContentLibraryState.fromJson(jsonDecode(raw));
    } on FormatException {
      // Uszkodzony wpis nie powinien blokować dostępu do lokalnych treści.
      return ContentLibraryState.empty;
    }
  }

  Future<void> save(ContentLibraryState state) async {
    final preferences = await _preferencesLoader();
    final saved = await preferences.setString(
      storageKey,
      jsonEncode(state.toJson()),
    );
    if (!saved) throw StateError('Nie udało się zapisać lokalnej biblioteki.');
  }
}
