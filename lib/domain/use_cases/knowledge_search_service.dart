import '../../data/models/content_library.dart';
import '../../data/models/module_model.dart';
import '../../data/sources/module_json_loader.dart';

/// Dopasowanie pytania do artykułu z lokalnego katalogu.
class KnowledgeSearchResult {
  final ArticleReference reference;
  final String moduleTitle;
  final String stageTitle;
  final String scope;
  final String excerpt;
  final int relevance;

  const KnowledgeSearchResult({
    required this.reference,
    required this.moduleTitle,
    required this.stageTitle,
    required this.scope,
    required this.excerpt,
    required this.relevance,
  });
}

/// Wyszukiwanie leksykalne po materiałach lokalnych — bez generowania porad.
class KnowledgeSearchService {
  static const _stopWords = <String>{
    'a',
    'ale',
    'czy',
    'dlaczego',
    'do',
    'dla',
    'gdzie',
    'i',
    'jak',
    'jaki',
    'jaka',
    'jakie',
    'jest',
    'kiedy',
    'na',
    'nie',
    'o',
    'oraz',
    'moze',
    'mozna',
    'sa',
    'sie',
    'to',
    'w',
    'we',
    'z',
    'za',
    'ze',
  };

  /// Zmieniaj wersję przy każdej modyfikacji kuratorowanych aliasów.
  static const int colloquialSynonymsVersion = 2;

  /// Lokalny, jawnie kuratorowany słownik potocznych haseł. Klucze i wpisy
  /// są normalizowane przed dopasowaniem; to mapowanie wyszukiwania, nie
  /// interpretacja objawów ani porada zdrowotna.
  static const _colloquialSynonyms = <String, List<String>>{
    // Dziecko i bliskie, potoczne określenia.
    'bobo': ['dziecko', 'niemowle'],
    'bobas': ['dziecko', 'niemowle'],
    'brzdac': ['dziecko', 'niemowle'],
    'dzidzia': ['dziecko', 'niemowle'],
    'dzidzius': ['dziecko', 'niemowle'],
    'maluch': ['dziecko', 'niemowle'],
    'malucha': ['dziecko', 'niemowle'],
    'maluszek': ['dziecko', 'niemowle'],
    'niunio': ['dziecko', 'niemowle'],
    'niunius': ['dziecko', 'niemowle'],
    'szkrab': ['dziecko', 'niemowle'],

    // Karmienie piersią, butelką i żywienie uzupełniające.
    'butla': ['butelka', 'karmienie', 'zywienie'],
    'butelka': ['karmienie', 'zywienie'],
    'butelki': ['karmienie', 'zywienie'],
    'cyc': ['piers', 'karmienie piersia', 'laktacja'],
    'cyca': ['piers', 'karmienie piersia', 'laktacja'],
    'cyckiem': ['piers', 'karmienie piersia', 'laktacja'],
    'cycus': ['piers', 'karmienie piersia', 'laktacja'],
    'mieszanka': ['mleko modyfikowane', 'karmienie', 'zywienie'],
    'mieszane': ['karmienie', 'zywienie'],
    'mleko': ['karmienie', 'zywienie'],
    'mleka': ['karmienie', 'zywienie'],
    'mlekiem': ['karmienie', 'zywienie'],
    'mleku': ['karmienie', 'zywienie'],
    'modyfikowane': ['mleko', 'karmienie', 'zywienie'],
    'papka': ['zywienie', 'rozszerzanie diety'],
    'papki': ['zywienie', 'rozszerzanie diety'],
    'obiadek': ['zywienie', 'rozszerzanie diety'],
    'obiadki': ['zywienie', 'rozszerzanie diety'],

    // Sen i zasypianie.
    'drzemka': ['sen', 'odpoczynek'],
    'drzemki': ['sen', 'odpoczynek'],
    'kimanie': ['sen', 'odpoczynek'],
    'kimanko': ['sen', 'odpoczynek'],
    'lulu': ['sen', 'zasypianie', 'rytual snu'],
    'spac': ['sen', 'zasypianie'],
    'spanko': ['sen', 'odpoczynek', 'rytual snu'],
    'spanie': ['sen', 'odpoczynek'],
    'spi': ['sen', 'zasypianie'],
    'zasypianie': ['sen', 'rytual snu'],
    'zasypia': ['sen', 'zasypianie'],
    'usypianie': ['sen', 'zasypianie', 'rytual snu'],
    'utulanie': ['sen', 'uspokojenie', 'rytual snu'],
    'lulanie': ['sen', 'uspokojenie', 'rytual snu'],

    // Zabawa i rozwój.
    'bawienie': ['zabawa', 'rozwoj'],
    'figle': ['zabawa', 'rozwoj'],
    'klocuszki': ['zabawa', 'rozwoj'],
    'klocki': ['zabawa', 'rozwoj'],
    'pobawic': ['zabawa', 'rozwoj'],
    'zabawa': ['zabawa', 'rozwoj'],
    'zabawka': ['zabawa', 'rozwoj'],
    'zabawki': ['zabawa', 'rozwoj'],
  };

  static List<KnowledgeSearchResult> search(
    String query,
    Map<String, ModuleContent> modules, {
    int limit = 8,
  }) {
    if (limit <= 0) return const [];
    final normalizedQuery = _normalize(query.trim());
    if (normalizedQuery.isEmpty) return const [];

    final queryWords = _words(normalizedQuery);
    final queryPhrase = queryWords.join(' ');
    final queryTerms = queryWords
        .where((term) => term.length > 1 && !_stopWords.contains(term))
        .toSet();
    if (queryTerms.isEmpty) return const [];

    final expandedQueryTerms = <String>{...queryTerms};
    for (final word in queryTerms) {
      for (final synonym in _synonymsFor(word)) {
        expandedQueryTerms.addAll(
          _words(_normalize(synonym)).where(
            (term) => term.length > 1 && !_stopWords.contains(term),
          ),
        );
      }
    }

    final results = <KnowledgeSearchResult>[];
    for (final entry in modules.entries) {
      final module = entry.value;
      final catalogModule = _moduleForId(entry.key);
      final moduleTitle = module.title.trim().isEmpty
          ? catalogModule?.title ?? entry.key
          : module.title;
      final normalizedModuleTitle = _normalize(moduleTitle);
      final moduleTitleWords = _words(normalizedModuleTitle).toSet();
      final descriptionWords = _words(_normalize(
        '${module.description} ${catalogModule?.description ?? ''}',
      )).toSet();

      for (var stageIndex = 0; stageIndex < module.stages.length; stageIndex++) {
        final stage = module.stages[stageIndex];
        final normalizedStageTitle = _normalize(stage.title);
        final stageTitleWords = _words(normalizedStageTitle).toSet();
        final scopeWords = _words(_normalize(_scope(stage))).toSet();
        final contentWords = _words(_normalize(stage.content)).toSet();
        final tipWords = _words(_normalize(stage.tips.join(' '))).toSet();
        var relevance = 0;
        var matchedTerms = 0;

        for (final term in expandedQueryTerms) {
          var termScore = 0;
          if (_containsTerm(stageTitleWords, term)) termScore += 5;
          if (_containsTerm(moduleTitleWords, term)) termScore += 3;
          if (_containsTerm(tipWords, term)) termScore += 2;
          if (_containsTerm(descriptionWords, term)) termScore += 1;
          if (_containsTerm(contentWords, term)) termScore += 1;
          if (_containsTerm(scopeWords, term)) termScore += 1;
          if (termScore > 0) {
            matchedTerms++;
            relevance += termScore;
          }
        }

        if (matchedTerms == 0) continue;
        if (normalizedStageTitle.contains(queryPhrase)) relevance += 4;
        final excerptSource = stage.content.trim().isNotEmpty
            ? stage.content
            : stage.tips.join(' ');
        results.add(KnowledgeSearchResult(
          reference: ArticleReference(
            moduleId: module.moduleId.isEmpty ? entry.key : module.moduleId,
            stageIndex: stageIndex,
          ),
          moduleTitle: moduleTitle,
          stageTitle: stage.title,
          scope: _scope(stage),
          excerpt: _excerpt(excerptSource),
          relevance: relevance,
        ));
      }
    }

    results.sort((left, right) {
      final byRelevance = right.relevance.compareTo(left.relevance);
      if (byRelevance != 0) return byRelevance;
      final byModule = left.moduleTitle.compareTo(right.moduleTitle);
      if (byModule != 0) return byModule;
      return left.stageTitle.compareTo(right.stageTitle);
    });
    return results.take(limit).toList(growable: false);
  }

  static List<String> _synonymsFor(String queryWord) {
    final exactMatch = _colloquialSynonyms[queryWord];
    if (exactMatch != null) return exactMatch;

    // Tolerate only one typo in longer alias words, and expand only when the
    // correction points to exactly one curated alias. Short/ambiguous words
    // are left untouched to avoid surprising broad matches.
    if (queryWord.length < 5) return const [];
    final candidates = _colloquialSynonyms.keys
        .where((alias) => _isWithinOneEdit(queryWord, alias))
        .toList(growable: false);
    if (candidates.length != 1) return const [];
    return _colloquialSynonyms[candidates.single] ?? const [];
  }

  static bool _isWithinOneEdit(String left, String right) {
    if ((left.length - right.length).abs() > 1) return false;

    var leftIndex = 0;
    var rightIndex = 0;
    var edits = 0;
    while (leftIndex < left.length && rightIndex < right.length) {
      if (left[leftIndex] == right[rightIndex]) {
        leftIndex++;
        rightIndex++;
        continue;
      }
      edits++;
      if (edits > 1) return false;
      if (left.length > right.length) {
        leftIndex++;
      } else if (right.length > left.length) {
        rightIndex++;
      } else {
        leftIndex++;
        rightIndex++;
      }
    }
    if (leftIndex < left.length || rightIndex < right.length) edits++;
    return edits <= 1;
  }

  static Module? _moduleForId(String id) {
    for (final module in mvpModules) {
      if (module.id == id) return module;
    }
    return null;
  }

  static String _scope(ModuleStageContent stage) {
    if (stage.weekRange != null) {
      return 'Ciąża • tygodnie ${stage.weekRange!.replaceAll('-', '–')}';
    }
    if (stage.ageRange != null) return 'Dziecko • ${stage.ageRange}';
    return 'Zakres materiału niepodany';
  }

  static String _excerpt(String value) {
    final compact = value.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (compact.length <= 190) return compact;
    return '${compact.substring(0, 187).trimRight()}…';
  }

  static List<String> _words(String value) => value
      .split(RegExp(r'[^a-z0-9]+'))
      .where((word) => word.isNotEmpty)
      .toList(growable: false);

  static bool _containsTerm(Set<String> words, String term) {
    if (words.contains(term)) return true;
    if (term.length < 5) return false;

    final prefixLength = term.length >= 8 ? term.length - 2 : term.length - 1;
    final prefix = term.substring(0, prefixLength);
    return words.any((word) => word.startsWith(prefix));
  }

  static String _normalize(String value) => value
      .toLowerCase()
      .replaceAll('ą', 'a')
      .replaceAll('ć', 'c')
      .replaceAll('ę', 'e')
      .replaceAll('ł', 'l')
      .replaceAll('ń', 'n')
      .replaceAll('ó', 'o')
      .replaceAll('ś', 's')
      .replaceAll('ż', 'z')
      .replaceAll('ź', 'z')
      .replaceAll(RegExp(r'[\u0300-\u036f]'), '');
}
