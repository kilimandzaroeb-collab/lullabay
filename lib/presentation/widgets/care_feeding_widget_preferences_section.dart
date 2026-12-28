import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/typography.dart';
import 'package:lullabay/core/providers/care_widget_provider.dart';

/// Android-only opt-in, explanatory preview, and disable controls for B1.
class CareFeedingWidgetPreferencesSection extends ConsumerWidget {
  const CareFeedingWidgetPreferencesSection({super.key});

  bool get _supportsAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!_supportsAndroid) return const SizedBox.shrink();

    final enabledAsync = ref.watch(careWidgetEnabledProvider);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: context.lullabayColors.cream,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: context.lullabayColors.sage.withValues(alpha: 0.38),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Widżet: czas od karmienia',
            style: LullabayTypography.displayLarge.copyWith(
              fontSize: 20,
              color: context.lullabayColors.leaf,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Dobrowolny podgląd czasu, jaki upłynął od ostatniego zapisanego karmienia. '
            'Widżet nie pokazuje sposobu karmienia, ilości ani notatek i niczego nie dopisuje do dziennika.',
            style: LullabayTypography.labelSmall.copyWith(
              color: context.lullabayColors.mutedText,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 14),
          const _CareFeedingWidgetPreview(),
          const SizedBox(height: 8),
          Text(
            'Widżet jest przeznaczony na ekran główny, nie na ekran blokady. '
            'Na Androidzie 16+ metadane dodatkowo wykluczają ekran blokady; '
            'dostępne opcje zależą od wersji Androida i urządzenia.',
            style: LullabayTypography.labelSmall.copyWith(
              color: context.lullabayColors.mutedText,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 10),
          enabledAsync.when(
            data: (enabled) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  value: enabled,
                  onChanged: (value) => _setEnabled(context, ref, value),
                  title: const Text('Włącz wyświetlanie czasu'),
                  subtitle: Text(
                    enabled
                        ? 'Włączono. Każda osoba mająca dostęp do ekranu głównego może odczytać ten czas.'
                        : 'Domyślnie wyłączony. Włącz go tylko wtedy, gdy chcesz korzystać z widżetu.',
                    style: LullabayTypography.labelSmall.copyWith(
                      color: context.lullabayColors.mutedText,
                    ),
                  ),
                  activeThumbColor: context.lullabayColors.leaf,
                ),
                if (enabled) ...[
                  const SizedBox(height: 4),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () => _addWidget(context, ref),
                      icon: const Icon(Icons.widgets_outlined),
                      label: const Text('Dodaj na ekranie głównym'),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Wyłączenie przełącznika ukrywa czas w już dodanym widżecie. '
                    'Aby usunąć sam widżet, przytrzymaj go na ekranie głównym i wybierz „Usuń”.',
                    style: LullabayTypography.labelSmall.copyWith(
                      color: context.lullabayColors.mutedText,
                      height: 1.4,
                    ),
                  ),
                ],
              ],
            ),
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (error, stackTrace) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Nie udało się wczytać ustawienia widżetu.',
                  style: LullabayTypography.labelSmall.copyWith(
                    color: context.lullabayColors.mutedText,
                  ),
                ),
                TextButton(
                  onPressed: () => ref.invalidate(careWidgetEnabledProvider),
                  child: const Text('Spróbuj ponownie'),
                ),
              ],
            ),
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
      await ref.read(careWidgetEnabledProvider.notifier).setEnabled(enabled);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nie udało się zapisać ustawienia widżetu.'),
        ),
      );
    }
  }

  Future<void> _addWidget(BuildContext context, WidgetRef ref) async {
    final supported = await ref
        .read(careWidgetPlatformBridgeProvider)
        .requestPinWidget();
    if (!context.mounted) return;

    if (supported) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Dokończ dodawanie w oknie wyświetlonym przez Androida.',
          ),
        ),
      );
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Dodaj widżet ręcznie'),
        content: const Text(
          'Na tym urządzeniu nie można dodać widżetu bezpośrednio z aplikacji. '
          'Na ekranie głównym przytrzymaj puste miejsce, otwórz „Widżety” i wybierz '
          'Lullabay. Sposób dodawania zależy od urządzenia i ekranu głównego.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Rozumiem'),
          ),
        ],
      ),
    );
  }
}

class _CareFeedingWidgetPreview extends StatelessWidget {
  const _CareFeedingWidgetPreview();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.lullabayColors.sand,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: context.lullabayColors.sage.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Lullabay',
            style: LullabayTypography.labelSmall.copyWith(
              color: context.lullabayColors.leaf,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Czas od ostatniego karmienia',
            style: LullabayTypography.labelSmall.copyWith(
              color: context.lullabayColors.charcoal,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '1 godz. 23 min 45 s temu',
            style: LullabayTypography.displayLarge.copyWith(
              fontSize: 25,
              color: context.lullabayColors.leaf,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Przykładowy układ — nie są to dane z dziennika',
            style: LullabayTypography.labelSmall.copyWith(
              color: context.lullabayColors.mutedText,
            ),
          ),
        ],
      ),
    );
  }
}
