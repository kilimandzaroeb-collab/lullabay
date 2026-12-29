import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:lullabay/core/animations/lullabay_animations.dart';
import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/illustrations.dart';
import 'package:lullabay/core/design/typography.dart';
import 'package:lullabay/core/providers/content_library_provider.dart';
import 'package:lullabay/core/providers/content_providers.dart';
import 'package:lullabay/core/providers/profile_providers.dart';
import 'package:lullabay/data/models/content_library.dart';
import 'package:lullabay/data/models/module_model.dart';
import 'package:lullabay/data/models/user_profile.dart';
import 'package:lullabay/data/sources/module_json_loader.dart';
import 'package:lullabay/domain/use_cases/knowledge_search_service.dart';
import 'package:lullabay/domain/use_cases/recommendation_service.dart';

/// Filtry wyszukiwania aktualnie dostępnych materiałów w lokalnych modułach.
enum _KnowledgeStageFilter { all, pregnancy, baby }

enum _KnowledgeCollectionFilter { all, favorites, recent }

class KnowledgeScreen extends ConsumerStatefulWidget {
  final String? initialCollection;

  const KnowledgeScreen({super.key, this.initialCollection});

  @override
  ConsumerState<KnowledgeScreen> createState() => _KnowledgeScreenState();
}

class _KnowledgeScreenState extends ConsumerState<KnowledgeScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String? _selectedModuleId;
  _KnowledgeStageFilter _stageFilter = _KnowledgeStageFilter.all;
  _KnowledgeCollectionFilter _collectionFilter =
      _KnowledgeCollectionFilter.all;
  bool _shortReadsOnly = false;
  bool _showAllCategories = false;

  @override
  void initState() {
    super.initState();
    _collectionFilter = _collectionFromRoute(widget.initialCollection);
  }

  @override
  void didUpdateWidget(covariant KnowledgeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialCollection != widget.initialCollection) {
      _collectionFilter = _collectionFromRoute(widget.initialCollection);
      _searchController.clear();
      _query = '';
      _selectedModuleId = null;
      _stageFilter = _KnowledgeStageFilter.all;
      _shortReadsOnly = false;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final modulesAsync = ref.watch(moduleContentsProvider);
    final libraryAsync = ref.watch(contentLibraryProvider);
    final library = libraryAsync.asData?.value ?? ContentLibraryState.empty;
    final profile = ref.watch(userProfileProvider).asData?.value;
    return Scaffold(
      backgroundColor: context.lullabayColors.sand,
      body: SafeArea(
        child: modulesAsync.when(
          data: (modules) => _buildCatalog(
            context,
            modules,
            library,
            profile,
            libraryHasError: libraryAsync.hasError,
          ),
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
    ContentLibraryState library,
    UserProfile? profile, {
    required bool libraryHasError,
  }) {
    final allArticles = _findArticles(modules);
    final results = _applyCollectionFilter(allArticles, library);
    final recommendations = _recommendedArticles(allArticles, profile);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: LullabayAnimations.fadeSlideUp(
                  child: Text(
                    'Wiedza',
                    style: LullabayTypography.displayLarge.copyWith(
                      fontSize: 23,
                      color: context.lullabayColors.charcoal,
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Zapytaj o temat',
                onPressed: () => context.push('/zapytaj'),
                icon: Icon(
                  Icons.chat_bubble_outline_rounded,
                  color: context.lullabayColors.primaryDark,
                ),
              ),
            ],
          ),
          if (libraryHasError) ...[
            const SizedBox(height: 10),
            _LibraryLoadErrorBanner(
              onRetry: () => ref.invalidate(contentLibraryProvider),
            ),
          ],
          const SizedBox(height: 10),
          TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _query = value),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              isDense: true,
              hintText: 'Czego szukasz? np. karmienie, sen…',
              prefixIcon: Icon(Icons.search, color: context.lullabayColors.clay),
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
              fillColor: context.lullabayColors.cream,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: context.lullabayColors.clay.withOpacity(0.3),
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: context.lullabayColors.clay.withOpacity(0.3),
                ),
              ),
            ),
          ),
          const SizedBox(height: 11),
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Text(
                      'Filtry',
                      style: LullabayTypography.bodyMedium.copyWith(
                        color: context.lullabayColors.charcoal,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (_activeFilterCount > 0) ...[
                      const SizedBox(width: 8),
                      Text(
                        _activeFilterCountLabel(),
                        style: LullabayTypography.labelSmall.copyWith(
                          color: context.lullabayColors.mutedText,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (_hasActiveFilters)
                TextButton.icon(
                  onPressed: _clearFilters,
                  icon: const Icon(Icons.clear_all, size: 18),
                  label: const Text('Wyczyść'),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              PopupMenuButton<String>(
                tooltip: 'Filtruj według tematu',
                onSelected: (moduleId) => setState(
                  () => _selectedModuleId = moduleId == '__all_topics__'
                      ? null
                      : moduleId,
                ),
                itemBuilder: (context) => [
                  const PopupMenuItem<String>(
                    value: '__all_topics__',
                    child: Text('Wszystkie tematy'),
                  ),
                  for (final module in mvpModules)
                    if (modules.containsKey(module.id))
                      PopupMenuItem<String>(
                        value: module.id,
                        child: Text(_categoryTitle(module.id)),
                      ),
                ],
                child: _KnowledgeFilterMenuChip(
                  label:
                      'Temat: ${_selectedModuleId == null ? 'wszystkie' : _categoryTitle(_selectedModuleId!)}',
                  selected: _selectedModuleId != null,
                ),
              ),
              PopupMenuButton<_KnowledgeStageFilter>(
                tooltip: 'Filtruj według etapu',
                onSelected: (filter) => setState(() => _stageFilter = filter),
                itemBuilder: (context) => [
                  for (final filter in _KnowledgeStageFilter.values)
                    PopupMenuItem<_KnowledgeStageFilter>(
                      value: filter,
                      child: Text(_stageFilterLabel(filter)),
                    ),
                ],
                child: _KnowledgeFilterMenuChip(
                  label: 'Etap: ${_stageFilterLabel(_stageFilter)}',
                  selected: _stageFilter != _KnowledgeStageFilter.all,
                ),
              ),
              FilterChip(
                label: const Text('Czas: <5 min'),
                selected: _shortReadsOnly,
                onSelected: (selected) =>
                    setState(() => _shortReadsOnly = selected),
                selectedColor: context.lullabayColors.mint,
                backgroundColor: context.lullabayColors.cream,
                materialTapTargetSize: MaterialTapTargetSize.padded,
              ),
              PopupMenuButton<_KnowledgeCollectionFilter>(
                tooltip: 'Filtruj według zapisów',
                onSelected: (filter) =>
                    setState(() => _collectionFilter = filter),
                itemBuilder: (context) => [
                  for (final filter in _KnowledgeCollectionFilter.values)
                    PopupMenuItem<_KnowledgeCollectionFilter>(
                      value: filter,
                      child: Text(_collectionFilterLabel(filter, library)),
                    ),
                ],
                child: _KnowledgeFilterMenuChip(
                  label:
                      'Pokaż: ${_collectionFilterLabel(_collectionFilter, library)}',
                  selected: _collectionFilter != _KnowledgeCollectionFilter.all,
                ),
              ),
            ],
          ),
          if (_query.trim().isEmpty && !_hasActiveFilters) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Kategorie',
                    style: LullabayTypography.displayLarge.copyWith(
                      fontSize: 17,
                      color: context.lullabayColors.charcoal,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => setState(
                    () => _showAllCategories = !_showAllCategories,
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: context.lullabayColors.primaryDark,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    minimumSize: const Size(48, 48),
                  ),
                  child: Text(_showAllCategories ? 'Mniej' : 'Wszystkie'),
                ),
              ],
            ),
            const SizedBox(height: 5),
            _buildCategoryGrid(modules),
          ],
          if (!_hasActiveFilters && recommendations.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text(
              profile?.interests.isNotEmpty == true
                  ? 'Polecane dla Ciebie'
                  : 'Materiały do odkrycia',
              style: LullabayTypography.displayLarge.copyWith(
                fontSize: 18,
                color: context.lullabayColors.leaf,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              profile?.status == ProfileStatus.knowledge
                  ? 'Propozycje z całego katalogu do swobodnego odkrywania — '
                      'bez dopasowania do etapu.'
                  : 'Wybór z lokalnego katalogu. Możesz przeglądać wszystkie '
                      'materiały poniżej.',
              style: LullabayTypography.labelSmall.copyWith(
                color: context.lullabayColors.mutedText,
              ),
            ),
            const SizedBox(height: 10),
            for (final article in recommendations.take(2))
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _KnowledgeArticleCard(
                  article: article,
                  isFavorite: library.isFavorite(article.reference),
                  onTap: () => _openArticle(article),
                  onToggleFavorite: () => _toggleFavorite(article),
                ),
              ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  _hasActiveFilters
                      ? 'Wyniki wyszukiwania'
                      : 'Wszystkie materiały',
                  style: LullabayTypography.bodyMedium.copyWith(
                    color: context.lullabayColors.charcoal,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${results.length} ${_resultWord(results.length)}',
                style: LullabayTypography.labelSmall.copyWith(
                  color: context.lullabayColors.mutedText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (results.isEmpty)
            _NoSearchResults(
              title: _emptyTitle(library),
              message: _emptyMessage(library),
              onClear: _clearFilters,
            )
          else
            for (final article in results)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: LullabayAnimations.fadeSlideUp(
                  child: _KnowledgeArticleCard(
                    article: article,
                    isFavorite: library.isFavorite(article.reference),
                    onTap: () => _openArticle(article),
                    onToggleFavorite: () => _toggleFavorite(article),
                  ),
                ),
              ),
        ],
      ),
    );
  }

  Widget _buildCategoryGrid(Map<String, ModuleContent> modules) {
    const categoryOrder = [
      'nutrition',
      'development',
      'sleep',
      'pregnancy',
      'parenting',
      'play',
    ];
    final modulesById = {for (final module in mvpModules) module.id: module};
    final categories = <Module>[
      for (final id in categoryOrder)
        if (modules.containsKey(id) && modulesById.containsKey(id))
          modulesById[id]!,
    ];
    final visibleCategories = _showAllCategories
        ? categories
        : categories.take(4).toList(growable: false);
    if (visibleCategories.isEmpty) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 620 ? 3 : 2;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: visibleCategories.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 9,
            mainAxisSpacing: 9,
            childAspectRatio: columns == 2 ? 1.48 : 1.55,
          ),
          itemBuilder: (context, index) {
            final module = visibleCategories[index];
            return _KnowledgeCategoryCard(
              title: _categoryTitle(module.id),
              icon: _categoryIcon(module.id),
              imageAsset: LullabayIllustrations.forModule(module.id),
              tint: _categoryTint(module.id),
              selected: _selectedModuleId == module.id,
              onTap: () => setState(() {
                _selectedModuleId =
                    _selectedModuleId == module.id ? null : module.id;
              }),
            );
          },
        );
      },
    );
  }

  List<_KnowledgeArticle> _recommendedArticles(
    List<_KnowledgeArticle> articles,
    UserProfile? profile,
  ) {
    if (profile?.status.pausesPregnancyContent == true) return const [];

    final interests = profile?.interests ?? const <String>[];
    final recommendations = <_KnowledgeArticle>[];
    final recommendedModuleIds = <String>{};

    for (final interest in interests) {
      final moduleId = RecommendationService.interestModuleMap[interest];
      if (moduleId == null || recommendedModuleIds.contains(moduleId)) continue;
      for (final article in articles) {
        if (article.moduleId == moduleId) {
          recommendations.add(article);
          recommendedModuleIds.add(moduleId);
          break;
        }
      }
    }

    for (final article in articles) {
      if (recommendations.length >= 3) break;
      if (recommendedModuleIds.add(article.moduleId)) {
        recommendations.add(article);
      }
    }
    return recommendations.toList(growable: false);
  }

  String _categoryTitle(String moduleId) => switch (moduleId) {
        'pregnancy' => 'Zdrowie i wizyty',
        'sleep' => 'Sen i odpoczynek',
        'nutrition' => 'Karmienie piersią',
        'development' => 'Rozwój i zabawa',
        'parenting' => 'Relacje i rodzicielstwo',
        'play' => 'Zabawy i Montessori',
        _ => 'Pozostałe materiały',
      };

  IconData _categoryIcon(String moduleId) => switch (moduleId) {
        'pregnancy' => Icons.medical_services_outlined,
        'sleep' => Icons.bedtime_outlined,
        'nutrition' => Icons.child_care,
        'development' => Icons.toys_outlined,
        'parenting' => Icons.people_outline,
        'play' => Icons.extension_outlined,
        _ => Icons.menu_book_outlined,
      };

  Color _categoryTint(String moduleId) => switch (moduleId) {
        'pregnancy' => context.lullabayColors.mint,
        'sleep' => context.lullabayColors.sky,
        'nutrition' => context.lullabayColors.peach,
        'development' => context.lullabayColors.butter,
        'parenting' => context.lullabayColors.sage,
        'play' => context.lullabayColors.dustyRose,
        _ => context.lullabayColors.sage,
      };

  List<_KnowledgeArticle> _findArticles(
    Map<String, ModuleContent> modules,
  ) {
    final query = _query.trim();
    final matchedReferenceIds = query.isEmpty
        ? null
        : KnowledgeSearchService.search(
            query,
            modules,
            limit: modules.values.fold<int>(
              0,
              (count, module) => count + module.stages.length,
            ),
          ).map((result) => result.reference.id).toSet();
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
          stageIndex: index,
          title: stage.title,
          scope: isPregnancy
              ? 'Ciąża • tygodnie ${stage.weekRange!.replaceAll('-', '–')}'
              : 'Dziecko • ${stage.ageRange ?? 'zakres wieku niepodany'}',
          content: stage.content,
          tips: stage.tips,
        );

        if (matchedReferenceIds != null &&
            !matchedReferenceIds.contains(article.reference.id)) {
          continue;
        }
        if (_shortReadsOnly && article.estimatedReadMinutes >= 5) continue;
        articles.add(article);
      }
    }
    return articles;
  }

  List<_KnowledgeArticle> _applyCollectionFilter(
    List<_KnowledgeArticle> articles,
    ContentLibraryState library,
  ) {
    switch (_collectionFilter) {
      case _KnowledgeCollectionFilter.all:
        return articles;
      case _KnowledgeCollectionFilter.favorites:
        return articles
            .where((article) => library.isFavorite(article.reference))
            .toList();
      case _KnowledgeCollectionFilter.recent:
        final articlesById = {
          for (final article in articles) article.reference.id: article,
        };
        return library
            .recentArticles()
            .map((entry) => articlesById[entry.article.id])
            .whereType<_KnowledgeArticle>()
            .toList();
    }
  }

  Future<void> _openArticle(_KnowledgeArticle article) async {
    try {
      await ref
          .read(contentLibraryProvider.notifier)
          .recordOpened(article.reference);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Nie udało się zapisać historii czytania.')),
        );
      }
    }
    if (!mounted) return;
    context.push('/module/${article.moduleId}?stage=${article.stageIndex}');
  }

  Future<void> _toggleFavorite(_KnowledgeArticle article) async {
    try {
      await ref
          .read(contentLibraryProvider.notifier)
          .toggleFavorite(article.reference);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Nie udało się zapisać ulubionych.')),
        );
      }
    }
  }

  void _clearFilters() {
    _searchController.clear();
    setState(() {
      _query = '';
      _selectedModuleId = null;
      _stageFilter = _KnowledgeStageFilter.all;
      _collectionFilter = _KnowledgeCollectionFilter.all;
      _shortReadsOnly = false;
    });
  }

  String _emptyTitle(ContentLibraryState library) {
    if (_query.trim().isNotEmpty) return 'Brak wyników dla „$_query”';
    switch (_collectionFilter) {
      case _KnowledgeCollectionFilter.all:
        return 'Brak materiałów dla wybranych filtrów';
      case _KnowledgeCollectionFilter.favorites:
        return library.favoriteArticleIds.isEmpty
            ? 'Nie masz jeszcze ulubionych materiałów'
            : 'Brak ulubionych dla wybranych filtrów';
      case _KnowledgeCollectionFilter.recent:
        return library.lastOpenedAtByArticleId.isEmpty
            ? 'Nie masz jeszcze ostatnio czytanych materiałów'
            : 'Brak ostatnio czytanych dla wybranych filtrów';
    }
  }

  String _emptyMessage(ContentLibraryState library) {
    if (_query.trim().isNotEmpty ||
        _collectionFilter == _KnowledgeCollectionFilter.all) {
      return 'Zmień hasło lub filtry albo przywróć cały katalog jednym przyciskiem.';
    }
    if (_collectionFilter == _KnowledgeCollectionFilter.favorites &&
        library.favoriteArticleIds.isEmpty) {
      return 'Użyj ikony zakładki przy materiale, aby zapisać go na później.';
    }
    if (_collectionFilter == _KnowledgeCollectionFilter.recent &&
        library.lastOpenedAtByArticleId.isEmpty) {
      return 'Otwórz materiał z katalogu — znajdziesz go później w tej sekcji.';
    }
    return 'Zmień hasło lub filtry, aby zobaczyć zapisane materiały.';
  }

  int get _activeFilterCount {
    var count = 0;
    if (_query.trim().isNotEmpty) count++;
    if (_selectedModuleId != null) count++;
    if (_stageFilter != _KnowledgeStageFilter.all) count++;
    if (_collectionFilter != _KnowledgeCollectionFilter.all) count++;
    if (_shortReadsOnly) count++;
    return count;
  }

  bool get _hasActiveFilters => _activeFilterCount > 0;

  String _activeFilterCountLabel() {
    final count = _activeFilterCount;
    if (count == 1) return '1 filtr aktywny';
    final lastDigit = count % 10;
    final lastTwoDigits = count % 100;
    if (lastDigit >= 2 &&
        lastDigit <= 4 &&
        (lastTwoDigits < 12 || lastTwoDigits > 14)) {
      return '$count filtry aktywne';
    }
    return '$count filtrów aktywnych';
  }

  static _KnowledgeCollectionFilter _collectionFromRoute(String? value) {
    switch (value) {
      case 'favorites':
        return _KnowledgeCollectionFilter.favorites;
      case 'recent':
        return _KnowledgeCollectionFilter.recent;
      default:
        return _KnowledgeCollectionFilter.all;
    }
  }

  static String _collectionFilterLabel(
    _KnowledgeCollectionFilter filter,
    ContentLibraryState library,
  ) {
    switch (filter) {
      case _KnowledgeCollectionFilter.all:
        return 'Wszystkie';
      case _KnowledgeCollectionFilter.favorites:
        return 'Ulubione (${library.favoriteArticleIds.length})';
      case _KnowledgeCollectionFilter.recent:
        return 'Ostatnio czytane (${library.lastOpenedAtByArticleId.length})';
    }
  }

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
    if (count % 10 >= 2 &&
        count % 10 <= 4 &&
        !(count % 100 >= 12 && count % 100 <= 14)) {
      return 'materiały';
    }
    return 'materiałów';
  }

}

class _KnowledgeFilterMenuChip extends StatelessWidget {
  final String label;
  final bool selected;

  const _KnowledgeFilterMenuChip({
    required this.label,
    required this.selected,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.lullabayColors;
    final foreground = selected ? palette.primaryDark : palette.charcoal;
    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: selected ? palette.mint : palette.cream,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: selected
              ? palette.primaryDark.withValues(alpha: 0.4)
              : palette.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: LullabayTypography.labelSmall.copyWith(
              color: foreground,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 4),
          Icon(Icons.expand_more_rounded, size: 18, color: foreground),
        ],
      ),
    );
  }
}

class _KnowledgeArticle {
  final String moduleId;
  final String moduleTitle;
  final int stageIndex;
  final String title;
  final String scope;
  final String content;
  final List<String> tips;

  const _KnowledgeArticle({
    required this.moduleId,
    required this.moduleTitle,
    required this.stageIndex,
    required this.title,
    required this.scope,
    required this.content,
    required this.tips,
  });

  ArticleReference get reference =>
      ArticleReference(moduleId: moduleId, stageIndex: stageIndex);

  int get estimatedReadMinutes {
    final text = [content, tips.join(' ')].join(' ').trim();
    final words = text
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .length;
    return (words / 200).ceil().clamp(1, 99).toInt();
  }
}

class _KnowledgeCategoryCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final String imageAsset;
  final Color tint;
  final bool selected;
  final VoidCallback onTap;

  const _KnowledgeCategoryCard({
    required this.title,
    required this.icon,
    required this.imageAsset,
    required this.tint,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: 'Kategoria: $title',
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Ink(
            decoration: BoxDecoration(
              color: tint.withOpacity(selected ? 0.9 : 0.68),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected ? context.lullabayColors.primaryDark : Colors.transparent,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 50,
                    height: 42,
                    decoration: BoxDecoration(
                      color: context.lullabayColors.cream,
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(
                        color: context.lullabayColors.border.withOpacity(0.6),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.asset(
                        imageAsset,
                        width: 50,
                        height: 42,
                        fit: BoxFit.contain,
                        cacheWidth: 150,
                        cacheHeight: 126,
                        excludeFromSemantics: true,
                        errorBuilder: (context, error, stackTrace) => Icon(
                          icon,
                          size: 24,
                          color: context.lullabayColors.primaryDark,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    title,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: LullabayTypography.labelSmall.copyWith(
                      color: context.lullabayColors.charcoal,
                      fontSize: 12,
                      height: 1.2,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _KnowledgeArticleCard extends StatelessWidget {
  final _KnowledgeArticle article;
  final bool isFavorite;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;

  const _KnowledgeArticleCard({
    required this.article,
    required this.isFavorite,
    required this.onTap,
    required this.onToggleFavorite,
  });

  Color _tintFor(BuildContext context) => switch (article.moduleId) {
        'nutrition' => context.lullabayColors.peach,
        'development' || 'play' => context.lullabayColors.butter,
        'sleep' => context.lullabayColors.sky,
        'pregnancy' => context.lullabayColors.mint,
        _ => context.lullabayColors.dustyRose,
      };

  IconData get _icon => switch (article.moduleId) {
        'nutrition' => Icons.child_care,
        'development' || 'play' => Icons.toys_outlined,
        'sleep' => Icons.nightlight_outlined,
        'pregnancy' => Icons.medical_services_outlined,
        _ => Icons.favorite_border_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final tint = _tintFor(context);
    return Material(
      color: context.lullabayColors.cream,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: context.lullabayColors.border),
            boxShadow: [
              BoxShadow(
                color: context.lullabayColors.charcoal.withOpacity(0.035),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 58,
                height: 68,
                decoration: BoxDecoration(
                  color: tint,
                  borderRadius: BorderRadius.circular(11),
                ),
                alignment: Alignment.center,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(11),
                  child: Image.asset(
                    LullabayIllustrations.forModule(article.moduleId),
                    width: 58,
                    height: 68,
                    fit: BoxFit.cover,
                    cacheWidth: 174,
                    cacheHeight: 204,
                    excludeFromSemantics: true,
                    errorBuilder: (context, error, stackTrace) => Icon(
                      _icon,
                      size: 30,
                      color: context.lullabayColors.primaryDark,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      article.moduleTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LullabayTypography.labelSmall.copyWith(
                        fontSize: 10,
                        color: context.lullabayColors.primaryDark,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      article.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: LullabayTypography.bodyMedium.copyWith(
                        fontSize: 13,
                        height: 1.25,
                        color: context.lullabayColors.charcoal,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.schedule_outlined,
                          size: 13,
                          color: context.lullabayColors.mutedText,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          '${article.estimatedReadMinutes} min czytania',
                          style: LullabayTypography.labelSmall.copyWith(
                            fontSize: 10,
                            color: context.lullabayColors.mutedText,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      article.scope,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LullabayTypography.labelSmall.copyWith(
                        fontSize: 9,
                        color: context.lullabayColors.mutedText,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 2),
              IconButton(
                tooltip: isFavorite
                    ? 'Usuń z ulubionych'
                    : 'Zapisz w ulubionych',
                constraints: const BoxConstraints.tightFor(width: 48, height: 48),
                onPressed: onToggleFavorite,
                icon: Icon(
                  isFavorite ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                  size: 20,
                  color: context.lullabayColors.primaryDark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoSearchResults extends StatelessWidget {
  final String title;
  final String message;
  final VoidCallback onClear;

  const _NoSearchResults({
    required this.title,
    required this.message,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: context.lullabayColors.cream,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Icon(Icons.search_off, color: context.lullabayColors.clay, size: 38),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: LullabayTypography.bodyMedium.copyWith(
              color: context.lullabayColors.charcoal,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: LullabayTypography.labelSmall.copyWith(
              color: context.lullabayColors.mutedText,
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

class _LibraryLoadErrorBanner extends StatelessWidget {
  final VoidCallback onRetry;

  const _LibraryLoadErrorBanner({required this.onRetry});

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
              'Nie udało się wczytać ulubionych i historii. Katalog pozostaje dostępny.',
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
            Icon(Icons.error_outline, color: context.lullabayColors.clay, size: 36),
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
