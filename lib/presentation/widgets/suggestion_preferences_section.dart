import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/typography.dart';
import 'package:lullabay/core/providers/daily_suggestion_provider.dart';
import 'package:lullabay/data/models/daily_suggestion_settings.dart';
import 'package:lullabay/data/models/module_model.dart';

class SuggestionPreferencesSection extends ConsumerWidget {
  final bool pregnancyContentPaused;

  const SuggestionPreferencesSection({required this.pregnancyContentPaused});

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
              value: settings.localDutyModeActive,
              onChanged:
                  settings.localDutyModeActive ||
                      (supportsAndroidNotifications &&
                          !pregnancyContentPaused &&
                          settings.notificationsEnabled &&
                          settings.frequency !=
                              DailySuggestionFrequency.importantRemindersOnly)
                  ? (active) => _setLocalDutyModeActive(context, ref, active)
                  : null,
              title: const Text('Tryb dyżuru — tylko na tym urządzeniu'),
              subtitle: Text(
                settings.localDutyModeActive
                    ? 'Aktywny. Wstrzymuje wyłącznie opcjonalne powiadomienia o kartach; Twoja zgoda i ustawienia pozostają zapisane. Kalendarz i Skrzynka czasu działają niezależnie.'
                    : !supportsAndroidNotifications
                    ? 'Wstrzymywanie zaplanowanych powiadomień o kartach jest obecnie dostępne tylko na Androidzie.'
                    : pregnancyContentPaused
                    ? 'W tym trybie powiadomienia o kartach są już wyłączone.'
                    : settings.frequency ==
                          DailySuggestionFrequency.importantRemindersOnly
                    ? 'Przy tej częstotliwości nie ma powiadomień o kartach do wstrzymania.'
                    : !settings.notificationsEnabled
                    ? 'Najpierw włącz opcjonalne powiadomienie o karcie. Tryb dyżuru nie zmieni Twojej zgody.'
                    : 'Wstrzymuje tylko dobrowolne powiadomienia o kartach na tym urządzeniu. Nie synchronizuje statusu ani nie wpływa na kalendarz lub Skrzynkę czasu.',
                style: LullabayTypography.labelSmall.copyWith(
                  color: context.lullabayColors.mutedText,
                ),
              ),
              activeColor: context.lullabayColors.leaf,
            ),
            const SizedBox(height: 4),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              value: settings.notificationsEnabled,
              onChanged:
                  pregnancyContentPaused ||
                      settings.localDutyModeActive ||
                      settings.frequency ==
                          DailySuggestionFrequency.importantRemindersOnly
                  ? null
                  : (enabled) => _setNotifications(context, ref, enabled),
              title: const Text('Opcjonalne powiadomienie o nowej karcie'),
              subtitle: Text(
                settings.localDutyModeActive
                    ? 'Twoja dotychczasowa zgoda jest zachowana. Wyłącz tryb dyżuru, aby zmienić to ustawienie.'
                    : pregnancyContentPaused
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
                      settings.localDutyModeActive ||
                      !settings.notificationsEnabled ||
                      settings.frequency ==
                          DailySuggestionFrequency.importantRemindersOnly
                  ? null
                  : (enabled) => _setAdaptiveTimeEnabled(context, ref, enabled),
              title: const Text('Dopasuj porę powiadomień'),
              subtitle: Text(
                !supportsAndroidNotifications
                    ? 'Dostępne obecnie tylko na Androidzie.'
                    : settings.localDutyModeActive
                    ? 'Zapisana pora pozostaje bez zmian podczas dyżuru. Wyłącz tryb dyżuru, aby zmienić dopasowanie.'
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
                    'Zapisujemy lokalnie tylko datę i godzinę otwarcia karty. Nie sprawdzamy, czy powiadomienie dotarło ani czy na nie zareagowano; nie uwzględniamy też przypomnień z kalendarza. Godzinę wykorzystujemy tylko w harmonogramie — nie wyciągamy z niej wniosków o zdrowiu ani sytuacji rodziny. Po wyłączeniu historia pozostaje zapisana, dopóki nie wyzerujesz jej ręcznie lub nie minie 30 dni.',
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

  Future<void> _setLocalDutyModeActive(
    BuildContext context,
    WidgetRef ref,
    bool active,
  ) async {
    try {
      final updated = await ref
          .read(dailySuggestionSettingsProvider.notifier)
          .setLocalDutyModeActive(active);
      if (!updated && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Włącz najpierw opcjonalne powiadomienie o karcie na Androidzie.',
            ),
          ),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Nie udało się zmienić trybu dyżuru.')),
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
