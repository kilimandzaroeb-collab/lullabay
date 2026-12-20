import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:lullabay/core/animations/lullabay_animations.dart';
import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/typography.dart';
import 'package:lullabay/core/providers/daily_suggestion_provider.dart';
import 'package:lullabay/core/providers/profile_providers.dart';
import 'package:lullabay/data/models/daily_suggestion_settings.dart';
import 'package:lullabay/data/models/module_model.dart';
import 'package:lullabay/data/models/user_profile.dart';
import 'package:lullabay/presentation/widgets/stage_summary_card.dart';

/// Zakładka „Profil" — podsumowanie roli i etapu oraz ustawienia
/// lokalnych podpowiedzi, częstotliwości i wyciszonych tematów.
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
                          _InfoRow(
                            label: 'Perspektywa treści',
                            value: profile.gender?.label ?? 'Nie określono',
                          ),
                          _InfoRow(
                            label: 'Twoja rola',
                            value: profile.role?.label ?? 'Nie określono',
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
                const _SuggestionPreferencesSection(),
                const SizedBox(height: 24),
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
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: LullabayTypography.bodyMedium.copyWith(
                color: LullabayColors.charcoal,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SuggestionPreferencesSection extends ConsumerWidget {
  const _SuggestionPreferencesSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings =
        ref.watch(dailySuggestionSettingsProvider).asData?.value;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: LullabayColors.cream,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Podpowiedzi „Dziś dla Was”',
            style: LullabayTypography.displayLarge.copyWith(
              fontSize: 20,
              color: LullabayColors.leaf,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Bez serii, kar i zaległych kart. Zmienisz te ustawienia w każdej chwili.',
            style: LullabayTypography.labelSmall.copyWith(
              color: LullabayColors.charcoal.withOpacity(0.68),
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          if (settings == null)
            const Center(child: CircularProgressIndicator())
          else ...[
            DropdownButtonFormField<DailySuggestionFrequency>(
              initialValue: settings.frequency,
              decoration: InputDecoration(
                labelText: 'Częstotliwość',
                filled: true,
                fillColor: LullabayColors.sand,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              items: DailySuggestionFrequency.values
                  .map((frequency) => DropdownMenuItem(
                        value: frequency,
                        child: Text(frequency.label),
                      ))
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
                color: LullabayColors.charcoal.withOpacity(0.65),
              ),
            ),
            const SizedBox(height: 10),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              value: settings.notificationsEnabled,
              onChanged: settings.frequency ==
                      DailySuggestionFrequency.importantRemindersOnly
                  ? null
                  : (enabled) => _setNotifications(context, ref, enabled),
              title: const Text('Opcjonalne powiadomienie o nowej karcie'),
              subtitle: Text(
                settings.frequency ==
                        DailySuggestionFrequency.importantRemindersOnly
                    ? 'Przy tej opcji karty są wyłączone; przypomnienia kalendarza działają niezależnie.'
                    : 'Neutralna wiadomość o 10:00. Zgodę Androida pokażemy dopiero po włączeniu.',
                style: LullabayTypography.labelSmall.copyWith(
                  color: LullabayColors.charcoal.withOpacity(0.65),
                ),
              ),
              activeColor: LullabayColors.leaf,
            ),
            if (settings.mutedTopicIds.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Wyciszone tematy',
                style: LullabayTypography.bodyMedium.copyWith(
                  color: LullabayColors.charcoal,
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
                    onSelected: (_) => _toggleMutedTopic(context, ref, moduleId),
                    selectedColor: LullabayColors.sage.withOpacity(0.5),
                    backgroundColor: LullabayColors.sand,
                  );
                }).toList(),
              ),
              const SizedBox(height: 4),
              Text(
                'Dotknij tematu, aby go ponownie włączyć.',
                style: LullabayTypography.labelSmall.copyWith(
                  color: LullabayColors.charcoal.withOpacity(0.58),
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
          const SnackBar(content: Text('Nie udało się zapisać częstotliwości.')),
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
