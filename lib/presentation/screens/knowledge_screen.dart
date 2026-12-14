import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:lullabay/core/animations/lullabay_animations.dart';
import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/typography.dart';
import 'package:lullabay/core/providers/content_providers.dart';
import 'package:lullabay/data/models/module_model.dart';
import 'package:lullabay/data/sources/module_json_loader.dart';

/// Filtry wyszukiwania aktualnie dostępnych materiałów w lokalnych modułach.
enum _KnowledgeStageFilter { all, pregnancy, baby }

class KnowledgeScreen extends ConsumerStatefulWidget {
  const KnowledgeScreen({super.key});

  @override
  ConsumerState<KnowledgeScreen> createState() => _KnowledgeScreenState();
}

class _KnowledgeScreenState extends ConsumerState<KnowledgeScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String? _selectedModuleId;
  _KnowledgeStageFilter _stageFilter = _KnowledgeStageFilter.all;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final modulesAsync = ref.watch(moduleContentsProvider);
    return Scaffold(
      backgroundColor: LullabayColors.sand,
      body: SafeArea(
        child: modulesAsync.when(
          data: (modules) => _buildCatalog(context, modules),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => _CatalogError(
            onRetry: () => ref.invalidate(moduleContentsProvider),
          ),
        ),
      ),
    );
  }

  Widget _buildCatalog(
    BuildContext context,
    Map<String, ModuleContent> modules,
  ) {
    final results = _findArticles(modules);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LullabayAnimations.fadeSlideUp(
            child: Text(
              'Wiedza',
              style: LullabayTypography.displayLarge.copyWith(
                color: LullabayColors.clay,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Szukaj w materiałach i filtruj je według etapu lub tematu. '
            'Cała biblioteka pozostaje dostępna.',
            style: LullabayTypography.bodyMedium.copyWith(
              color: LullabayColors.charcoal.withOpacity(0.72),
              height: 1.45,
            ),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _query = value),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Szukaj treści, np. sen lub karmienie…',
              prefixIcon: const Icon(Icons.search, color: LullabayColors.clay),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Wyczyść wyszukiwanie',
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                      icon: const Icon(Icons.close),
                    ),
              filled: true,
              fillColor: LullabayColors.cream,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(
                  color: LullabayColors.clay.withOpacity(0.3),
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(
                  color: LullabayColors.clay.withOpacity(0.3),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Etap',
            style: LullabayTypography.bodyMedium.copyWith(
              color: LullabayColors.charcoal,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final filter in _KnowledgeStageFilter.values)
                ChoiceChip(
                  label: Text(_stageFilterLabel(filter)),
                  selected: _stageFilter == filter,
                  onSelected: (_) => setState(() => _stageFilter = filter),
                  selectedColor: LullabayColors.sage,
                  backgroundColor: LullabayColors.cream,
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Temat',
            style: LullabayTypography.bodyMedium.copyWith(
              color: LullabayColors.charcoal,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Wszystkie'),
                selected: _selectedModuleId == null,
                onSelected: (_) => setState(() => _selectedModuleId = null),
                selectedColor: LullabayColors.sage,
                backgroundColor: LullabayColors.cream,
              ),
              for (final module in mvpModules)
                ChoiceChip(
                  label: Text(module.title),
                  selected: _selectedModuleId == module.id,
                  onSelected: (_) => setState(
                    () => _selectedModuleId = module.id,
                  ),
                  selectedColor: LullabayColors.sage,
                  backgroundColor: LullabayColors.cream,
                ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${results.length} ${_resultWord(results.length)}',
                  style: LullabayTypography.labelSmall.copyWith(
                    color: LullabayColors.charcoal.withOpacity(0.65),
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: _hasActiveFilters
                    ? () {
                        _searchController.clear();
                        setState(() {
                          _query = '';
                          _selectedModuleId = null;
                          _stageFilter = _KnowledgeStageFilter.all;
                        });
                      }
                    : null,
                icon: const Icon(Icons.clear_all, size: 18),
                label: const Text('Wyczyść filtry'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (results.isEmpty)
            _NoSearchResults(
              query: _query,
              onClear: () {
                _searchController.clear();
                setState(() {
                  _query = '';
                  _selectedModuleId = null;
                  _stageFilter = _KnowledgeStageFilter.all;
                });
              },
            )
          else
            for (final article in results)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: LullabayAnimations.fadeSlideUp(
                  child: _KnowledgeArticleCard(
                    article: article,
                    onTap: () => context.push(
                      '/module/${article.moduleId}?stage=${article.stageIndex}',
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }

  List<_KnowledgeArticle> _findArticles(
    Map<String, ModuleContent> modules,
  ) {
    final query = _normalize(_query.trim());
    final articles = <_KnowledgeArticle>[];

    for (final module in mvpModules) {
      if (_selectedModuleId != null && module.id != _selectedModuleId) {
        continue;
      }
      final content = modules[module.id];
      if (content == null) continue;

      for (var index = 0; index < content.stages.length; index++) {
        final stage = content.stages[index];
        final isPregnancy = stage.weekRange != null;
        if (_stageFilter == _KnowledgeStageFilter.pregnancy && !isPregnancy) {
          continue;
        }
        if (_stageFilter == _KnowledgeStageFilter.baby && isPregnancy) {
          continue;
        }

        final article = _KnowledgeArticle(
          moduleId: content.moduleId,
          moduleTitle: content.title.isEmpty ? module.title : content.title,
          moduleDescription: module.description,
          stageIndex: index,
          title: stage.title,
          scope: isPregnancy
              ? 'Ciąża • tygodnie ${stage.weekRange!.replaceAll('-', '–')}'
              : 'Dziecko • ${stage.ageRange ?? 'zakres wieku niepodany'}',
          content: stage.content,
          tips: stage.tips,
          sources: content.referenceBooks,
          isPregnancy: isPregnancy,
        );

        if (query.isEmpty || _normalize(article.searchText).contains(query)) {
          articles.add(article);
        }
      }
    }
    return articles;
  }

  bool get _hasActiveFilters =>
      _query.trim().isNotEmpty ||
      _selectedModuleId != null ||
      _stageFilter != _KnowledgeStageFilter.all;

  static String _stageFilterLabel(_KnowledgeStageFilter filter) {
    switch (filter) {
      case _KnowledgeStageFilter.all:
        return 'Wszystkie etapy';
      case _KnowledgeStageFilter.pregnancy:
        return 'Ciąża';
      case _KnowledgeStageFilter.baby:
        return 'Po porodzie';
    }
  }

  static String _resultWord(int count) {
    if (count == 1) return 'materiał';
    if (count % 10 >= 2 && count % 10 <= 4 && !(count % 100 >= 12 && count % 100 <= 14)) {
      return 'materiały';
    }
    return 'materiałów';
  }

  static String _normalize(String value) {
    return value
        .toLowerCase()
        .replaceAll('ą', 'a')
        .replaceAll('ć', 'c')
        .replaceAll('ę', 'e')
        .replaceAll('ł', 'l')
        .replaceAll('ń', 'n')
        .replaceAll('ó', 'o')
        .replaceAll('ś', 's')
        .replaceAll('ż', 'z')
        .replaceAll('ź', 'z');
  }
}

class _KnowledgeArticle {
  final String moduleId;
  final String moduleTitle;
  final String moduleDescription;
  final int stageIndex;
  final String title;
  final String scope;
  final String content;
  final List<String> tips;
  final List<String> sources;
  final bool isPregnancy;

  const _KnowledgeArticle({
    required this.moduleId,
    required this.moduleTitle,
    required this.moduleDescription,
    required this.stageIndex,
    required this.title,
    required this.scope,
    required this.content,
    required this.tips,
    required this.sources,
    required this.isPregnancy,
  });

  String get searchText => [
        moduleTitle,
        moduleDescription,
        title,
        scope,
        content,
        tips.join(' '),
        sources.join(' '),
      ].join(' ');

  String get excerpt {
    final text = content.trim();
    if (text.length <= 180) return text;
    return '${text.substring(0, 177).trimRight()}…';
  }
}

class _KnowledgeArticleCard extends StatelessWidget {
  final _KnowledgeArticle article;
  final VoidCallback onTap;

  const _KnowledgeArticleCard({required this.article, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final sourceLine = article.sources.take(2).join(' • ');
    return Material(
      color: LullabayColors.cream,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      article.moduleTitle.toUpperCase(),
                      style: LullabayTypography.labelSmall.copyWith(
                        color: LullabayColors.clay,
                        letterSpacing: 1,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Icon(
                    article.isPregnancy
                        ? Icons.pregnant_woman
                        : Icons.child_care,
                    color: LullabayColors.leaf,
                    size: 19,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                article.title,
                style: LullabayTypography.displayLarge.copyWith(
                  fontSize: 21,
                  color: LullabayColors.charcoal,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                article.scope,
                style: LullabayTypography.labelSmall.copyWith(
                  color: LullabayColors.leaf,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (article.excerpt.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  article.excerpt,
                  style: LullabayTypography.bodyMedium.copyWith(
                    color: LullabayColors.charcoal.withOpacity(0.78),
                    height: 1.45,
                  ),
                ),
              ],
              if (article.sources.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  'Źródła: $sourceLine',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: LullabayTypography.labelSmall.copyWith(
                    color: LullabayColors.charcoal.withOpacity(0.6),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Text(
                    'Czytaj materiał',
                    style: LullabayTypography.labelSmall.copyWith(
                      color: LullabayColors.clay,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  const Icon(
                    Icons.arrow_forward,
                    size: 17,
                    color: LullabayColors.clay,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoSearchResults extends StatelessWidget {
  final String query;
  final VoidCallback onClear;

  const _NoSearchResults({required this.query, required this.onClear});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: LullabayColors.cream,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          const Icon(Icons.search_off, color: LullabayColors.clay, size: 38),
          const SizedBox(height: 12),
          Text(
            query.trim().isEmpty
                ? 'Brak materiałów dla wybranych filtrów'
                : 'Brak wyników dla „$query”',
            textAlign: TextAlign.center,
            style: LullabayTypography.bodyMedium.copyWith(
              color: LullabayColors.charcoal,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Zmień hasło lub filtry. Cały katalog możesz przywrócić jednym przyciskiem.',
            textAlign: TextAlign.center,
            style: LullabayTypography.labelSmall.copyWith(
              color: LullabayColors.charcoal.withOpacity(0.66),
              height: 1.45,
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: onClear,
            child: const Text('Pokaż cały katalog'),
          ),
        ],
      ),
    );
  }
}

class _CatalogError extends StatelessWidget {
  final VoidCallback onRetry;

  const _CatalogError({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: LullabayColors.clay, size: 36),
            const SizedBox(height: 12),
            const Text('Nie udało się wczytać katalogu Wiedza.'),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: onRetry,
              child: const Text('Spróbuj ponownie'),
            ),
          ],
        ),
      ),
    );
  }
}
