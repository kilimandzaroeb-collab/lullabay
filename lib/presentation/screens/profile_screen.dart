import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/illustrations.dart';
import 'package:lullabay/core/design/typography.dart';
import 'package:lullabay/core/providers/daily_suggestion_provider.dart';
import 'package:lullabay/core/providers/profile_providers.dart';
import 'package:lullabay/data/models/user_profile.dart';
import 'package:lullabay/presentation/widgets/page_header.dart';
import 'package:lullabay/presentation/widgets/profile_form.dart';
import 'package:lullabay/presentation/widgets/retry_error_state.dart';
import 'package:lullabay/presentation/widgets/route_back_button.dart';

/// Ekran edycji profilu — użytkownik może w każdej chwili zmienić
/// swoje dane i potrzeby. Zmiany zapisywane lokalnie (offline).
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(userProfileProvider);
    return Scaffold(
      backgroundColor: context.lullabayColors.sand,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        leading: const RouteBackButton(fallbackLocation: '/profil'),
        title: Text(
          'Mój profil',
          style: LullabayTypography.displayLarge.copyWith(
            fontSize: 22,
            color: context.lullabayColors.charcoal,
          ),
        ),
      ),
      body: profileAsync.when(
        data: (profile) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LullabayPageHeader(
                eyebrow: 'Ustawienia',
                title: 'Dostosuj swój profil',
                subtitle:
                    'Twoje dane zostają na tym urządzeniu. Zmienisz je w każdej chwili.',
                illustration: _illustrationFor(profile),
                fallbackIcon: Icons.tune_rounded,
              ),
              if (profile?.status == ProfileStatus.pregnancy) ...[
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: context.lullabayColors.cream,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: context.lullabayColors.dustyRose.withOpacity(0.7),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Potrzebujesz przerwy od treści etapowych?',
                        style: LullabayTypography.bodyMedium.copyWith(
                          fontWeight: FontWeight.w700,
                          color: context.lullabayColors.charcoal,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Nie musisz podawać przyczyny. Wstrzymamy automatyczne dopasowanie i powiadomienia o krótkich podpowiedziach. Zapisane dane pozostaną lokalnie, ale nie będą pokazywane w tym trybie.',
                        style: LullabayTypography.labelSmall.copyWith(
                          color: context.lullabayColors.mutedText,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () =>
                              _pausePregnancyContent(context, ref, profile!),
                          icon: const Icon(Icons.pause_circle_outline),
                          label: const Text('Wstrzymaj treści etapowe'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: context.lullabayColors.primaryDark,
                            side: BorderSide(
                              color: context.lullabayColors.primaryDark,
                            ),
                            minimumSize: const Size.fromHeight(48),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 18),
              ProfileForm(
                key: ValueKey(profile?.status),
                initialProfile: profile,
                submitLabel: 'Zapisz zmiany',
                onSave: (updated) async {
                  try {
                    await ref.read(userProfileProvider.notifier).save(updated);
                    if (context.mounted) {
                      goBackOrFallback(context, '/profil');
                    }
                  } catch (_) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Nie udało się zapisać profilu. Spróbuj ponownie.',
                        ),
                      ),
                    );
                  }
                },
              ),
              const SizedBox(height: 18),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: context.lullabayColors.cream,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: context.lullabayColors.dustyRose.withOpacity(0.7),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Zarządzanie profilem',
                      style: LullabayTypography.bodyMedium.copyWith(
                        fontWeight: FontWeight.w700,
                        color: context.lullabayColors.charcoal,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Możesz usunąć profil i wrócić do wyboru etapu.',
                      style: LullabayTypography.labelSmall.copyWith(
                        color: context.lullabayColors.mutedText,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => _confirmDelete(context, ref),
                        icon: Icon(
                          Icons.delete_outline,
                          color: Theme.of(context).colorScheme.error,
                        ),
                        label: Text(
                          'Usuń profil i zacznij od nowa',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(
                            color: Theme.of(context).colorScheme.error,
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ],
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
    );
  }

  Future<void> _pausePregnancyContent(
    BuildContext context,
    WidgetRef ref,
    UserProfile profile,
  ) async {
    try {
      await ref.read(userProfileProvider.notifier).save(
            profile.copyWith(
              status: ProfileStatus.paused,
              updatedAt: DateTime.now(),
            ),
          );
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nie udało się wstrzymać treści. Spróbuj ponownie.'),
        ),
      );
      return;
    }

    var remindersCancelled = true;
    try {
      await ref.read(dailySuggestionSettingsProvider.notifier)
          .disableNotifications();
    } catch (_) {
      remindersCancelled = false;
    }

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          remindersCancelled
              ? 'Treści etapowe zostały wstrzymane. Możesz zmienić ustawienia w profilu.'
              : 'Treści zostały wstrzymane. Anulowanie podpowiedzi zostanie ponowione przy kolejnym uruchomieniu.',
        ),
      ),
    );
    context.go('/profil');
  }

  String _illustrationFor(UserProfile? profile) => switch (profile?.status) {
        ProfileStatus.pregnancy => LullabayIllustrations.pregnancy,
        ProfileStatus.baby => LullabayIllustrations.caregiverBaby,
        ProfileStatus.planning => LullabayIllustrations.seedling,
        _ => LullabayIllustrations.openBook,
      };

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Usunąć profil?'),
        content: const Text(
          'Dane profilu (etap, daty i zainteresowania) zostaną usunięte z urządzenia, '
          'a aplikacja wróci do onboardingu. Wydarzenia kalendarza, wpisy dziennika '
          'opieki oraz ulubione materiały pozostaną na tym urządzeniu.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Anuluj'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              'Usuń',
              style: TextStyle(color: Theme.of(dialogContext).colorScheme.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await ref.read(userProfileProvider.notifier).clear();
      if (context.mounted) context.go('/onboarding');
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Nie udało się usunąć profilu. Dane nie zostały zmienione.',
          ),
        ),
      );
    }
  }
}
