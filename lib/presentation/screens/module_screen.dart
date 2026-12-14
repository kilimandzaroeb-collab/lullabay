import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/typography.dart';
import 'package:lullabay/core/providers/content_library_provider.dart';
import 'package:lullabay/core/providers/content_providers.dart';
import 'package:lullabay/data/models/content_library.dart';
import 'package:lullabay/data/sources/module_json_loader.dart';

/// Szczegółowa treść modułu lub pojedynczego materiału z katalogu.
class ModuleScreen extends ConsumerWidget {
  final String moduleId;
  final String title;
  final int? selectedStageIndex;

  const ModuleScreen({
    super.key,
    required this.moduleId,
    required this.title,
    this.selectedStageIndex,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final modulesAsync = ref.watch(moduleContentsProvider);
    final library =
        ref.watch(contentLibraryProvider).asData?.value ?? ContentLibraryState.empty;
    return Scaffold(
      backgroundColor: LullabayColors.sand,
      appBar: AppBar(
        backgroundColor: LullabayColors.sand,
        foregroundColor: LullabayColors.clay,
        title: Text(
          title,
          style: LullabayTypography.displayLarge.copyWith(
            fontSize: 22,
            color: LullabayColors.charcoal,
          ),
        ),
      ),
      body: SafeArea(
        child: modulesAsync.when(
          data: (modules) {
            final module = modules[moduleId];
            if (module == null) {
              return const _ModuleMessage(
                title: 'Treść jest niedostępna',
                message: 'Nie znaleziono tego modułu w lokalnej bibliotece.',
              );
            }
            return _buildContent(context, module, library, ref);
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => const _ModuleMessage(
            title: 'Nie udało się wczytać treści',
            message: 'Spróbuj ponownie za chwilę.',
          ),
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    ModuleContent module,
    ContentLibraryState library,
    WidgetRef ref,
  ) {
    final hasSelectedStage = selectedStageIndex != null &&
        selectedStageIndex! >= 0 &&
        selectedStageIndex! < module.stages.length;
    final stages = hasSelectedStage
        ? [
            MapEntry(
              selectedStageIndex!,
              module.stages[selectedStageIndex!],
            ),
          ]
        : module.stages.asMap().entries.toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            hasSelectedStage ? 'MATERIAŁ Z KATALOGU' : 'Z LITERATURY',
            style: LullabayTypography.labelSmall.copyWith(
              color: LullabayColors.clay,
              letterSpacing: 1.4,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            module.title,
            style: LullabayTypography.displayLarge.copyWith(
              fontSize: 28,
              color: LullabayColors.charcoal,
            ),
          ),
          if (!hasSelectedStage && module.description.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              module.description,
              style: LullabayTypography.bodyMedium.copyWith(
                color: LullabayColors.charcoal.withOpacity(0.72),
                height: 1.5,
              ),
            ),
          ],
          const SizedBox(height: 20),
          if (stages.isEmpty)
            const _ModuleMessage(
              title: 'Treści są w przygotowaniu',
              message: 'Wróć później lub sprawdź inne materiały w Wiedzy.',
            )
          else
            for (final entry in stages)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: _ModuleStageCard(
                  title: entry.value.title,
                  rangeLabel: _rangeLabel(entry.value),
                  content: entry.value.content,
                  tips: entry.value.tips,
                  sources: module.referenceBooks,
                  isFavorite: library.isFavorite(ArticleReference(
                    moduleId: moduleId,
                    stageIndex: entry.key,
                  )),
                  onToggleFavorite: () async {
                    try {
                      await ref
                          .read(contentLibraryProvider.notifier)
                          .toggleFavorite(ArticleReference(
                            moduleId: moduleId,
                            stageIndex: entry.key,
                          ));
                    } catch (_) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Nie udało się zapisać ulubionych.'),
                          ),
                        );
                      }
                    }
                  },
                ),
              ),
          if (hasSelectedStage) ...[
            const SizedBox(height: 4),
            OutlinedButton.icon(
              onPressed: () => context.go('/module/$moduleId'),
              icon: const Icon(Icons.view_list_outlined),
              label: const Text('Pokaż wszystkie tematy modułu'),
              style: OutlinedButton.styleFrom(
                foregroundColor: LullabayColors.clay,
                minimumSize: const Size.fromHeight(48),
              ),
            ),
          ],
          const SizedBox(height: 12),
          const _ModuleDisclaimer(),
        ],
      ),
    );
  }

  static String _rangeLabel(ModuleStageContent stage) {
    if (stage.weekRange != null) {
      return 'Zakres treści: tygodnie ${stage.weekRange!.replaceAll('-', '–')}';
    }
    if (stage.ageRange != null) return 'Zakres treści: ${stage.ageRange}';
    return 'Zakres treści nie został określony';
  }
}

class _ModuleStageCard extends StatelessWidget {
  final String title;
  final String rangeLabel;
  final String content;
  final List<String> tips;
  final List<String> sources;
  final bool isFavorite;
  final VoidCallback onToggleFavorite;

  const _ModuleStageCard({
    required this.title,
    required this.rangeLabel,
    required this.content,
    required this.tips,
    required this.sources,
    required this.isFavorite,
    required this.onToggleFavorite,
  });

  @override
  Widget build(BuildContext context) {
    final sourceLine = sources.join(' • ');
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
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: LullabayTypography.displayLarge.copyWith(
                    fontSize: 22,
                    color: LullabayColors.charcoal,
                  ),
                ),
              ),
              IconButton(
                tooltip: isFavorite
                    ? 'Usuń z ulubionych'
                    : 'Zapisz w ulubionych',
                onPressed: onToggleFavorite,
                icon: Icon(
                  isFavorite ? Icons.bookmark : Icons.bookmark_border,
                  color: LullabayColors.clay,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            rangeLabel,
            style: LullabayTypography.labelSmall.copyWith(
              color: LullabayColors.leaf,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (content.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              content,
              style: LullabayTypography.bodyMedium.copyWith(
                color: LullabayColors.charcoal.withOpacity(0.82),
                height: 1.6,
              ),
            ),
          ],
          if (tips.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              'Wskazówki z materiałów',
              style: LullabayTypography.bodyMedium.copyWith(
                color: LullabayColors.charcoal,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            for (final tip in tips)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.check_circle_outline,
                      size: 17,
                      color: LullabayColors.leaf,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        tip,
                        style: LullabayTypography.bodyMedium.copyWith(
                          color: LullabayColors.charcoal.withOpacity(0.82),
                          height: 1.45,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
          if (sources.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Divider(color: LullabayColors.sage),
            const SizedBox(height: 6),
            Text(
              'Źródła modułu: $sourceLine',
              style: LullabayTypography.labelSmall.copyWith(
                color: LullabayColors.charcoal.withOpacity(0.68),
                height: 1.45,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Data ostatniej weryfikacji nie jest podana w danych modułu.',
              style: LullabayTypography.labelSmall.copyWith(
                color: LullabayColors.charcoal.withOpacity(0.52),
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ModuleDisclaimer extends StatelessWidget {
  const _ModuleDisclaimer();

  @override
  Widget build(BuildContext context) {
    return Text(
      'Treści mają charakter edukacyjny i nie zastępują indywidualnej '
      'konsultacji ze specjalistą.',
      style: LullabayTypography.labelSmall.copyWith(
        color: LullabayColors.charcoal.withOpacity(0.62),
        height: 1.45,
      ),
    );
  }
}

class _ModuleMessage extends StatelessWidget {
  final String title;
  final String message;

  const _ModuleMessage({required this.title, required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.menu_book_outlined, size: 36, color: LullabayColors.clay),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: LullabayTypography.displayLarge.copyWith(
                fontSize: 22,
                color: LullabayColors.charcoal,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: LullabayTypography.bodyMedium.copyWith(
                color: LullabayColors.charcoal.withOpacity(0.7),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
