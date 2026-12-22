import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/illustrations.dart';
import 'package:lullabay/core/design/typography.dart';
import 'package:lullabay/core/providers/content_library_provider.dart';
import 'package:lullabay/core/providers/content_providers.dart';
import 'package:lullabay/data/models/content_library.dart';
import 'package:lullabay/data/sources/module_json_loader.dart';
import 'package:lullabay/domain/use_cases/knowledge_search_service.dart';
import 'package:lullabay/presentation/widgets/page_header.dart';
import 'package:lullabay/presentation/widgets/route_back_button.dart';

/// Proste wyszukiwanie pytań w lokalnym katalogu, bez generowania porad.
class AskScreen extends ConsumerStatefulWidget {
  const AskScreen({super.key});

  @override
  ConsumerState<AskScreen> createState() => _AskScreenState();
}

class _AskScreenState extends ConsumerState<AskScreen> {
  static const _suggestedQuestions = <String>[
    'Karmienie piersią',
    'Sen i rytuały',
    'Rozwój dziecka',
    'Przygotowanie do porodu',
  ];

  final TextEditingController _searchController = TextEditingController();
  String _draftQuery = '';
  String? _submittedQuery;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _submitQuery([String? value]) {
    final query = (value ?? _searchController.text).trim();
    if (query.isEmpty) return;
    _searchController.text = query;
    setState(() {
      _draftQuery = query;
      _submittedQuery = query;
    });
    FocusScope.of(context).unfocus();
  }

  void _selectQuestion(String question) {
    _searchController.text = question;
    _submitQuery(question);
  }

  @override
  Widget build(BuildContext context) {
    final modulesAsync = ref.watch(moduleContentsProvider);

    return Scaffold(
      backgroundColor: context.lullabayColors.sand,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: const RouteBackButton(fallbackLocation: '/wiedza'),
        title: const Text('Zapytaj'),
        backgroundColor: context.lullabayColors.sand,
        foregroundColor: context.lullabayColors.clay,
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        top: false,
        child: modulesAsync.when(
          data: (modules) => _buildContent(modules),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => _AskLoadError(
            onRetry: () => ref.invalidate(moduleContentsProvider),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(Map<String, ModuleContent> modules) {
    final results = _submittedQuery == null
        ? const <KnowledgeSearchResult>[]
        : KnowledgeSearchService.search(_submittedQuery!, modules);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LullabayPageHeader(
            eyebrow: 'Lokalny katalog wiedzy',
            title: 'Czego szukasz?',
            subtitle:
                'Wpisz pytanie lub wybierz temat. Pokażemy pasujące materiały '
                'z katalogu — bez generowania indywidualnych porad.',
            illustration: LullabayIllustrations.openBook,
            fallbackIcon: Icons.search_rounded,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            onChanged: (value) => setState(() {
              _draftQuery = value;
              if (_submittedQuery != null &&
                  value.trim() != _submittedQuery) {
                _submittedQuery = null;
              }
            }),
            onSubmitted: (value) => _submitQuery(value),
            decoration: InputDecoration(
              hintText: 'Np. jak karmić piersią?',
              prefixIcon: Icon(Icons.search, color: context.lullabayColors.clay),
              suffixIcon: IconButton(
                tooltip: 'Szukaj w katalogu',
                onPressed: _draftQuery.trim().isEmpty
                    ? null
                    : () => _submitQuery(),
                icon: const Icon(Icons.arrow_forward),
              ),
              filled: true,
              fillColor: context.lullabayColors.cream,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(
                  color: context.lullabayColors.clay.withOpacity(0.3),
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(
                  color: context.lullabayColors.clay.withOpacity(0.3),
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Popularne tematy',
            style: LullabayTypography.bodyMedium.copyWith(
              color: context.lullabayColors.charcoal,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final question in _suggestedQuestions)
                ActionChip(
                  label: Text(question),
                  onPressed: () => _selectQuestion(question),
                  backgroundColor: context.lullabayColors.cream,
                  side: BorderSide(color: context.lullabayColors.sage.withOpacity(0.7)),
                ),
            ],
          ),
          const SizedBox(height: 22),
          if (_submittedQuery == null)
            const _AskHint()
          else if (results.isEmpty)
            _NoAskResults(
              query: _submittedQuery!,
              onOpenCatalog: () => context.go('/wiedza'),
            )
          else ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Pasujące materiały',
                    style: LullabayTypography.displayLarge.copyWith(
                      fontSize: 20,
                      color: context.lullabayColors.leaf,
                    ),
                  ),
                ),
                Text(
                  '${results.length} ${_resultWord(results.length)}',
                  style: LullabayTypography.labelSmall.copyWith(
                    color: context.lullabayColors.mutedText,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            for (final result in results)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _AskResultCard(
                  result: result,
                  onTap: () => _openResult(result),
                ),
              ),
          ],
          const SizedBox(height: 12),
          const _AskDisclaimer(),
        ],
      ),
    );
  }

  Future<void> _openResult(KnowledgeSearchResult result) async {
    try {
      await ref
          .read(contentLibraryProvider.notifier)
          .recordOpened(result.reference);
    } catch (_) {
      // Historia czytania jest pomocnicza; materiał pozostaje dostępny.
    }
    if (!mounted) return;
    context.push(
      '/module/${result.reference.moduleId}?stage=${result.reference.stageIndex}',
    );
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

class _AskHint extends StatelessWidget {
  const _AskHint();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: context.lullabayColors.cream,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.lightbulb_outline, color: context.lullabayColors.leaf),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Możesz wpisać całe pytanie albo krótkie hasło. Wyniki prowadzą '
              'do pełnych materiałów w katalogu Wiedza.',
              style: LullabayTypography.bodyMedium.copyWith(
                color: context.lullabayColors.mutedText,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NoAskResults extends StatelessWidget {
  final String query;
  final VoidCallback onOpenCatalog;

  const _NoAskResults({required this.query, required this.onOpenCatalog});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.lullabayColors.cream,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.search_off, color: context.lullabayColors.clay, size: 30),
          const SizedBox(height: 10),
          Text(
            'Nie znaleźliśmy materiału dla „$query”.',
            style: LullabayTypography.bodyMedium.copyWith(
              color: context.lullabayColors.charcoal,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Spróbuj krótszego hasła lub przejdź do pełnego katalogu.',
            style: LullabayTypography.labelSmall.copyWith(
              color: context.lullabayColors.mutedText,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onOpenCatalog,
            icon: const Icon(Icons.menu_book_outlined),
            label: const Text('Otwórz katalog Wiedza'),
          ),
        ],
      ),
    );
  }
}

class _AskResultCard extends StatelessWidget {
  final KnowledgeSearchResult result;
  final VoidCallback onTap;

  const _AskResultCard({required this.result, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.lullabayColors.cream,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                result.moduleTitle.toUpperCase(),
                style: LullabayTypography.labelSmall.copyWith(
                  fontSize: 11,
                  color: context.lullabayColors.clay,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                result.stageTitle,
                style: LullabayTypography.displayLarge.copyWith(
                  fontSize: 20,
                  color: context.lullabayColors.charcoal,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                result.scope,
                style: LullabayTypography.labelSmall.copyWith(
                  color: context.lullabayColors.leaf,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (result.excerpt.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  result.excerpt,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: LullabayTypography.bodyMedium.copyWith(
                    color: context.lullabayColors.mutedText,
                    height: 1.45,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  Text(
                    'Otwórz materiał',
                    style: LullabayTypography.labelSmall.copyWith(
                      color: context.lullabayColors.clay,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.arrow_forward,
                    size: 17,
                    color: context.lullabayColors.clay,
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

class _AskDisclaimer extends StatelessWidget {
  const _AskDisclaimer();

  @override
  Widget build(BuildContext context) {
    return Text(
      'Materiały mają charakter edukacyjny i nie zastępują indywidualnych '
      'zaleceń specjalisty.',
      style: LullabayTypography.labelSmall.copyWith(
        fontSize: 12,
        color: context.lullabayColors.mutedText,
        height: 1.4,
      ),
    );
  }
}

class _AskLoadError extends StatelessWidget {
  final VoidCallback onRetry;

  const _AskLoadError({required this.onRetry});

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
            const Text('Nie udało się wczytać materiałów.'),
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
