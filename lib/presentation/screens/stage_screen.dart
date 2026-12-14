import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:lullabay/core/animations/lullabay_animations.dart';
import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/typography.dart';
import 'package:lullabay/core/providers/profile_providers.dart';
import 'package:lullabay/presentation/widgets/stage_summary_card.dart';

/// Widok „Etap" (plan, sekcja 6) — porządkowanie wiedzy w czasie.
///
/// Pełna wersja (tydzień po tygodniu / wiek po wieku, z treściami
/// z książek) powstanie w kolejnym etapie. Na razie: podsumowanie
/// aktualnego etapu + droga do modułów w Wiedzy.
class StageScreen extends ConsumerWidget {
  const StageScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(userProfileProvider);
    return Scaffold(
      backgroundColor: LullabayColors.sand,
      body: SafeArea(
        child: profileAsync.when(
          data: (profile) => SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LullabayAnimations.fadeSlideUp(
                  child: Text(
                    'Etap',
                    style: LullabayTypography.displayLarge.copyWith(
                      color: LullabayColors.clay,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                LullabayAnimations.fadeSlideUp(
                  duration: const Duration(milliseconds: 800),
                  child: Text(
                    'Wiedza uporządkowana w czasie — bez presji harmonogramu. '
                    'Możesz wracać do wcześniejszych etapów i podglądać kolejne.',
                    style: LullabayTypography.bodyMedium.copyWith(
                      color: LullabayColors.charcoal.withOpacity(0.7),
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                LullabayAnimations.fadeSlideUp(
                  duration: const Duration(milliseconds: 900),
                  child: StageSummaryCard(profile: profile),
                ),
                const SizedBox(height: 32),
                LullabayAnimations.fadeSlideUp(
                  duration: const Duration(milliseconds: 1000),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: LullabayColors.cream,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pełny widok etapu — w budowie',
                          style: LullabayTypography.displayLarge.copyWith(
                            fontSize: 18,
                            color: LullabayColors.charcoal,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Wkrótce zobaczysz tutaj treści tydzień po tygodniu '
                          '(ciąża) lub wiek po wieku (dziecko) — z opisem zmian, '
                          'ciekawostkami i wskazówkami z książek. '
                          'W międzyczasie zajrzyj do modułów w Wiedzy.',
                          style: LullabayTypography.bodyMedium.copyWith(
                            color: LullabayColors.charcoal.withOpacity(0.7),
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: () => context.go('/wiedza'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: LullabayColors.clay,
                              foregroundColor: LullabayColors.cream,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: const Text('Przejdź do Wiedzy'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => const Center(
            child: Text('Nie udało się wczytać profilu.'),
          ),
        ),
      ),
    );
  }
}
