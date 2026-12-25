import 'package:flutter_test/flutter_test.dart';
import 'package:lullabay/data/models/onboarding_quick_preset.dart';
import 'package:lullabay/data/models/user_profile.dart';

void main() {
  test('every quick preset contains only known, non-duplicate interests', () {
    for (final preset in OnboardingQuickPreset.values) {
      expect(preset.label.trim(), isNotEmpty);
      expect(preset.description.trim(), isNotEmpty);
      expect(preset.interests, isNotEmpty);
      expect(preset.interests.toSet(), hasLength(preset.interests.length));
      expect(availableInterests, containsAll(preset.interests));
    }
  });

  test('presets only bundle the explicitly listed topic interests', () {
    expect(OnboardingQuickPreset.preparationAndRelationships.interests, [
      'Przygotowanie do porodu',
      'Relacje i komunikacja',
    ]);
    expect(OnboardingQuickPreset.everydayCare.interests, [
      'Sen dziecka',
      'Karmienie piersią',
      'Żywienie',
    ]);
    expect(OnboardingQuickPreset.growthAndPlay.interests, [
      'Rozwój dziecka',
      'Zabawy i Montessori',
    ]);
  });

  test('quick profile contains only general mode and chosen interests', () {
    final updatedAt = DateTime.utc(2026, 12, 12, 12);
    final profile = OnboardingQuickPreset.everydayCare.toProfile(
      updatedAt: updatedAt,
    );

    expect(profile.status, ProfileStatus.knowledge);
    expect(profile.gender, isNull);
    expect(profile.role, isNull);
    expect(profile.dueDate, isNull);
    expect(profile.birthDate, isNull);
    expect(profile.babyLengthCm, isNull);
    expect(profile.babyWeightG, isNull);
    expect(profile.interests, ['Sen dziecka', 'Karmienie piersią', 'Żywienie']);
    expect(profile.updatedAt, updatedAt);
  });
}
