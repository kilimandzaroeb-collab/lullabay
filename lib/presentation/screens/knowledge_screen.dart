import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:lullabay/core/animations/lullabay_animations.dart';
import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/typography.dart';
import 'package:lullabay/core/providers/content_library_provider.dart';
import 'package:lullabay/core/providers/content_providers.dart';
import 'package:lullabay/core/providers/profile_providers.dart';
import 'package:lullabay/data/models/content_library.dart';
import 'package:lullabay/data/models/module_model.dart';
import 'package:lullabay/data/models/user_profile.dart';
import 'package:lullabay/data/sources/module_json_loader.dart';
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
      backgroundColor: LullabayColors.sand,
      body: SafeArea(
        child: modulesAsync.when(
          data: (modules) => _buildCatalog(context, modules, library, profile),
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
    UserProfile? profile,
  ) {
    final allArticles = _findArticles(modules);
    final results = _applyCollectionFilter(allArticles, library);
    final recommendations = _recommendedArticles(allArticles, profile);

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
            'Ulubione i historia czytania zapisują się lokalnie.',
            style: LullabayTypography.bodyMedium.copyWith(
              color: LullabayColors.charcoal.withOpacity(0.72),
              height: 1.45,
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => context.push('/zapytaj'),
              icon: const Icon(Icons.help_outline, size: 18),
              label: const Text('Zapytaj o temat'),
            ),
          ),
          const SizedBox(height: 8),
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
            'Filtry',
            style: LullabayTypography.bodyMedium.copyWith(
              color: LullabayColors.charcoal,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final filter in _KnowledgeStageFilter.values) ...[
                  ChoiceChip(
                    label: Text(_stageFilterLabel(filter)),
                    selected: _stageFilter == filter,
                    onSelected: (_) => setState(() => _stageFilter = filter),
                    selectedColor: LullabayColors.sage,
                    backgroundColor: LullabayColors.cream,
                  ),
                  const SizedBox(width: 8),
                ],
                FilterChip(
                  label: const Text('Czas: <5 min'),
                  selected: _shortReadsOnly,
                  onSelected: (selected) =>
                      setState(() => _shortReadsOnly = selected),
                  selectedColor: LullabayColors.sage,
                  backgroundColor: LullabayColors.cream,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final filter in _KnowledgeCollectionFilter.values) ...[
                  ChoiceChip(
                    label: Text(_collectionFilterLabel(filter, library)),
                    selected: _collectionFilter == filter,
                    onSelected: (_) => setState(() => _collectionFilter = filter),
                    selectedColor: LullabayColors.sage,
                    backgroundColor: LullabayColors.cream,
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          if (_query.trim().isEmpty) ...[
            const SizedBox(height: 18),
            Text(
              'Kategorie',
              style: LullabayTypography.bodyMedium.copyWith(
                color: LullabayColors.charcoal,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            _buildCategoryGrid(modules),
          ],
          if (!_hasActiveFilters && recommendations.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text(
              profile?.interests.isNotEmpty == true
                  ? 'Polecane dla Ciebie'
                  : 'Materiały do odkrycia',
              style: LullabayTypography.displayLarge.copyWith(
                fontSize: 20,
                color: LullabayColors.leaf,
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
                color: LullabayColors.charcoal.withOpacity(0.65),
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
                    color: LullabayColors.charcoal,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: _hasActiveFilters ? _clearFilters : null,
                icon: const Icon(Icons.clear_all, size: 18),
                label: const Text('Wyczyść'),
              ),
            ],
          ),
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
    final categories = mvpModules
        .where((module) => modules.containsKey(module.id))
        .toList(growable: false);
    if (categories.isEmpty) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 620 ? 3 : 2;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: categories.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: columns == 2 ? 1.65 : 1.8,
          ),
          itemBuilder: (context, index) {
            final module = categories[index];
            return _KnowledgeCategoryCard(
              title: _categoryTitle(module.id),
              icon: _categoryIcon(module.id),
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
        'pregnancy' => 'Ciąża i poród',
        'sleep' => 'Sen i odpoczynek',
        'nutrition' => 'Karmienie i żywienie',
        'development' => 'Rozwój dziecka',
        'parenting' => 'Relacje i rodzicielstwo',
        'play' => 'Zabawy i Montessori',
        _ => 'Pozostałe materiały',
      };

  IconData _categoryIcon(String moduleId) => switch (moduleId) {
        'pregnancy' => Icons.favorite_border,
        'sleep' => Icons.bedtime_outlined,
        'nutrition' => Icons.restaurant_outlined,
        'development' => Icons.child_care,
        'parenting' => Icons.people_outline,
        'play' => Icons.toys_outlined,
        _ => Icons.menu_book_outlined,
      };

  Color _categoryTint(String moduleId) => switch (moduleId) {
        'pregnancy' => LullabayColors.dustyRose,
        'sleep' => LullabayColors.midnight,
        'nutrition' => LullabayColors.peach,
        'development' => LullabayColors.sage,
        'parenting' => LullabayColors.clay,
        'play' => LullabayColors.sage,
        _ => LullabayColors.sage,
      };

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
          isPregnancy: isPregnancy,
        );

        if (query.isNotEmpty && !_normalize(article.searchText).contains(query)) {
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

  bool get _hasActiveFilters =>
      _query.trim().isNotEmpty ||
      _selectedModuleId != null ||
      _stageFilter != _KnowledgeStageFilter.all ||
      _collectionFilter != _KnowledgeCollectionFilter.all ||
      _shortReadsOnly;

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
    required this.isPregnancy,
  });

  ArticleReference get reference =>
      ArticleReference(moduleId: moduleId, stageIndex: stageIndex);

  String get searchText => [
        moduleTitle,
        moduleDescription,
        title,
        scope,
        content,
        tips.join(' '),
      ].join(' ');

  int get estimatedReadMinutes {
    final text = [content, tips.join(' ')].join(' ').trim();
    final words = text
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .length;
    return (words / 200).ceil().clamp(1, 99).toInt();
  }

  String get excerpt {
    final text = content.trim();
    if (text.length <= 180) return text;
    return '${text.substring(0, 177).trimRight()}…';
  }
}

class _KnowledgeCategoryCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color tint;
  final bool selected;
  final VoidCallback onTap;

  const _KnowledgeCategoryCard({
    required this.title,
    required this.icon,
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
        color: LullabayColors.cream,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: selected ? tint.withOpacity(0.16) : LullabayColors.cream,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected ? tint : LullabayColors.sage.withOpacity(0.58),
                width: selected ? 2 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: tint.withOpacity(0.18),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 21, color: tint),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: LullabayTypography.labelSmall.copyWith(
                      color: LullabayColors.charcoal,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  selected ? Icons.check_circle : Icons.chevron_right,
                  size: 18,
                  color: selected ? tint : LullabayColors.clay,
                ),
              ],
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

  @override
  Widget build(BuildContext context) {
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
                article.title,
                style: LullabayTypography.displayLarge.copyWith(
                  fontSize: 21,
                  color: LullabayColors.charcoal,
                ),
              ),
              const SizedBox(height: 5),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      article.scope,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LullabayTypography.labelSmall.copyWith(
                        color: LullabayColors.leaf,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.schedule_outlined,
                    size: 14,
                    color: LullabayColors.clay,
                  ),
                  const SizedBox(width: 3),
                  Text(
                    'ok. ${article.estimatedReadMinutes} min',
                    style: LullabayTypography.labelSmall.copyWith(
                      fontSize: 11,
                      color: LullabayColors.charcoal.withOpacity(0.64),
                    ),
                  ),
                ],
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
        color: LullabayColors.cream,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          const Icon(Icons.search_off, color: LullabayColors.clay, size: 38),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: LullabayTypography.bodyMedium.copyWith(
              color: LullabayColors.charcoal,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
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
