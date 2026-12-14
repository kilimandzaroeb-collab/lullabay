import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_profile.dart';

/// Repozytorium profilu użytkownika — zapis lokalny (offline-first).
///
/// Profil to pojedynczy rekord, dlatego używamy shared_preferences (JSON)
/// zamiast Isar (Isar zostaje dla treści modułów — wymaga build_runner).
class UserProfileRepository {
  static const String _key = 'lullabay_user_profile';

  /// Wczytuje profil z urządzenia. Zwraca null, jeśli jeszcze nie istnieje.
  Future<UserProfile?> getProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return null;
    try {
      return UserProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      // Uszkodzony zapis — traktujemy jak brak profilu.
      return null;
    }
  }

  /// Zapisuje (lub nadpisuje) profil na urządzeniu.
  Future<void> saveProfile(UserProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(profile.toJson()));
  }

  /// Usuwa profil z urządzenia (powrót do onboardingu).
  Future<void> clearProfile() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
