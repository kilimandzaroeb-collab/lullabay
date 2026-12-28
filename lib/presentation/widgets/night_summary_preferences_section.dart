import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/design/colors.dart';
import '../../core/design/typography.dart';
import '../../core/providers/night_summary_provider.dart';
import '../../core/settings/night_summary_preference.dart';

class NightSummaryPreferencesSection extends ConsumerWidget {
  const NightSummaryPreferencesSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preferenceAsync = ref.watch(nightSummaryPreferenceProvider);
    final preference = preferenceAsync.asData?.value;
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
            'Twoja noc w liczbach',
            style: LullabayTypography.displayLarge.copyWith(
              fontSize: 20,
              color: palette.leaf,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Opcjonalne podsumowanie wyłącznie na podstawie wybranych, zapisanych wpisów. Nie ocenia snu ani nie porównuje Cię z normą.',
            style: LullabayTypography.labelSmall.copyWith(
              color: palette.mutedText,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 10),
          if (preferenceAsync.hasError)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Nie udało się wczytać ustawień.',
                  style: LullabayTypography.labelSmall.copyWith(
                    color: palette.mutedText,
                  ),
                ),
                TextButton(
                  onPressed: () =>
                      ref.invalidate(nightSummaryPreferenceProvider),
                  child: const Text('Spróbuj ponownie'),
                ),
              ],
            )
          else if (preference == null)
            const Center(child: CircularProgressIndicator())
          else ...[
            Material(
              color: Colors.transparent,
              child: SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: preference.enabled,
                activeColor: palette.leaf,
                title: const Text('Włącz podsumowanie'),
                subtitle: const Text(
                  'Bez powiadomień; pojawia się na ekranie głównym.',
                ),
                onChanged: (enabled) => _update(
                  context,
                  ref,
                  (current) => current.copyWith(enabled: enabled),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Lokalne okno nocy',
              style: LullabayTypography.bodyMedium.copyWith(
                color: palette.charcoal,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        _pickTime(context, ref, preference, isStart: true),
                    icon: const Icon(Icons.nights_stay_outlined),
                    label: Text(
                      'Od ${formatNightSummaryMinute(preference.startMinute)}',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () =>
                        _pickTime(context, ref, preference, isStart: false),
                    icon: const Icon(Icons.wb_sunny_outlined),
                    label: Text(
                      'Do ${formatNightSummaryMinute(preference.endMinute)}',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Wybierz kategorie, które mogą pojawić się w podsumowaniu. Każda jest domyślnie wyłączona.',
              style: LullabayTypography.labelSmall.copyWith(
                color: palette.mutedText,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 4),
            _categoryTile(
              context,
              title: 'Zapisany sen',
              subtitle:
                  'Pokazujemy liczbę wpisów i czas wyłącznie na podstawie zapisanych przedziałów.',
              value: preference.includeSleep,
              onChanged: (value) => _update(
                context,
                ref,
                (current) => current.copyWith(includeSleep: value),
              ),
            ),
            _categoryTile(
              context,
              title: 'Karmienia',
              subtitle:
                  'Pokazujemy tylko liczbę wpisów, bez informacji o sposobie i ilości karmienia.',
              value: preference.includeFeeding,
              onChanged: (value) => _update(
                context,
                ref,
                (current) => current.copyWith(includeFeeding: value),
              ),
            ),
            _categoryTile(
              context,
              title: 'Pieluchy',
              subtitle:
                  'Pokazujemy tylko liczbę wpisów, bez informacji o ich kategorii.',
              value: preference.includeDiaper,
              onChanged: (value) => _update(
                context,
                ref,
                (current) => current.copyWith(includeDiaper: value),
              ),
            ),
            if (preference.enabled && !preference.hasAnyCategory) ...[
              const SizedBox(height: 4),
              Text(
                'Wybierz co najmniej jedną kategorię, aby zobaczyć podsumowanie.',
                style: LullabayTypography.labelSmall.copyWith(
                  color: palette.mutedText,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              'Brak wpisu nie oznacza, że dane zdarzenie nie miało miejsca. Nie obliczamy norm, ocen ani serii.',
              style: LullabayTypography.labelSmall.copyWith(
                color: palette.mutedText,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _categoryTile(
    BuildContext context, {
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) => Material(
    color: Colors.transparent,
    child: CheckboxListTile(
      contentPadding: EdgeInsets.zero,
      value: value,
      controlAffinity: ListTileControlAffinity.leading,
      title: Text(title),
      subtitle: Text(subtitle),
      onChanged: (next) => onChanged(next ?? false),
    ),
  );

  Future<void> _pickTime(
    BuildContext context,
    WidgetRef ref,
    NightSummaryPreference current, {
    required bool isStart,
  }) async {
    final minute = isStart ? current.startMinute : current.endMinute;
    final selected = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: minute ~/ 60, minute: minute % 60),
      helpText: isStart ? 'Początek lokalnego okna' : 'Koniec lokalnego okna',
    );
    if (selected == null || !context.mounted) return;

    final nextMinute = selected.hour * 60 + selected.minute;
    final otherMinute = isStart ? current.endMinute : current.startMinute;
    if (nextMinute == otherMinute) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Początek i koniec nie mogą być tą samą godziną.'),
        ),
      );
      return;
    }

    await _update(
      context,
      ref,
      (latest) => latest.copyWith(
        startMinute: isStart ? nextMinute : latest.startMinute,
        endMinute: isStart ? latest.endMinute : nextMinute,
      ),
    );
  }

  Future<void> _update(
    BuildContext context,
    WidgetRef ref,
    NightSummaryPreference Function(NightSummaryPreference current) update,
  ) async {
    try {
      await ref
          .read(nightSummaryPreferenceProvider.notifier)
          .updateSettings(update);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Nie udało się zapisać ustawień podsumowania.'),
          ),
        );
      }
    }
  }
}
