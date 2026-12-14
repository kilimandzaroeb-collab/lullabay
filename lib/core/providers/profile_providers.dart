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
  Future<void> save(UserProfile profile) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      await ref.read(userProfileRepositoryProvider).saveProfile(profile);
      return profile;
    });
  }

  /// Usuwa profil z urządzenia (powrót do onboardingu).
  Future<void> clear() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      await ref.read(userProfileRepositoryProvider).clearProfile();
      return null;
    });
  }
}

/// Globalny provider profilu — używany przez routing i ekrany.
final userProfileProvider =
    AsyncNotifierProvider<UserProfileNotifier, UserProfile?>(
  UserProfileNotifier.new,
);
