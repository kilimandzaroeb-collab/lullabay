import 'package:flutter_test/flutter_test.dart';
import 'package:lullabay/data/models/user_profile.dart';

void main() {
  group('UserProfile JSON', () {
    test('roundtrip: toJson → fromJson zachowuje dane', () {
      final profile = UserProfile(
        status: ProfileStatus.pregnancy,
        gender: ProfileGender.woman,
        role: ProfileRole.pregnantPerson,
        dueDate: DateTime(2027, 3, 15),
        interests: const ['Sen dziecka', 'Żywienie'],
        babyLengthCm: 32.5,
        babyWeightG: 1800,
        updatedAt: DateTime(2026, 12, 14, 10, 30),
      );

      final restored = UserProfile.fromJson(profile.toJson());

      expect(restored.status, ProfileStatus.pregnancy);
      expect(restored.gender, ProfileGender.woman);
      expect(restored.role, ProfileRole.pregnantPerson);
      expect(restored.dueDate, DateTime(2027, 3, 15));
      expect(restored.birthDate, isNull);
      expect(restored.interests, ['Sen dziecka', 'Żywienie']);
      expect(restored.babyLengthCm, 32.5);
      expect(restored.babyWeightG, 1800);
      expect(restored.updatedAt, DateTime(2026, 12, 14, 10, 30));
    });

    test('tryb wiedzy ogólnej zachowuje się w lokalnym JSON', () {
      final profile = UserProfile(
        status: ProfileStatus.knowledge,
        gender: ProfileGender.man,
        interests: const ['Sen dziecka'],
        updatedAt: DateTime(2026, 12, 12),
      );

      final restored = UserProfile.fromJson(profile.toJson());

      expect(restored.status, ProfileStatus.knowledge);
      expect(restored.gender, ProfileGender.man);
      expect(restored.dueDate, isNull);
      expect(restored.birthDate, isNull);
      expect(restored.role, isNull);
      expect(restored.interests, ['Sen dziecka']);
      expect(restored.shouldHighlightCoParentingContent, isFalse);
    });

    test('wstrzymanie treści zachowuje lokalne dane, ale nie aktywuje roli', () {
      final profile = UserProfile(
        status: ProfileStatus.paused,
        role: ProfileRole.pregnantPerson,
        dueDate: DateTime(2027, 4, 2),
        interests: const ['Przygotowanie do porodu'],
        updatedAt: DateTime(2026, 12, 12),
      );

      final restored = UserProfile.fromJson(profile.toJson());

      expect(restored.status, ProfileStatus.paused);
      expect(restored.status.isGeneralMode, isTrue);
      expect(restored.status.pausesPregnancyContent, isTrue);
      expect(restored.dueDate, DateTime(2027, 4, 2));
      expect(restored.role, ProfileRole.pregnantPerson);
      expect(restored.shouldHighlightCoParentingContent, isFalse);
      expect(availableRolesFor(ProfileStatus.paused), isEmpty);
      expect(profileStatusFromValue('paused'), ProfileStatus.paused);
    });

    test('nieznany status w JSON → pregnancy (domyślny)', () {
      final profile = UserProfile.fromJson({
        'status': 'coś-nieznanego',
        'updatedAt': '2026-12-14T10:00:00.000',
      });

      expect(profile.status, ProfileStatus.pregnancy);
      expect(profile.gender, isNull);
      expect(profile.role, isNull);
      expect(profile.interests, isEmpty);
    });

    test('perspektywa mężczyzny nie zastępuje roli osoby w ciąży', () {
      final partner = UserProfile(
        status: ProfileStatus.pregnancy,
        gender: ProfileGender.man,
        role: ProfileRole.partner,
        updatedAt: DateTime(2026, 12, 12),
      );
      final pregnantMan = UserProfile(
        status: ProfileStatus.pregnancy,
        gender: ProfileGender.man,
        role: ProfileRole.pregnantPerson,
        updatedAt: DateTime(2026, 12, 12),
      );
      final expectantFather = UserProfile(
        status: ProfileStatus.pregnancy,
        role: ProfileRole.expectantFather,
        updatedAt: DateTime(2026, 12, 12),
      );

      expect(partner.shouldHighlightCoParentingContent, isTrue);
      expect(pregnantMan.shouldHighlightCoParentingContent, isFalse);
      expect(expectantFather.shouldHighlightCoParentingContent, isTrue);
    });

    test('statusy i role odtwarzane są z wartości JSON', () {
      expect(profileStatusFromValue('baby'), ProfileStatus.baby);
      expect(profileStatusFromValue('planning'), ProfileStatus.planning);
      expect(profileStatusFromValue('knowledge'), ProfileStatus.knowledge);
      expect(profileStatusFromValue(null), ProfileStatus.pregnancy);
      expect(profileGenderFromValue('man'), ProfileGender.man);
      expect(profileGenderFromValue('woman'), ProfileGender.woman);
      expect(profileGenderFromValue('unknown'), isNull);
      expect(profileRoleFromValue('father'), ProfileRole.father);
      expect(profileRoleFromValue('expectant_father'), ProfileRole.expectantFather);
      expect(profileRoleFromValue('unknown'), isNull);
      expect(
        availableRolesFor(ProfileStatus.baby),
        containsAll([ProfileRole.mother, ProfileRole.father, ProfileRole.caregiver]),
      );
      expect(
        availableRolesFor(ProfileStatus.pregnancy),
        contains(ProfileRole.expectantFather),
      );
      expect(availableRolesFor(ProfileStatus.knowledge), isEmpty);
    });
  });
}
