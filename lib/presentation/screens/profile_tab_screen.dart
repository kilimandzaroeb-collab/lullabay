import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:lullabay/core/animations/lullabay_animations.dart';
import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/illustrations.dart';
import 'package:lullabay/core/design/typography.dart';
import 'package:lullabay/core/providers/daily_suggestion_provider.dart';
import 'package:lullabay/core/providers/gentle_feedback_provider.dart';
import 'package:lullabay/core/providers/profile_providers.dart';
import 'package:lullabay/core/providers/theme_mode_provider.dart';
import 'package:lullabay/core/settings/theme_mode_preference.dart';
import 'package:lullabay/data/models/daily_suggestion_settings.dart';
import 'package:lullabay/data/models/module_model.dart';
import 'package:lullabay/data/models/user_profile.dart';
import 'package:lullabay/presentation/widgets/care_feeding_widget_preferences_section.dart';
import 'package:lullabay/presentation/widgets/night_feeding_preferences_section.dart';
import 'package:lullabay/presentation/widgets/night_summary_preferences_section.dart';
import 'package:lullabay/presentation/widgets/page_header.dart';
import 'package:lullabay/presentation/widgets/retry_error_state.dart';
import 'package:lullabay/presentation/widgets/stage_summary_card.dart';

/// Zakładka „Profil" — podsumowanie roli i etapu oraz ustawienia
/// lokalnych podpowiedzi, częstotliwości i wyciszonych tematów.
class ProfileTabScreen extends ConsumerWidget {
  const ProfileTabScreen({super.key});

  String _statusLabel(ProfileStatus status) => status.label;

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
                  duration: const Duration(milliseconds: 900),
                  child: StageSummaryCard(profile: profile),
                ),
                const SizedBox(height: 24),
                if (profile != null) ...[
                  LullabayAnimations.fadeSlideUp(
                    duration: const Duration(milliseconds: 1000),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: context.lullabayColors.cream,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: context.lullabayColors.sage.withOpacity(0.38),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: context.lullabayColors.charcoal.withOpacity(
                              0.035,
                            ),
                            blurRadius: 16,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Dane profilu',
                            style: LullabayTypography.bodyMedium.copyWith(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: context.lullabayColors.charcoal,
                            ),
                          ),
                          const SizedBox(height: 14),
                          _InfoRow(
                            label: 'Status',
                            value: _statusLabel(profile.status),
                          ),
                          if (profile.status != ProfileStatus.paused)
                            _InfoRow(
                              label: 'Perspektywa treści',
                              value: profile.gender?.label ?? 'Nie określono',
                            ),
                          if (profile.status != ProfileStatus.paused)
                            _InfoRow(
                              label: 'Twoja rola',
                              value: profile.role?.label ?? 'Nie określono',
                            ),
                          if (profile.status != ProfileStatus.paused &&
                              profile.dueDate != null)
                            _InfoRow(
                              label: 'Termin porodu',
                              value: StageSummaryCard.formatDate(
                                profile.dueDate!,
                              ),
                            ),
                          if (profile.status != ProfileStatus.paused &&
                              profile.birthDate != null)
                            _InfoRow(
                              label: 'Data urodzenia',
                              value: StageSummaryCard.formatDate(
                                profile.birthDate!,
                              ),
                            ),
                          if (profile.status != ProfileStatus.paused &&
                              profile.babyLengthCm != null)
                            _InfoRow(
                              label: 'Wzrost dziecka',
                              value:
                                  '${profile.babyLengthCm!.toStringAsFixed(1)} cm',
                            ),
                          if (profile.status != ProfileStatus.paused &&
                              profile.babyWeightG != null)
                            _InfoRow(
                              label: 'Waga dziecka',
                              value:
                                  '${profile.babyWeightG!.toStringAsFixed(0)} g',
                            ),
                          Divider(
                            height: 22,
                            color: context.lullabayColors.border,
                          ),
                          Text(
                            'Zainteresowania',
                            style: LullabayTypography.labelSmall.copyWith(
                              color: context.lullabayColors.mutedText,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (profile.status.pausesPregnancyContent)
                            Text(
                              'Zainteresowania pozostają zapisane lokalnie i są ukryte w tym trybie.',
                              style: LullabayTypography.labelSmall.copyWith(
                                color: context.lullabayColors.mutedText,
                                fontStyle: FontStyle.italic,
                              ),
                            )
                          else if (profile.interests.isEmpty)
                            Text(
                              profile.status.isGeneralMode
                                  ? 'Nie wybrano — możesz przeglądać cały katalog wiedzy.'
                                  : 'Nie wybrano — dobieramy materiały tylko na podstawie etapu.',
                              style: LullabayTypography.labelSmall.copyWith(
                                color: context.lullabayColors.mutedText,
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
                                      backgroundColor: context
                                          .lullabayColors
                                          .sage
                                          .withOpacity(0.3),
                                      side: BorderSide.none,
                                      labelStyle: LullabayTypography.labelSmall
                                          .copyWith(
                                            color: context.lullabayColors.leaf,
                                          ),
                                    ),
                                  )
                                  .toList(),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
                const _ParentVoiceStoriesLaunchSection(),
                const SizedBox(height: 24),
                const _TimeCapsuleLaunchSection(),
                const SizedBox(height: 24),
                const _MemoryAlbumLaunchSection(),
                const SizedBox(height: 24),
                const _VideoYearLaunchSection(),
                const SizedBox(height: 24),
                const _C9SoothingSoundsLaunchSection(),
                const SizedBox(height: 24),
                const _GuestDemoLaunchSection(),
                const SizedBox(height: 24),
                const _ShareCardLaunchSection(),
                const SizedBox(height: 24),
                const _B6TaskShareLaunchSection(),
                const SizedBox(height: 24),
                const _ThemeModePreferencesSection(),
                const SizedBox(height: 24),
                const NightFeedingPreferencesSection(),
                const SizedBox(height: 24),
                const CareFeedingWidgetPreferencesSection(),
                const SizedBox(height: 24),
                _SuggestionPreferencesSection(
                  pregnancyContentPaused:
                      profile?.status.pausesPregnancyContent == true,
                ),
                const SizedBox(height: 24),
                const NightSummaryPreferencesSection(),
                const SizedBox(height: 24),
                const _GentleFeedbackPreferencesSection(),
                const SizedBox(height: 24),
                LullabayAnimations.fadeSlideUp(
                  duration: const Duration(milliseconds: 1100),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => context.push('/profile'),
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Edytuj profil'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: context.lullabayColors.primary,
                        foregroundColor: context.lullabayColors.cream,
                        minimumSize: const Size.fromHeight(52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => RetryErrorState(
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
              color: context.lullabayColors.mutedText,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: LullabayTypography.bodyMedium.copyWith(
                color: context.lullabayColors.charcoal,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ParentVoiceStoriesLaunchSection extends StatelessWidget {
  const _ParentVoiceStoriesLaunchSection();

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
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.record_voice_over_rounded, color: palette.primaryDark),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Bajka głosem rodzica',
                  style: LullabayTypography.displayLarge.copyWith(
                    fontSize: 20,
                    color: palette.leaf,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Nagraj własną narrację. Odsłuchuj i usuwaj ją lokalnie; eksport uruchamiasz osobno.',
            style: LullabayTypography.bodyMedium.copyWith(
              color: palette.mutedText,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => context.push('/bajki-glos-rodzica'),
              icon: const Icon(Icons.mic_none_rounded),
              label: const Text('Otwórz nagrania'),
            ),
          ),
        ],
      ),
    );
  }
}

class _TimeCapsuleLaunchSection extends StatelessWidget {
  const _TimeCapsuleLaunchSection();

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
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.mark_email_unread_outlined,
                color: palette.primaryDark,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Skrzynka czasu',
                  style: LullabayTypography.displayLarge.copyWith(
                    fontSize: 20,
                    color: palette.leaf,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Napisz lokalny list do odczytania w wybranym terminie. Przypomnienie nie oznacza doręczenia.',
            style: LullabayTypography.bodyMedium.copyWith(
              color: palette.mutedText,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => context.push('/skrzynka-czasu'),
              icon: const Icon(Icons.edit_note_rounded),
              label: const Text('Otwórz Skrzynkę czasu'),
            ),
          ),
        ],
      ),
    );
  }
}

class _MemoryAlbumLaunchSection extends StatelessWidget {
  const _MemoryAlbumLaunchSection();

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
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.photo_album_outlined, color: palette.primaryDark),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Album wspomnień',
                  style: LullabayTypography.displayLarge.copyWith(
                    fontSize: 20,
                    color: palette.leaf,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Wybierz lokalne zdjęcia i wpisy z Dziennika, popraw podpisy i obejrzyj PDF przed osobnym udostępnieniem.',
            style: LullabayTypography.bodyMedium.copyWith(
              color: palette.mutedText,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => context.push('/album-wspomnien'),
              icon: const Icon(Icons.photo_album_outlined),
              label: const Text('Przygotuj album'),
            ),
          ),
        ],
      ),
    );
  }
}

class _VideoYearLaunchSection extends StatelessWidget {
  const _VideoYearLaunchSection();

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
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.movie_creation_outlined, color: palette.primaryDark),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Film roku',
                  style: LullabayTypography.displayLarge.copyWith(
                    fontSize: 20,
                    color: palette.leaf,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Dobrowolne, ręczne klipy do 1 sekundy z dźwiękiem. Sekwencję obejrzysz lokalnie; film udostępnisz dopiero po podglądzie.',
            style: LullabayTypography.bodyMedium.copyWith(
              color: palette.mutedText,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => context.push('/film-roku'),
              icon: const Icon(Icons.movie_creation_outlined),
              label: const Text('Otwórz lokalny projekt'),
            ),
          ),
        ],
      ),
    );
  }
}

class _C9SoothingSoundsLaunchSection extends StatelessWidget {
  const _C9SoothingSoundsLaunchSection();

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
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.graphic_eq, color: palette.primaryDark),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Dźwięki tła',
                  style: LullabayTypography.displayLarge.copyWith(
                    fontSize: 20,
                    color: palette.leaf,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Lokalne, syntetyczne szumy z ograniczonym timerem i stopniowym wyciszeniem. Bez nagrań i bez obietnic dotyczących snu.',
            style: LullabayTypography.bodyMedium.copyWith(
              color: palette.mutedText,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => context.push('/dzwieki-tla'),
              icon: const Icon(Icons.graphic_eq),
              label: const Text('Otwórz dźwięki tła'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ShareCardLaunchSection extends StatelessWidget {
  const _ShareCardLaunchSection();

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
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Karta do rozmowy',
            style: LullabayTypography.displayLarge.copyWith(
              fontSize: 20,
              color: palette.leaf,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Wybierz jeden z ogólnych tematów, popraw trzy slajdy i udostępnij je osobie wspierającej.',
            style: LullabayTypography.labelSmall.copyWith(
              color: palette.mutedText,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => context.push('/karta-wsparcia'),
              icon: const Icon(Icons.ios_share_outlined),
              label: const Text('Przygotuj kartę'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                foregroundColor: palette.leaf,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _B6TaskShareLaunchSection extends StatelessWidget {
  const _B6TaskShareLaunchSection();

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
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Trzy zadania dla bliskiej osoby',
            style: LullabayTypography.displayLarge.copyWith(
              fontSize: 20,
              color: palette.leaf,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Przygotuj ograniczony zestaw zadań do podglądu. Link bez konta i wysyłanie odpowiedzi zostaną włączone po konfiguracji serwera.',
            style: LullabayTypography.labelSmall.copyWith(
              color: palette.mutedText,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => context.push('/b6/share'),
              icon: const Icon(Icons.volunteer_activism_outlined),
              label: const Text('Przygotuj trzy zadania'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                foregroundColor: palette.leaf,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GuestDemoLaunchSection extends StatelessWidget {
  const _GuestDemoLaunchSection();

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
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Pokaż aplikację bliskiej osobie',
            style: LullabayTypography.displayLarge.copyWith(
              fontSize: 20,
              color: palette.leaf,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Trzy krótkie ekrany z dużym tekstem i wyłącznie przykładowymi danymi. Pokaz niczego nie zapisuje.',
            style: LullabayTypography.labelSmall.copyWith(
              color: palette.mutedText,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => context.push('/pokaz', extra: '/profil'),
              icon: const Icon(Icons.visibility_outlined),
              label: const Text('Otwórz pokaz'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                foregroundColor: palette.leaf,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GentleFeedbackPreferencesSection extends ConsumerWidget {
  const _GentleFeedbackPreferencesSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsAsync = ref.watch(gentleFeedbackPreferenceProvider);
    final settings = settingsAsync.asData?.value;
    final palette = context.lullabayColors;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.cream,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: palette.sage.withOpacity(0.38)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Delikatne potwierdzenia',
            style: LullabayTypography.displayLarge.copyWith(
              fontSize: 20,
              color: palette.leaf,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Opcjonalny, krótki komunikat po zapisaniu wpisu w Dzienniku. Domyślnie wyłączony; bez punktów, serii, porównań ani komunikatów o braku aktywności.',
            style: LullabayTypography.labelSmall.copyWith(
              color: palette.mutedText,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 10),
          if (settingsAsync.hasError)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Nie udało się wczytać tego ustawienia.',
                  style: LullabayTypography.labelSmall.copyWith(
                    color: palette.mutedText,
                  ),
                ),
                TextButton(
                  onPressed: () =>
                      ref.invalidate(gentleFeedbackPreferenceProvider),
                  child: const Text('Spróbuj ponownie'),
                ),
              ],
            )
          else if (settings == null)
            const Center(child: CircularProgressIndicator())
          else
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              value: settings.enabled,
              activeColor: palette.leaf,
              title: const Text('Pokaż krótkie potwierdzenie'),
              subtitle: const Text('Tylko po zapisaniu wpisu w Dzienniku.'),
              onChanged: (enabled) => _setEnabled(context, ref, enabled),
            ),
        ],
      ),
    );
  }

  Future<void> _setEnabled(
    BuildContext context,
    WidgetRef ref,
    bool enabled,
  ) async {
    try {
      await ref
          .read(gentleFeedbackPreferenceProvider.notifier)
          .setEnabled(enabled);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Nie udało się zapisać ustawienia potwierdzeń.'),
          ),
        );
      }
    }
  }
}

class _ThemeModePreferencesSection extends ConsumerWidget {
  const _ThemeModePreferencesSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preferenceAsync = ref.watch(themeModePreferenceProvider);
    final preference =
        preferenceAsync.asData?.value ?? ThemeModePreference.system;
    final palette = context.lullabayColors;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.cream,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: palette.sage.withOpacity(0.38)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Wygląd aplikacji',
            style: LullabayTypography.displayLarge.copyWith(
              fontSize: 20,
              color: palette.leaf,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Wybierz jasny lub ciemny motyw albo dopasuj go do ustawień systemu. Zmiana jest zapisywana na tym urządzeniu.',
            style: LullabayTypography.labelSmall.copyWith(
              color: palette.mutedText,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<ThemeModePreference>(
              segments: ThemeModePreference.values
                  .map(
                    (mode) => ButtonSegment<ThemeModePreference>(
                      value: mode,
                      label: Text(mode.label),
                    ),
                  )
                  .toList(),
              selected: {preference},
              showSelectedIcon: false,
              style: const ButtonStyle(
                minimumSize: WidgetStatePropertyAll(Size(0, 48)),
                tapTargetSize: MaterialTapTargetSize.padded,
              ),
              onSelectionChanged: preferenceAsync.asData == null
                  ? null
                  : (selection) {
                      if (selection.isNotEmpty) {
                        _savePreference(context, ref, selection.first);
                      }
                    },
            ),
          ),
          if (preferenceAsync.hasError) ...[
            const SizedBox(height: 8),
            Text(
              'Nie udało się wczytać zapisanej preferencji motywu.',
              style: LullabayTypography.labelSmall.copyWith(
                color: palette.mutedText,
              ),
            ),
            TextButton(
              onPressed: () => ref.invalidate(themeModePreferenceProvider),
              child: const Text('Spróbuj ponownie'),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _savePreference(
    BuildContext context,
    WidgetRef ref,
    ThemeModePreference preference,
  ) async {
    try {
      await ref
          .read(themeModePreferenceProvider.notifier)
          .setPreference(preference);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Nie udało się zapisać ustawienia wyglądu.'),
          ),
        );
      }
    }
  }
}

class _SuggestionPreferencesSection extends ConsumerWidget {
  final bool pregnancyContentPaused;

  const _SuggestionPreferencesSection({required this.pregnancyContentPaused});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsAsync = ref.watch(dailySuggestionSettingsProvider);
    final settings = settingsAsync.asData?.value;
    final recentOpenCount = ref
        .watch(dailySuggestionRecentOpenCountProvider)
        .asData
        ?.value;
    final effectiveTime = ref
        .watch(dailySuggestionEffectiveTimeMinutesProvider)
        .asData
        ?.value;
    final supportsAndroidNotifications =
        !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: context.lullabayColors.cream,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: context.lullabayColors.sage.withOpacity(0.38),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Podpowiedzi „Dziś dla Was”',
            style: LullabayTypography.displayLarge.copyWith(
              fontSize: 20,
              color: context.lullabayColors.leaf,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Bez serii, kar i zaległych kart. Zmienisz te ustawienia w każdej chwili.',
            style: LullabayTypography.labelSmall.copyWith(
              color: context.lullabayColors.mutedText,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          if (settingsAsync.hasError)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Nie udało się wczytać ustawień podpowiedzi.',
                  style: LullabayTypography.labelSmall.copyWith(
                    color: context.lullabayColors.mutedText,
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () =>
                      ref.invalidate(dailySuggestionSettingsProvider),
                  child: const Text('Spróbuj ponownie'),
                ),
              ],
            )
          else if (settings == null)
            const Center(child: CircularProgressIndicator())
          else ...[
            DropdownButtonFormField<DailySuggestionFrequency>(
              initialValue: settings.frequency,
              decoration: InputDecoration(
                labelText: 'Częstotliwość',
                filled: true,
                fillColor: context.lullabayColors.sand,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              items: DailySuggestionFrequency.values
                  .map(
                    (frequency) => DropdownMenuItem(
                      value: frequency,
                      child: Text(frequency.label),
                    ),
                  )
                  .toList(),
              onChanged: (frequency) {
                if (frequency != null) {
                  _setFrequency(context, ref, frequency);
                }
              },
            ),
            const SizedBox(height: 6),
            Text(
              settings.frequency.description,
              style: LullabayTypography.labelSmall.copyWith(
                color: context.lullabayColors.mutedText,
              ),
            ),
            const SizedBox(height: 10),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              value: settings.notificationsEnabled,
              onChanged:
                  pregnancyContentPaused ||
                      settings.frequency ==
                          DailySuggestionFrequency.importantRemindersOnly
                  ? null
                  : (enabled) => _setNotifications(context, ref, enabled),
              title: const Text('Opcjonalne powiadomienie o nowej karcie'),
              subtitle: Text(
                pregnancyContentPaused
                    ? 'Wyłączone w tym trybie. Wybór możesz zmienić, edytując profil.'
                    : settings.frequency ==
                          DailySuggestionFrequency.importantRemindersOnly
                    ? 'Przy tej opcji karty są wyłączone; przypomnienia kalendarza działają niezależnie.'
                    : !supportsAndroidNotifications
                    ? 'Powiadomienia o kartach są obecnie dostępne tylko na Androidzie.'
                    : 'Neutralna wiadomość. Zgodę Androida pokażemy dopiero po włączeniu.',
                style: LullabayTypography.labelSmall.copyWith(
                  color: context.lullabayColors.mutedText,
                ),
              ),
              activeColor: context.lullabayColors.leaf,
            ),
            const SizedBox(height: 4),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              value: settings.adaptiveTimeEnabled,
              onChanged:
                  !supportsAndroidNotifications ||
                      pregnancyContentPaused ||
                      !settings.notificationsEnabled ||
                      settings.frequency ==
                          DailySuggestionFrequency.importantRemindersOnly
                  ? null
                  : (enabled) => _setAdaptiveTimeEnabled(context, ref, enabled),
              title: const Text('Dopasuj porę powiadomień'),
              subtitle: Text(
                !supportsAndroidNotifications
                    ? 'Dostępne obecnie tylko na Androidzie.'
                    : pregnancyContentPaused
                    ? 'Wyłączone w tym trybie.'
                    : settings.frequency ==
                          DailySuggestionFrequency.importantRemindersOnly
                    ? 'Karty są wyłączone; przypomnienia kalendarza pozostają niezależne.'
                    : !settings.notificationsEnabled
                    ? 'Najpierw włącz opcjonalne powiadomienie o karcie.'
                    : settings.adaptiveTimeEnabled
                    ? 'Po 3 jawnych otwarciach z 30 dni pora dopasuje się do mediany ich lokalnych godzin.'
                    : 'Wyłączone. Nie zapisujemy nowych znaczników czasu otwarć.',
                style: LullabayTypography.labelSmall.copyWith(
                  color: context.lullabayColors.mutedText,
                ),
              ),
              activeColor: context.lullabayColors.leaf,
            ),
            Padding(
              padding: const EdgeInsets.only(left: 12, right: 8, bottom: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Otwarcia w ostatnich 30 dniach: ${recentOpenCount ?? '…'}',
                    style: LullabayTypography.labelSmall.copyWith(
                      color: context.lullabayColors.mutedText,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Używana pora: ${_formatNotificationTime(effectiveTime ?? 10 * 60)}',
                    style: LullabayTypography.labelSmall.copyWith(
                      color: context.lullabayColors.mutedText,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Zapisujemy wyłącznie lokalne znaczniki czasu jawnych otwarć. Nie liczymy dostarczeń, braku reakcji ani przypomnień kalendarza. Pory używamy tylko do harmonogramu — nie wnioskujemy z niej o zdrowiu ani sytuacji rodziny. Po wyłączeniu historia pozostaje do resetu lub wygaśnięcia po 30 dniach.',
                    style: LullabayTypography.labelSmall.copyWith(
                      color: context.lullabayColors.mutedText,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () => _confirmResetAdaptiveHistory(context, ref),
                    icon: const Icon(Icons.restart_alt_rounded),
                    label: const Text('Wyzeruj historię otwarć'),
                  ),
                ],
              ),
            ),
            if (settings.mutedTopicIds.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Wyciszone tematy',
                style: LullabayTypography.bodyMedium.copyWith(
                  color: context.lullabayColors.charcoal,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: settings.mutedTopicIds.map((moduleId) {
                  return FilterChip(
                    label: Text('${_moduleTitle(moduleId)}  ×'),
                    selected: true,
                    onSelected: (_) =>
                        _toggleMutedTopic(context, ref, moduleId),
                    selectedColor: context.lullabayColors.sage.withOpacity(0.5),
                    backgroundColor: context.lullabayColors.sand,
                  );
                }).toList(),
              ),
              const SizedBox(height: 4),
              Text(
                'Dotknij tematu, aby go ponownie włączyć.',
                style: LullabayTypography.labelSmall.copyWith(
                  color: context.lullabayColors.mutedText,
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Future<void> _setFrequency(
    BuildContext context,
    WidgetRef ref,
    DailySuggestionFrequency frequency,
  ) async {
    try {
      await ref
          .read(dailySuggestionSettingsProvider.notifier)
          .setFrequency(frequency);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Nie udało się zapisać częstotliwości.'),
          ),
        );
      }
    }
  }

  Future<void> _setNotifications(
    BuildContext context,
    WidgetRef ref,
    bool enabled,
  ) async {
    try {
      final notifier = ref.read(dailySuggestionSettingsProvider.notifier);
      if (enabled) {
        final granted = await notifier.enableNotifications();
        if (!granted && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Powiadomienie nie zostało włączone. Karta nadal pojawi się w aplikacji.',
              ),
            ),
          );
        }
      } else {
        await notifier.disableNotifications();
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Nie udało się zmienić powiadomień.')),
        );
      }
    }
  }

  Future<void> _setAdaptiveTimeEnabled(
    BuildContext context,
    WidgetRef ref,
    bool enabled,
  ) async {
    try {
      final updated = await ref
          .read(dailySuggestionSettingsProvider.notifier)
          .setAdaptiveTimeEnabled(enabled);
      if (!updated && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Najpierw włącz opcjonalne powiadomienia o kartach na Androidzie.',
            ),
          ),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Nie udało się zmienić dopasowania pory.'),
          ),
        );
      }
    }
  }

  Future<void> _confirmResetAdaptiveHistory(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Wyzerować historię otwarć?'),
        content: const Text(
          'Usuniemy wyłącznie lokalne znaczniki czasu używane do dopasowania pory. Historia zostanie skasowana, a pora wróci do 10:00.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Anuluj'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Wyzeruj'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await ref
          .read(dailySuggestionSettingsProvider.notifier)
          .resetAdaptiveTimeHistory();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Historia otwarć została wyzerowana.')),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Nie udało się wyzerować historii otwarć.'),
          ),
        );
      }
    }
  }

  static String _formatNotificationTime(int minutes) {
    final safeMinutes = minutes.clamp(0, 24 * 60 - 1).toInt();
    final hour = (safeMinutes ~/ 60).toString().padLeft(2, '0');
    final minute = (safeMinutes % 60).toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  Future<void> _toggleMutedTopic(
    BuildContext context,
    WidgetRef ref,
    String moduleId,
  ) async {
    try {
      await ref
          .read(dailySuggestionSettingsProvider.notifier)
          .toggleMutedTopic(moduleId);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Nie udało się zapisać tematu.')),
        );
      }
    }
  }

  static String _moduleTitle(String moduleId) {
    for (final module in mvpModules) {
      if (module.id == moduleId) return module.title;
    }
    return moduleId;
  }
}
