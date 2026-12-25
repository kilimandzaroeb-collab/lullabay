import 'user_profile.dart';

/// Optional interest bundles for a fast, local-only onboarding path.
///
/// A preset never infers a family stage, role, gender, dates, or measurements.
/// It only stores the explicitly chosen interests in general-knowledge mode.
enum OnboardingQuickPreset {
  preparationAndRelationships,
  everydayCare,
  growthAndPlay,
}

extension OnboardingQuickPresetX on OnboardingQuickPreset {
  String get label => switch (this) {
    OnboardingQuickPreset.preparationAndRelationships =>
      'Przygotowanie i relacje',
    OnboardingQuickPreset.everydayCare => 'Codzienna opieka',
    OnboardingQuickPreset.growthAndPlay => 'Rozwój i zabawa',
  };

  String get description => switch (this) {
    OnboardingQuickPreset.preparationAndRelationships =>
      'Przygotowanie do porodu oraz relacje i komunikacja.',
    OnboardingQuickPreset.everydayCare => 'Sen dziecka, karmienie i żywienie.',
    OnboardingQuickPreset.growthAndPlay =>
      'Rozwój dziecka oraz pomysły na zabawę.',
  };

  List<String> get interests => switch (this) {
    OnboardingQuickPreset.preparationAndRelationships => const [
      'Przygotowanie do porodu',
      'Relacje i komunikacja',
    ],
    OnboardingQuickPreset.everydayCare => const [
      'Sen dziecka',
      'Karmienie piersią',
      'Żywienie',
    ],
    OnboardingQuickPreset.growthAndPlay => const [
      'Rozwój dziecka',
      'Zabawy i Montessori',
    ],
  };

  /// Creates the minimal profile used by the quick-start path.
  UserProfile toProfile({required DateTime updatedAt}) => UserProfile(
    status: ProfileStatus.knowledge,
    interests: interests,
    updatedAt: updatedAt,
  );
}
