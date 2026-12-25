import 'package:flutter_test/flutter_test.dart';
import 'package:lullabay/data/sources/module_json_loader.dart';
import 'package:lullabay/domain/use_cases/knowledge_search_service.dart';

void main() {
  const nutrition = ModuleContent(
    moduleId: 'nutrition',
    title: 'Żywienie',
    description: 'Karmienie piersią i żywienie dziecka.',
    referenceBooks: [],
    stages: [
      ModuleStageContent(
        ageRange: '0-3 miesiące',
        title: 'Karmienie piersią',
        content: 'Dziecko może być karmione na żądanie.',
        tips: ['Upewnij się, że dziecko dobrze chwyta pierś.'],
      ),
      ModuleStageContent(
        ageRange: '6-12 miesięcy',
        title: 'Rozszerzanie diety',
        content: 'Wprowadzaj nowe składniki pojedynczo.',
        tips: ['Obserwuj reakcje dziecka.'],
      ),
    ],
  );

  const sleep = ModuleContent(
    moduleId: 'sleep',
    title: 'Sen',
    description: 'Rytm snu i odpoczynek dziecka.',
    referenceBooks: [],
    stages: [
      ModuleStageContent(
        ageRange: '0-3 miesiące',
        title: 'Rytuały przed snem',
        content: 'Spokojne powtarzalne czynności mogą poprzedzać sen.',
        tips: ['Wprowadź rytuał przed snem.'],
      ),
    ],
  );

  test('wyszukuje pytanie w lokalnych materiałach i dopasowuje polskie formy', () {
    final results = KnowledgeSearchService.search(
      'Jak karmić piersią?',
      {'nutrition': nutrition, 'sleep': sleep},
      limit: 1,
    );

    expect(results, hasLength(1));
    expect(results.single.reference.moduleId, 'nutrition');
    expect(results.single.stageTitle, 'Karmienie piersią');
    expect(results.single.scope, 'Dziecko • 0-3 miesiące');
    expect(results.single.excerpt, contains('na żądanie'));
  });

  test('ignoruje słowa pytające, ale szuka po temacie', () {
    final results = KnowledgeSearchService.search(
      'Czy sen dziecka jest ważny?',
      {'nutrition': nutrition, 'sleep': sleep},
    );

    expect(results, isNotEmpty);
    expect(results.first.reference.moduleId, 'sleep');
    expect(results.first.stageTitle, 'Rytuały przed snem');
  });

  test('dopasowuje potoczne określenia dziecka i karmienia', () {
    final babyResults = KnowledgeSearchService.search(
      'bobo',
      {'nutrition': nutrition, 'sleep': sleep},
    );
    final feedingResults = KnowledgeSearchService.search(
      'butla',
      {'nutrition': nutrition, 'sleep': sleep},
    );

    expect(babyResults, isNotEmpty);
    expect(feedingResults, isNotEmpty);
    expect(feedingResults.first.reference.moduleId, 'nutrition');
  });

  test('dopasowuje potoczne określenia snu', () {
    final results = KnowledgeSearchService.search(
      'spanko',
      {'nutrition': nutrition, 'sleep': sleep},
    );

    expect(results, isNotEmpty);
    expect(results.first.reference.moduleId, 'sleep');
  });

  test('koryguje pojedynczą literówkę w jednoznacznym aliasie', () {
    final results = KnowledgeSearchService.search(
      'spank',
      {'nutrition': nutrition, 'sleep': sleep},
    );

    expect(KnowledgeSearchService.colloquialSynonymsVersion, 1);
    expect(results, isNotEmpty);
    expect(results.first.reference.moduleId, 'sleep');
  });

  test('nie rozwija literówki, która pasuje do wielu aliasów', () {
    const play = ModuleContent(
      moduleId: 'play-demo',
      title: 'Zabawa',
      description: 'Materiały edukacyjne.',
      referenceBooks: [],
      stages: [
        ModuleStageContent(
          ageRange: '0-3 miesiące',
          title: 'Zabawa i rozwój',
          content: 'Propozycje zabaw.',
          tips: [],
        ),
      ],
    );

    expect(KnowledgeSearchService.search('zabawke', {'play-demo': play}), isEmpty);
  });

  test('puste i niedopasowane pytania nie zwracają odpowiedzi', () {
    expect(KnowledgeSearchService.search('   ', {'sleep': sleep}), isEmpty);
    expect(
      KnowledgeSearchService.search('samochód i pogoda', {'sleep': sleep}),
      isEmpty,
    );
  });

  test('ogranicza liczbę wyników', () {
    final results = KnowledgeSearchService.search(
      'dziecko',
      {'nutrition': nutrition, 'sleep': sleep},
      limit: 1,
    );

    expect(results, hasLength(1));
  });
}
