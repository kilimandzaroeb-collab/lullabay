import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/user_profile.dart';
import '../../data/repositories/user_profile_repository.dart';

/// Dostęp do repozytorium profilu (zapis lokalny, offline-first).
final userProfileRepositoryProvider = Provider<UserProfileRepository>((ref) {
  return UserProfileRepository();
});

/// Stan profilu użytkownika: null = jeszcze nie uzupełniony (onboarding).
class UserProfileNotifier extends AsyncNotifier<UserProfile?> {
  @override
  Future<UserProfile?> build() async {
    final repo = ref.watch(userProfileRepositoryProvider);
    return repo.getProfile();
  }

  /// Zapisuje profil na urządzeniu i aktualizuje stan.
  /// Błąd jest zachowany w stanie Riverpod i równocześnie propagowany do UI,
  /// aby ekran nie mógł potraktować nieudanego zapisu jak sukcesu.
  Future<void> save(UserProfile profile) async {
    final previousState = state;
    try {
      await ref.read(userProfileRepositoryProvider).saveProfile(profile);
      state = AsyncData(profile);
    } catch (error, stackTrace) {
      state = previousState.asData != null
          ? previousState
          : AsyncError(error, stackTrace);
      rethrow;
    }
  }

  /// Usuwa profil z urządzenia (powrót do onboardingu).
  Future<void> clear() async {
    final previousState = state;
    try {
      await ref.read(userProfileRepositoryProvider).clearProfile();
      state = const AsyncData(null);
    } catch (error, stackTrace) {
      state = previousState.asData != null
          ? previousState
          : AsyncError(error, stackTrace);
      rethrow;
    }
  }
}

/// Globalny provider profilu — używany przez routing i ekrany.
final userProfileProvider =
    AsyncNotifierProvider<UserProfileNotifier, UserProfile?>(
  UserProfileNotifier.new,
);
