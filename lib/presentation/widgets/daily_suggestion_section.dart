import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/typography.dart';
import 'package:lullabay/core/providers/content_library_provider.dart';
import 'package:lullabay/core/providers/content_providers.dart';
import 'package:lullabay/core/providers/daily_suggestion_provider.dart';
import 'package:lullabay/core/providers/profile_providers.dart';
import 'package:lullabay/domain/use_cases/daily_suggestion_service.dart';

/// Karta „Dziś dla Was” — jedna spokojna, dopasowana podpowiedź bez serii.
class DailySuggestionSection extends ConsumerWidget {
  const DailySuggestionSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider).asData?.value;
    final settings = ref.watch(dailySuggestionSettingsProvider).asData?.value;
    final today = DateTime.now();
    if (profile == null ||
        settings == null ||
        !settings.shouldShowCardOn(today)) {
      return const SizedBox.shrink();
    }

    final modulesAsync = ref.watch(moduleContentsProvider);
    return modulesAsync.when(
      data: (modules) {
        final suggestion = DailySuggestionService.forProfile(
          profile: profile,
          modules: modules,
          date: today,
          mutedTopicIds: settings.mutedTopicIds,
        );
        if (suggestion == null) {
          return _NoDailySuggestion(
            onOpenSettings: () => context.go('/profil'),
          );
        }
        return _DailySuggestionCard(
          suggestion: suggestion,
          onOpen: () => _openArticle(context, ref, suggestion),
          onSkip: () => _dismiss(context, ref),
          onMuteTopic: () => _muteTopic(context, ref, suggestion),
          onChangeInterests: () => context.push('/profile'),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  Future<void> _openArticle(
    BuildContext context,
    WidgetRef ref,
    DailySuggestion suggestion,
  ) async {
    try {
      await ref
          .read(contentLibraryProvider.notifier)
          .recordOpened(suggestion.article);
    } catch (_) {
      // Historia czytania jest pomocnicza; treść pozostaje dostępna.
    }
    if (!context.mounted) return;
    context.push(
      '/module/${suggestion.article.moduleId}?stage=${suggestion.article.stageIndex}',
    );
  }

  Future<void> _dismiss(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(dailySuggestionSettingsProvider.notifier).dismissToday();
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Nie udało się pominąć karty.')),
        );
      }
    }
  }

  Future<void> _muteTopic(
    BuildContext context,
    WidgetRef ref,
    DailySuggestion suggestion,
  ) async {
    try {
      await ref
          .read(dailySuggestionSettingsProvider.notifier)
          .toggleMutedTopic(suggestion.article.moduleId);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Temat wyciszono. Zmienisz to w zakładce Profil.'),
          ),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Nie udało się wyciszyć tematu.')),
        );
      }
    }
  }
}

class _DailySuggestionCard extends StatelessWidget {
  final DailySuggestion suggestion;
  final VoidCallback onOpen;
  final VoidCallback onSkip;
  final VoidCallback onMuteTopic;
  final VoidCallback onChangeInterests;

  const _DailySuggestionCard({
    required this.suggestion,
    required this.onOpen,
    required this.onSkip,
    required this.onMuteTopic,
    required this.onChangeInterests,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: LullabayColors.cream,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: LullabayColors.sage.withOpacity(0.75)),
        boxShadow: [
          BoxShadow(
            color: LullabayColors.clay.withOpacity(0.06),
            blurRadius: 18,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.wb_sunny_outlined, color: LullabayColors.clay),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Dziś dla Was',
                  style: LullabayTypography.displayLarge.copyWith(
                    fontSize: 20,
                    color: LullabayColors.leaf,
                  ),
                ),
              ),
              Text(
                'około 2 min',
                style: LullabayTypography.labelSmall.copyWith(
                  color: LullabayColors.charcoal.withOpacity(0.65),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            suggestion.text,
            style: LullabayTypography.bodyMedium.copyWith(
              color: LullabayColors.charcoal,
              fontWeight: FontWeight.w600,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '${suggestion.moduleTitle} • ${suggestion.stageTitle} • ${suggestion.scope}',
            style: LullabayTypography.labelSmall.copyWith(
              color: LullabayColors.leaf,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Dlaczego to teraz? ${suggestion.reason}',
            style: LullabayTypography.labelSmall.copyWith(
              color: LullabayColors.charcoal.withOpacity(0.76),
              height: 1.45,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Źródło: ${suggestion.source}',
            style: LullabayTypography.labelSmall.copyWith(
              color: LullabayColors.charcoal.withOpacity(0.6),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ElevatedButton.icon(
                onPressed: onOpen,
                icon: const Icon(Icons.menu_book_outlined),
                label: const Text('Zobacz'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: LullabayColors.clay,
                  foregroundColor: LullabayColors.cream,
                  minimumSize: const Size(112, 48),
                ),
              ),
              OutlinedButton(
                onPressed: onSkip,
                style: OutlinedButton.styleFrom(
                  foregroundColor: LullabayColors.clay,
                  minimumSize: const Size(96, 48),
                ),
                child: const Text('Pomiń'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 4,
            runSpacing: 0,
            children: [
              TextButton.icon(
                onPressed: onMuteTopic,
                icon: const Icon(Icons.volume_off_outlined, size: 18),
                label: const Text('Wycisz temat'),
              ),
              TextButton.icon(
                onPressed: onChangeInterests,
                icon: const Icon(Icons.tune, size: 18),
                label: const Text('Zmień zainteresowania'),
              ),
            ],
          ),
          Text(
            'To propozycja edukacyjna, nie pilna porada medyczna. '
            'Możesz wrócić do niej, kiedy chcesz.',
            style: LullabayTypography.labelSmall.copyWith(
              color: LullabayColors.charcoal.withOpacity(0.55),
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _NoDailySuggestion extends StatelessWidget {
  final VoidCallback onOpenSettings;

  const _NoDailySuggestion({required this.onOpenSettings});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: LullabayColors.cream,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SuggestionHeading(),
          const SizedBox(height: 8),
          Text(
            'Nie mamy teraz dopasowanej podpowiedzi. Zainteresowania '
            'i wyciszone tematy możesz zmienić w profilu.',
            style: LullabayTypography.bodyMedium.copyWith(
              color: LullabayColors.charcoal.withOpacity(0.7),
            ),
          ),
          TextButton.icon(
            onPressed: onOpenSettings,
            icon: const Icon(Icons.tune),
            label: const Text('Ustawienia podpowiedzi'),
          ),
        ],
      ),
    );
  }
}

class _SuggestionHeading extends StatelessWidget {
  const _SuggestionHeading();

  @override
  Widget build(BuildContext context) {
    return Text(
      'Dziś dla Was',
      style: LullabayTypography.displayLarge.copyWith(
        fontSize: 20,
        color: LullabayColors.leaf,
      ),
    );
  }
}
