import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/illustrations.dart';
import 'package:lullabay/core/design/typography.dart';
import 'package:lullabay/core/providers/content_library_provider.dart';
import 'package:lullabay/core/providers/content_providers.dart';
import 'package:lullabay/core/utils/pdf_export.dart';
import 'package:lullabay/data/models/content_library.dart';
import 'package:lullabay/data/sources/module_json_loader.dart';
import 'package:lullabay/presentation/widgets/page_header.dart';
import 'package:lullabay/presentation/widgets/route_back_button.dart';
import 'package:lullabay/presentation/widgets/stage_content_sections.dart';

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
    final libraryAsync = ref.watch(contentLibraryProvider);
    final library = libraryAsync.asData?.value ?? ContentLibraryState.empty;
    return Scaffold(
      backgroundColor: context.lullabayColors.sand,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: const RouteBackButton(fallbackLocation: '/wiedza'),
        backgroundColor: context.lullabayColors.sand,
        foregroundColor: context.lullabayColors.clay,
        title: Text(
          title,
          style: LullabayTypography.displayLarge.copyWith(
            fontSize: 22,
            color: context.lullabayColors.charcoal,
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
            return _buildContent(
              context,
              module,
              library,
              ref,
              libraryHasError: libraryAsync.hasError,
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => _ModuleMessage(
            title: 'Nie udało się wczytać treści',
            message: 'Treść jest zapisana w aplikacji. Spróbuj wczytać ją ponownie.',
            onRetry: () => ref.invalidate(moduleContentsProvider),
          ),
        ),
      ),
    );
  }

  Future<void> _exportModule(BuildContext context, ModuleContent module) async {
    try {
      await exportModuleToPdf(module: module);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('PDF modułu przekazano do udostępniania.'),
        ),
      );
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nie udało się utworzyć PDF modułu.')),
      );
    }
  }

  Widget _buildContent(
    BuildContext context,
    ModuleContent module,
    ContentLibraryState library,
    WidgetRef ref, {
    required bool libraryHasError,
  }) {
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
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LullabayPageHeader(
            eyebrow: hasSelectedStage ? 'Materiał z katalogu' : 'Z literatury',
            title: module.title,
            subtitle: module.description.isNotEmpty
                ? module.description
                : 'Materiały dostępne lokalnie, do odkrywania we własnym tempie.',
            illustration: LullabayIllustrations.forModule(moduleId),
            fallbackIcon: Icons.menu_book_outlined,
          ),
          const SizedBox(height: 16),
          if (libraryHasError) ...[
            _ModuleLibraryErrorBanner(
              onRetry: () => ref.invalidate(contentLibraryProvider),
            ),
            const SizedBox(height: 12),
          ],
          if (module.stages.isNotEmpty) ...[
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _exportModule(context, module),
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: const Text('Eksportuj cały moduł jako PDF'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: context.lullabayColors.primaryDark,
                  minimumSize: const Size.fromHeight(48),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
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
                  bodyChanges: entry.value.bodyChanges,
                  curiosities: entry.value.curiosities,
                  tips: entry.value.tips,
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
              onPressed: () => context.pushReplacement('/module/$moduleId'),
              icon: const Icon(Icons.view_list_outlined),
              label: const Text('Pokaż wszystkie tematy modułu'),
              style: OutlinedButton.styleFrom(
                foregroundColor: context.lullabayColors.clay,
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
  final List<String> bodyChanges;
  final List<String> curiosities;
  final List<String> tips;
  final bool isFavorite;
  final VoidCallback onToggleFavorite;

  const _ModuleStageCard({
    required this.title,
    required this.rangeLabel,
    required this.content,
    this.bodyChanges = const <String>[],
    this.curiosities = const <String>[],
    required this.tips,
    required this.isFavorite,
    required this.onToggleFavorite,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: context.lullabayColors.cream,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: context.lullabayColors.sage.withOpacity(0.38)),
        boxShadow: [
          BoxShadow(
            color: context.lullabayColors.charcoal.withOpacity(0.035),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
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
                    color: context.lullabayColors.charcoal,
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
                  color: context.lullabayColors.clay,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            rangeLabel,
            style: LullabayTypography.labelSmall.copyWith(
              color: context.lullabayColors.leaf,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 14),
          StageContentSections(
            content: content,
            bodyChanges: bodyChanges,
            curiosities: curiosities,
            tips: tips,
          ),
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
        color: context.lullabayColors.mutedText,
        height: 1.45,
      ),
    );
  }
}

class _ModuleLibraryErrorBanner extends StatelessWidget {
  final VoidCallback onRetry;

  const _ModuleLibraryErrorBanner({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.lullabayColors.cream,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.lullabayColors.border),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, color: context.lullabayColors.primaryDark),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Nie udało się wczytać ulubionych i historii.',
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

class _ModuleMessage extends StatelessWidget {
  final String title;
  final String message;
  final VoidCallback? onRetry;

  const _ModuleMessage({
    required this.title,
    required this.message,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.menu_book_outlined, size: 36, color: context.lullabayColors.clay),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: LullabayTypography.displayLarge.copyWith(
                fontSize: 22,
                color: context.lullabayColors.charcoal,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: LullabayTypography.bodyMedium.copyWith(
                color: context.lullabayColors.mutedText,
              ),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 14),
              OutlinedButton(
                onPressed: onRetry,
                child: const Text('Spróbuj ponownie'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
