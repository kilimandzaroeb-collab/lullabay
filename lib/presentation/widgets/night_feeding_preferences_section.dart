import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/night_feeding_theme.dart';
import 'package:lullabay/core/design/typography.dart';
import 'package:lullabay/core/providers/night_feeding_provider.dart';
import 'package:lullabay/core/settings/night_feeding_preference.dart';

class NightFeedingPreferencesSection extends ConsumerWidget {
  const NightFeedingPreferencesSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preferenceAsync = ref.watch(nightFeedingModeProvider);
    final localNow =
        ref.watch(localClockProvider).asData?.value ?? DateTime.now();
    final state = preferenceAsync.asData?.value;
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
            'Tryb nocnego karmienia',
            style: LullabayTypography.displayLarge.copyWith(
              fontSize: 20,
              color: palette.leaf,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Opcjonalnie przyciemnia aplikację, powiększa przyciski i wyłącza animacje. Ustawienia i harmonogram pozostają tylko na tym urządzeniu.',
            style: LullabayTypography.labelSmall.copyWith(
              color: palette.mutedText,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 12),
          if (preferenceAsync.hasError)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Nie udało się wczytać harmonogramu.',
                  style: LullabayTypography.labelSmall.copyWith(
                    color: palette.mutedText,
                  ),
                ),
                TextButton(
                  onPressed: () => ref.invalidate(nightFeedingModeProvider),
                  child: const Text('Spróbuj ponownie'),
                ),
              ],
            )
          else if (state == null)
            const Center(child: CircularProgressIndicator())
          else ...[
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              value: state.preference.scheduleEnabled,
              onChanged: (enabled) => _savePreference(
                context,
                ref,
                state.preference.copyWith(scheduleEnabled: enabled),
              ),
              title: const Text('Włącz harmonogram lokalny'),
              subtitle: Text(
                'Od ${formatLocalMinute(state.preference.startMinute)} do ${formatLocalMinute(state.preference.endMinute)}. Domyślnie wyłączony do czasu Twojej zgody.',
              ),
              activeColor: palette.leaf,
            ),
            const SizedBox(height: 4),
            Text(
              'Przedział czasu urządzenia',
              style: LullabayTypography.bodyMedium.copyWith(
                color: palette.charcoal,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () =>
                      _pickTime(context, ref, state.preference, isStart: true),
                  icon: const Icon(Icons.nights_stay_outlined),
                  label: Text(
                    'Od ${formatLocalMinute(state.preference.startMinute)}',
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () =>
                      _pickTime(context, ref, state.preference, isStart: false),
                  icon: const Icon(Icons.wb_twilight_outlined),
                  label: Text(
                    'Do ${formatLocalMinute(state.preference.endMinute)}',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              state.preference.startMinute > state.preference.endMinute
                  ? 'Ten zakres przechodzi przez północ. Godziny są odczytywane według lokalnej strefy urządzenia, także po zmianie czasu.'
                  : 'Godziny są odczytywane według lokalnej strefy urządzenia, także po zmianie czasu.',
              style: LullabayTypography.labelSmall.copyWith(
                color: palette.mutedText,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Ręczne nadpisanie',
              style: LullabayTypography.bodyMedium.copyWith(
                color: palette.charcoal,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<NightFeedingManualOverride>(
                segments: NightFeedingManualOverride.values
                    .map(
                      (override) => ButtonSegment<NightFeedingManualOverride>(
                        value: override,
                        label: Text(override.shortLabel),
                      ),
                    )
                    .toList(),
                selected: {state.manualOverride},
                showSelectedIcon: false,
                onSelectionChanged: (selection) {
                  if (selection.isNotEmpty) {
                    _setManualOverride(context, ref, selection.first);
                  }
                },
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Ręczne ustawienie „Włącz” lub „Wyłącz” obowiązuje tylko do zamknięcia aplikacji. Po wybraniu „Auto” znów działa harmonogram. Godzina zmienia wyłącznie wygląd — aplikacja nie wnioskuje z niej o sytuacji rodziny, nie zapisuje karmienia ani nie uruchamia dźwięku czy powiadomień.',
              style: LullabayTypography.labelSmall.copyWith(
                color: palette.mutedText,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 10),
            Semantics(
              liveRegion: true,
              child: Text(
                _statusLabel(state, localNow),
                style: LullabayTypography.bodyMedium.copyWith(
                  color: palette.primaryDark,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _statusLabel(NightFeedingModeState state, DateTime localNow) {
    return switch (state.manualOverride) {
      NightFeedingManualOverride.forceOn => 'Tryb jest teraz włączony ręcznie.',
      NightFeedingManualOverride.forceOff =>
        'Tryb jest teraz wyłączony ręcznie.',
      NightFeedingManualOverride.automatic =>
        !state.preference.scheduleEnabled
            ? 'Tryb wyłączony — harmonogram nie jest włączony.'
            : state.isActiveAt(localNow)
            ? 'Tryb jest teraz aktywny według harmonogramu.'
            : 'Tryb włączy się w ustawionym przedziale czasu.',
    };
  }

  Future<void> _pickTime(
    BuildContext context,
    WidgetRef ref,
    NightFeedingPreference preference, {
    required bool isStart,
  }) async {
    final minute = isStart ? preference.startMinute : preference.endMinute;
    final initialTime = TimeOfDay(hour: minute ~/ 60, minute: minute % 60);
    final helpText = isStart
        ? 'Początek trybu nocnego'
        : 'Koniec trybu nocnego';
    final selected = NightFeedingTheme.activeOf(context)
        ? await showDialog<TimeOfDay>(
            context: context,
            animationStyle: AnimationStyle.noAnimation,
            builder: (_) =>
                TimePickerDialog(initialTime: initialTime, helpText: helpText),
          )
        : await showTimePicker(
            context: context,
            initialTime: initialTime,
            helpText: helpText,
          );
    if (selected == null || !context.mounted) return;

    final selectedMinute = selected.hour * 60 + selected.minute;
    final updated = isStart
        ? preference.copyWith(startMinute: selectedMinute)
        : preference.copyWith(endMinute: selectedMinute);
    if (!updated.isValid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Początek i koniec muszą być różne.')),
      );
      return;
    }
    await _savePreference(context, ref, updated);
  }

  Future<void> _savePreference(
    BuildContext context,
    WidgetRef ref,
    NightFeedingPreference preference,
  ) async {
    try {
      await ref
          .read(nightFeedingModeProvider.notifier)
          .setPreference(preference);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Nie udało się zapisać harmonogramu.')),
        );
      }
    }
  }

  Future<void> _setManualOverride(
    BuildContext context,
    WidgetRef ref,
    NightFeedingManualOverride override,
  ) async {
    try {
      await ref
          .read(nightFeedingModeProvider.notifier)
          .setManualOverride(override);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Nie udało się zmienić trybu ręcznego.'),
          ),
        );
      }
    }
  }
}
