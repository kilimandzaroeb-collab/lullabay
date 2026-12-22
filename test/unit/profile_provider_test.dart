import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lullabay/core/providers/profile_providers.dart';
import 'package:lullabay/data/models/user_profile.dart';
import 'package:lullabay/data/repositories/user_profile_repository.dart';

class _FakeUserProfileRepository extends UserProfileRepository {
  UserProfile? profile;
  bool failSave = false;
  bool failClear = false;

  _FakeUserProfileRepository(this.profile);

  @override
  Future<UserProfile?> getProfile() async => profile;

  @override
  Future<void> saveProfile(UserProfile value) async {
    if (failSave) throw StateError('save failed');
    profile = value;
  }

  @override
  Future<void> clearProfile() async {
    if (failClear) throw StateError('clear failed');
    profile = null;
  }
}

void main() {
  test('błąd zapisu jest propagowany, a poprzedni profil pozostaje w stanie',
      () async {
    final original = UserProfile(
      status: ProfileStatus.knowledge,
      updatedAt: DateTime(2026, 1, 1),
    );
    final repository = _FakeUserProfileRepository(original)..failSave = true;
    final container = ProviderContainer(
      overrides: [
        userProfileRepositoryProvider.overrideWith((ref) => repository),
      ],
    );
    addTearDown(container.dispose);

    await container.read(userProfileProvider.future);
    final updated = UserProfile(
      status: ProfileStatus.planning,
      updatedAt: DateTime(2026, 1, 2),
    );

    await expectLater(
      container.read(userProfileProvider.notifier).save(updated),
      throwsA(isA<StateError>()),
    );
    expect(container.read(userProfileProvider).asData?.value, same(original));
  });

  test('błąd usunięcia nie kasuje lokalnego stanu profilu', () async {
    final original = UserProfile(
      status: ProfileStatus.knowledge,
      updatedAt: DateTime(2026, 1, 1),
    );
    final repository = _FakeUserProfileRepository(original)..failClear = true;
    final container = ProviderContainer(
      overrides: [
        userProfileRepositoryProvider.overrideWith((ref) => repository),
      ],
    );
    addTearDown(container.dispose);

    await container.read(userProfileProvider.future);
    await expectLater(
      container.read(userProfileProvider.notifier).clear(),
      throwsA(isA<StateError>()),
    );
    expect(container.read(userProfileProvider).asData?.value, same(original));
  });
}
