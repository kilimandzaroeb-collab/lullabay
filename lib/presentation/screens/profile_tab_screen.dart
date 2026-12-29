import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:lullabay/core/animations/lullabay_animations.dart';
import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/illustrations.dart';
import 'package:lullabay/core/design/typography.dart';
import 'package:lullabay/core/providers/profile_providers.dart';
import 'package:lullabay/data/models/user_profile.dart';
import 'package:lullabay/presentation/widgets/page_header.dart';
import 'package:lullabay/presentation/widgets/retry_error_state.dart';
import 'package:lullabay/presentation/widgets/stage_summary_card.dart';

/// Profil zawiera podsumowanie danych i wejścia do narzędzi oraz ustawień.
class ProfileTabScreen extends ConsumerWidget {
  const ProfileTabScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(userProfileProvider);
    return Scaffold(
      backgroundColor: context.lullabayColors.sand,
      body: SafeArea(
        child: profileAsync.when(
          data: (profile) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LullabayAnimations.fadeSlideUp(
                  child: _ProfileHeader(profile: profile),
                ),
                const SizedBox(height: 16),
                LullabayAnimations.fadeSlideUp(
                  duration: const Duration(milliseconds: 850),
                  child: StageSummaryCard(profile: profile),
                ),
                if (profile != null) ...[
                  const SizedBox(height: 16),
                  _ProfileDetailsCard(
                    profile: profile,
                    onEdit: () => context.push('/profile'),
                  ),
                ] else ...[
                  const SizedBox(height: 16),
                  _ProfileDestinationTile(
                    icon: Icons.edit_outlined,
                    title: 'Uzupełnij profil',
                    subtitle: 'Wybierz etap i dopasuj podpowiedzi.',
                    onTap: () => context.push('/profile'),
                  ),
                ],
                const SizedBox(height: 24),
                Text(
                  'Korzystaj z aplikacji po swojemu',
                  style: LullabayTypography.displayLarge.copyWith(
                    fontSize: 18,
                    color: context.lullabayColors.leaf,
                  ),
                ),
                const SizedBox(height: 10),
                _ProfileDestinationTile(
                  icon: Icons.grid_view_rounded,
                  title: 'Narzędzia',
                  subtitle: 'Wspomnienia, wsparcie i odpoczynek.',
                  onTap: () => context.push('/narzedzia'),
                ),
                const SizedBox(height: 10),
                _ProfileDestinationTile(
                  icon: Icons.tune_rounded,
                  title: 'Ustawienia',
                  subtitle: 'Wygląd, tryb nocny, podpowiedzi i podsumowania.',
                  onTap: () => context.push('/ustawienia'),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => RetryErrorState(
            title: 'Nie udało się wczytać profilu',
            message: 'Sprawdź pamięć urządzenia i spróbuj ponownie.',
            onRetry: () => ref.invalidate(userProfileProvider),
          ),
        ),
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  final UserProfile? profile;

  const _ProfileHeader({required this.profile});

  @override
  Widget build(BuildContext context) {
    final illustration = switch (profile?.status) {
      ProfileStatus.pregnancy => LullabayIllustrations.pregnancy,
      ProfileStatus.baby => LullabayIllustrations.caregiverBaby,
      ProfileStatus.planning => LullabayIllustrations.seedling,
      _ => LullabayIllustrations.openBook,
    };
    final subtitle = switch (profile?.status) {
      ProfileStatus.pregnancy =>
        'Twoje dane na czas ciąży. Zapisujemy je lokalnie na tym urządzeniu.',
      ProfileStatus.baby =>
        'Twoje dane na etapie rodzicielstwa. Zapisujemy je lokalnie na tym urządzeniu.',
      ProfileStatus.planning =>
        'Twoje dane i preferencje do planowania, zapisane tylko na tym urządzeniu.',
      ProfileStatus.knowledge =>
        'Odkrywaj tematy na własnych zasadach. Dane pozostają na tym urządzeniu.',
      ProfileStatus.paused =>
        'Treści etapowe są wstrzymane. Nie musisz podawać przyczyny ani daty.',
      _ =>
        'Ustaw swój etap. Dane zapisujemy lokalnie i możesz zmienić je w każdej chwili.',
    };

    return LullabayPageHeader(
      eyebrow: 'Twoja przestrzeń',
      title: 'Mój profil',
      subtitle: subtitle,
      illustration: illustration,
      fallbackIcon: Icons.person_outline_rounded,
    );
  }
}

class _ProfileDetailsCard extends StatelessWidget {
  final UserProfile profile;
  final VoidCallback onEdit;

  const _ProfileDetailsCard({required this.profile, required this.onEdit});

  String _statusLabel(ProfileStatus status) => status.label;

  @override
  Widget build(BuildContext context) {
    final palette = context.lullabayColors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.cream,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: palette.sage.withOpacity(0.38)),
        boxShadow: [
          BoxShadow(
            color: palette.charcoal.withOpacity(0.035),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Dane profilu',
                  style: LullabayTypography.bodyMedium.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: palette.charcoal,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Edytuj'),
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  foregroundColor: palette.primaryDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _InfoRow(label: 'Status', value: _statusLabel(profile.status)),
          if (profile.status != ProfileStatus.paused) ...[
            _InfoRow(
              label: 'Perspektywa treści',
              value: profile.gender?.label ?? 'Nie określono',
            ),
            _InfoRow(
              label: 'Twoja rola',
              value: profile.role?.label ?? 'Nie określono',
            ),
          ],
          if (profile.status != ProfileStatus.paused && profile.dueDate != null)
            _InfoRow(
              label: 'Termin porodu',
              value: StageSummaryCard.formatDate(profile.dueDate!),
            ),
          if (profile.status != ProfileStatus.paused &&
              profile.birthDate != null)
            _InfoRow(
              label: 'Data urodzenia',
              value: StageSummaryCard.formatDate(profile.birthDate!),
            ),
          if (profile.status != ProfileStatus.paused &&
              profile.babyLengthCm != null)
            _InfoRow(
              label: 'Wzrost dziecka',
              value: '${profile.babyLengthCm!.toStringAsFixed(1)} cm',
            ),
          if (profile.status != ProfileStatus.paused &&
              profile.babyWeightG != null)
            _InfoRow(
              label: 'Waga dziecka',
              value: '${profile.babyWeightG!.toStringAsFixed(0)} g',
            ),
          Divider(height: 22, color: palette.border),
          Text(
            'Zainteresowania',
            style: LullabayTypography.labelSmall.copyWith(
              color: palette.mutedText,
            ),
          ),
          const SizedBox(height: 8),
          if (profile.status.pausesPregnancyContent)
            Text(
              'Zainteresowania pozostają zapisane lokalnie i są ukryte w tym trybie.',
              style: LullabayTypography.labelSmall.copyWith(
                color: palette.mutedText,
                fontStyle: FontStyle.italic,
              ),
            )
          else if (profile.interests.isEmpty)
            Text(
              profile.status.isGeneralMode
                  ? 'Nie wybrano — możesz przeglądać cały katalog wiedzy.'
                  : 'Nie wybrano — dobieramy materiały tylko na podstawie etapu.',
              style: LullabayTypography.labelSmall.copyWith(
                color: palette.mutedText,
                fontStyle: FontStyle.italic,
              ),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: profile.interests
                  .map(
                    (interest) => Chip(
                      label: Text(interest),
                      backgroundColor: palette.sage.withOpacity(0.3),
                      side: BorderSide.none,
                      labelStyle: LullabayTypography.labelSmall.copyWith(
                        color: palette.leaf,
                      ),
                    ),
                  )
                  .toList(),
            ),
        ],
      ),
    );
  }
}

class _ProfileDestinationTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ProfileDestinationTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.lullabayColors;
    return Material(
      color: palette.cream,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          constraints: const BoxConstraints(minHeight: 80),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: palette.border),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: palette.sage.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: Icon(icon, color: palette.primaryDark),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: LullabayTypography.bodyMedium.copyWith(
                        color: palette.charcoal,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: LullabayTypography.labelSmall.copyWith(
                        color: palette.mutedText,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right_rounded, color: palette.mutedText),
            ],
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
    final palette = context.lullabayColors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Text(
            label,
            style: LullabayTypography.labelSmall.copyWith(
              color: palette.mutedText,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: LullabayTypography.bodyMedium.copyWith(
                color: palette.charcoal,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
