import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/typography.dart';
import 'package:lullabay/core/providers/theme_mode_provider.dart';
import 'package:lullabay/core/settings/theme_mode_preference.dart';

class ThemeModePreferencesSection extends ConsumerWidget {
  const ThemeModePreferencesSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preferenceAsync = ref.watch(themeModePreferenceProvider);
    final preference =
        preferenceAsync.asData?.value ?? ThemeModePreference.light;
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
            'Wybierz jasny lub ciemny motyw. Zmiana jest zapisywana na tym urządzeniu.',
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
