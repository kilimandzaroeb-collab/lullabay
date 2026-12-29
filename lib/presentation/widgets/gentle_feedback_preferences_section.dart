import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/typography.dart';
import 'package:lullabay/core/providers/gentle_feedback_provider.dart';

class GentleFeedbackPreferencesSection extends ConsumerWidget {
  const GentleFeedbackPreferencesSection({super.key});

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
