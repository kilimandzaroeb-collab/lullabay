import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:lullabay/core/animations/lullabay_animations.dart';
import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/typography.dart';
import 'package:lullabay/core/providers/profile_providers.dart';
import 'package:lullabay/presentation/widgets/profile_form.dart';

/// Ekran startowy (onboarding) — pierwszy kontakt z aplikacją.
///
/// Użytkownik uzupełnia swoje dane i deklaruje potrzeby. Na tej podstawie
/// aplikacja dobiera adekwatne materiały z literatury. Dane zapisywane
/// lokalnie, bez konta. Profil można później zmienić w każdej chwili.
class OnboardingScreen extends ConsumerWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: LullabayColors.sand,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LullabayAnimations.fadeSlideUp(
                child: Text(
                  'Witaj w Lullabay',
                  style: LullabayTypography.displayLarge.copyWith(
                    color: LullabayColors.clay,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              LullabayAnimations.fadeSlideUp(
                duration: const Duration(milliseconds: 800),
                child: Text(
                  'Powiedz nam, na jakim etapie jesteś — dobierzemy materiały '
                  'z literatury do Twoich potrzeb. Wszystko zapisujemy lokalnie, '
                  'bez konta, i możesz to zmienić w każdej chwili.',
                  style: LullabayTypography.bodyMedium.copyWith(
                    color: LullabayColors.charcoal.withOpacity(0.7),
                  ),
                ),
              ),
              const SizedBox(height: 36),
              LullabayAnimations.fadeSlideUp(
                duration: const Duration(milliseconds: 1000),
                child: ProfileForm(
                  submitLabel: 'Zapisz i rozpocznij',
                  onSave: (profile) async {
                    await ref.read(userProfileProvider.notifier).save(profile);
                    if (context.mounted) context.go('/');
                  },
                ),
              ),
              const SizedBox(height: 24),
              Center(
                child: Text(
                  'Wiedza oparta na literaturze — nie na przypadkowych artykułach',
                  style: LullabayTypography.labelSmall.copyWith(
                    color: LullabayColors.clay.withOpacity(0.6),
                    fontStyle: FontStyle.italic,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
