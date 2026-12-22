import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_profile.dart';

/// Repozytorium profilu użytkownika — zapis lokalny (offline-first).
///
/// Profil to pojedynczy rekord, dlatego używamy shared_preferences (JSON).
/// Treści edukacyjne są dołączone jako lokalne zasoby JSON w `assets/data/`.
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
    final saved = await prefs.setString(_key, jsonEncode(profile.toJson()));
    if (!saved) throw StateError('Nie udało się zapisać profilu użytkownika.');
  }

  /// Usuwa profil z urządzenia (powrót do onboardingu).
  Future<void> clearProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final removed = await prefs.remove(_key);
    if (!removed) throw StateError('Nie udało się usunąć profilu użytkownika.');
  }
}
