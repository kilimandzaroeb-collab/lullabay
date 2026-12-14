import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:lullabay/core/animations/lullabay_animations.dart';
import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/typography.dart';
import 'package:lullabay/core/providers/profile_providers.dart';
import 'package:lullabay/data/models/user_profile.dart';
import 'package:lullabay/presentation/widgets/stage_summary_card.dart';

/// Zakładka „Profil" (plan, sekcja 3 i 16) — podsumowanie profilu
/// i droga do edycji. Ustawienia prywatności i personalizacji
/// rozbudujemy w kolejnych etapach.
class ProfileTabScreen extends ConsumerWidget {
  const ProfileTabScreen({super.key});

  String _statusLabel(ProfileStatus status) {
    switch (status) {
      case ProfileStatus.pregnancy:
        return 'Ciąża';
      case ProfileStatus.baby:
        return 'Dziecko';
      case ProfileStatus.planning:
        return 'Planowanie';
    }
  }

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
                    'Profil',
                    style: LullabayTypography.displayLarge.copyWith(
                      color: LullabayColors.clay,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                LullabayAnimations.fadeSlideUp(
                  duration: const Duration(milliseconds: 800),
                  child: Text(
                    'Twoje dane zapisujemy lokalnie, na tym urządzeniu. '
                    'Możesz je zmienić w każdej chwili.',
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
                const SizedBox(height: 24),
                if (profile != null) ...[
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
                          _InfoRow(
                            label: 'Status',
                            value: _statusLabel(profile.status),
                          ),
                          if (profile.dueDate != null)
                            _InfoRow(
                              label: 'Termin porodu',
                              value: StageSummaryCard.formatDate(
                                profile.dueDate!,
                              ),
                            ),
                          if (profile.birthDate != null)
                            _InfoRow(
                              label: 'Data urodzenia',
                              value: StageSummaryCard.formatDate(
                                profile.birthDate!,
                              ),
                            ),
                          if (profile.babyLengthCm != null)
                            _InfoRow(
                              label: 'Wzrost dziecka',
                              value:
                                  '${profile.babyLengthCm!.toStringAsFixed(1)} cm',
                            ),
                          if (profile.babyWeightG != null)
                            _InfoRow(
                              label: 'Waga dziecka',
                              value:
                                  '${profile.babyWeightG!.toStringAsFixed(0)} g',
                            ),
                          const SizedBox(height: 8),
                          Text(
                            'Zainteresowania',
                            style: LullabayTypography.labelSmall.copyWith(
                              color: LullabayColors.charcoal.withOpacity(0.6),
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (profile.interests.isEmpty)
                            Text(
                              'Nie wybrano — dobieramy materiały tylko na podstawie etapu.',
                              style: LullabayTypography.labelSmall.copyWith(
                                color: LullabayColors.charcoal.withOpacity(0.6),
                                fontStyle: FontStyle.italic,
                              ),
                            )
                          else
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: profile.interests
                                  .map((interest) => Chip(
                                        label: Text(interest),
                                        backgroundColor:
                                            LullabayColors.sage.withOpacity(0.3),
                                        side: BorderSide.none,
                                        labelStyle:
                                            LullabayTypography.labelSmall
                                                .copyWith(
                                          color: LullabayColors.leaf,
                                        ),
                                      ))
                                  .toList(),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
                LullabayAnimations.fadeSlideUp(
                  duration: const Duration(milliseconds: 1100),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => context.push('/profile'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: LullabayColors.clay,
                        foregroundColor: LullabayColors.cream,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text('Edytuj profil'),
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

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Text(
            label,
            style: LullabayTypography.labelSmall.copyWith(
              color: LullabayColors.charcoal.withOpacity(0.6),
            ),
          ),
          const Spacer(),
          Text(
            value,
            style: LullabayTypography.bodyMedium.copyWith(
              color: LullabayColors.charcoal,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
