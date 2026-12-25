import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/typography.dart';
import 'package:lullabay/core/providers/content_library_provider.dart';
import 'package:lullabay/core/providers/content_providers.dart';
import 'package:lullabay/core/providers/daily_suggestion_provider.dart';
import 'package:lullabay/core/providers/profile_providers.dart';
import 'package:lullabay/data/models/user_profile.dart';
import 'package:lullabay/domain/use_cases/daily_suggestion_service.dart';

/// Karta „Mały krok na dziś” — jedna spokojna, dopasowana podpowiedź bez serii.
class DailySuggestionSection extends ConsumerWidget {
  const DailySuggestionSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider).asData?.value;
    final settingsAsync = ref.watch(dailySuggestionSettingsProvider);
    final settings = settingsAsync.asData?.value;
    final today = DateTime.now();
    if (settingsAsync.hasError) {
      return _DailySuggestionLoadError(
        message: 'Nie udało się wczytać ustawień podpowiedzi.',
        onRetry: () => ref.invalidate(dailySuggestionSettingsProvider),
      );
    }
    if (profile == null ||
        profile.status.pausesPregnancyContent ||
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
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (_, __) => _DailySuggestionLoadError(
        message: 'Nie udało się wczytać materiałów do podpowiedzi.',
        onRetry: () => ref.invalidate(moduleContentsProvider),
      ),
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

class _DailySuggestionLoadError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _DailySuggestionLoadError({
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.lullabayColors.cream,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.lullabayColors.border),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, color: context.lullabayColors.primaryDark),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: LullabayTypography.labelSmall.copyWith(
                color: context.lullabayColors.mutedText,
              ),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('Ponów')),
        ],
      ),
    );
  }
}

enum _DailySuggestionAction { muteTopic, changeInterests }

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
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.lullabayColors.cream,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.lullabayColors.sage.withOpacity(0.68)),
        boxShadow: [
          BoxShadow(
            color: context.lullabayColors.clay.withOpacity(0.045),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: context.lullabayColors.peach.withOpacity(0.45),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.wb_sunny_outlined,
                  size: 18,
                  color: context.lullabayColors.clay,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Mały krok na dziś',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: LullabayTypography.bodyMedium.copyWith(
                    fontSize: 15,
                    color: context.lullabayColors.charcoal,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: context.lullabayColors.peach.withOpacity(0.4),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'około 2 min',
                  style: LullabayTypography.labelSmall.copyWith(
                    fontSize: 10,
                    color: context.lullabayColors.clay,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              PopupMenuButton<_DailySuggestionAction>(
                tooltip: 'Ustawienia podpowiedzi',
                padding: EdgeInsets.zero,
                iconSize: 19,
                onSelected: (action) {
                  if (action == _DailySuggestionAction.muteTopic) {
                    onMuteTopic();
                  } else {
                    onChangeInterests();
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: _DailySuggestionAction.muteTopic,
                    child: Text('Wycisz ten temat'),
                  ),
                  PopupMenuItem(
                    value: _DailySuggestionAction.changeInterests,
                    child: Text('Zmień zainteresowania'),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            suggestion.text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: LullabayTypography.bodyMedium.copyWith(
              fontSize: 14,
              color: context.lullabayColors.charcoal,
              fontWeight: FontWeight.w600,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            suggestion.scope.startsWith('Katalog Wiedza')
                ? 'Z katalogu Wiedza • ${suggestion.moduleTitle} • ${suggestion.reason}'
                : '${suggestion.moduleTitle} • ${suggestion.reason}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: LullabayTypography.labelSmall.copyWith(
              fontSize: 10,
              color: context.lullabayColors.leaf,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 4,
            runSpacing: 0,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ElevatedButton.icon(
                onPressed: onOpen,
                icon: const Icon(Icons.menu_book_outlined, size: 17),
                label: const Text('Zobacz'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: context.lullabayColors.clay,
                  foregroundColor: context.lullabayColors.cream,
                  minimumSize: const Size(104, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
              ),
              TextButton(
                onPressed: onSkip,
                style: TextButton.styleFrom(
                  foregroundColor: context.lullabayColors.leaf,
                  minimumSize: const Size(84, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
                child: const Text('Pomiń'),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            'Treść edukacyjna — nie zastępuje porady specjalisty.',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: LullabayTypography.labelSmall.copyWith(
              fontSize: 10,
              color: context.lullabayColors.mutedText,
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
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.lullabayColors.cream,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.lullabayColors.sage.withOpacity(0.55)),
      ),
      child: Row(
        children: [
          Icon(Icons.wb_sunny_outlined, color: context.lullabayColors.clay),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mały krok na dziś',
                  style: LullabayTypography.bodyMedium.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Brak dopasowanej podpowiedzi. Zainteresowania i wyciszone tematy zmienisz w profilu.',
                  style: LullabayTypography.labelSmall.copyWith(
                    fontSize: 11,
                    color: context.lullabayColors.mutedText,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Ustawienia podpowiedzi',
            onPressed: onOpenSettings,
            icon: Icon(Icons.tune, color: context.lullabayColors.leaf),
          ),
        ],
      ),
    );
  }
}
