import 'package:flutter_test/flutter_test.dart';
import 'package:lullabay/data/models/user_profile.dart';
import 'package:lullabay/data/sources/module_json_loader.dart';
import 'package:lullabay/domain/use_cases/recommendation_service.dart';

ModuleContent _pregnancyContent() {
  return const ModuleContent(
    moduleId: 'pregnancy',
    title: 'Ciąża',
    description: '',
    referenceBooks: ['Ciąża dla bystrzaków'],
    stages: [
      ModuleStageContent(
        weekRange: '1-12',
        title: 'Pierwszy trymestr',
        content: '',
        tips: ['Tip A', 'Tip B'],
      ),
      ModuleStageContent(
        weekRange: '13-27',
        title: 'Drugi trymestr',
        content: '',
        tips: ['Tip C', 'Tip D'],
      ),
      ModuleStageContent(
        weekRange: '28-40',
        title: 'Trzeci trymestr',
        content: '',
        tips: ['Tip E', 'Tip F'],
      ),
    ],
  );
}

ModuleContent _developmentContent() {
  return const ModuleContent(
    moduleId: 'development',
    title: 'Rozwój',
    description: '',
    referenceBooks: ['The Whole-Brain Child'],
    stages: [
      ModuleStageContent(
        ageRange: '0-3 miesiące',
        title: 'Pierwsze reakcje',
        content: '',
        tips: ['Tip G', 'Tip H'],
      ),
      ModuleStageContent(
        ageRange: '3-6 miesięcy',
        title: 'Odkrywanie świata',
        content: '',
        tips: ['Tip I', 'Tip J'],
      ),
    ],
  );
}

ModuleContent _sleepContent() {
  return const ModuleContent(
    moduleId: 'sleep',
    title: 'Sen',
    description: '',
    referenceBooks: ['Precious Little Sleep'],
    stages: [
      ModuleStageContent(
        ageRange: '0-3 miesiące',
        title: 'Noworodek',
        content: '',
        tips: ['Tip K'],
      ),
    ],
  );
}

ModuleContent _parentingContent() {
  return const ModuleContent(
    moduleId: 'parenting',
    title: 'Rodzicielstwo',
    description: '',
    referenceBooks: ['Materiały o rodzicielstwie'],
    stages: [
      ModuleStageContent(
        ageRange: '0-3 miesiące',
        title: 'Wsparcie rodzica',
        content: 'Komunikacja i wspólny podział obowiązków.',
        tips: ['Rozmawiajcie o oczekiwaniach.'],
      ),
    ],
  );
}

void main() {
  group('RecommendationService', () {
    test('ciąża: rekomendacje z etapu zgodnego z tygodniem', () {
      // Termin za 90 dni → 27. tydzień → drugi trymestr (13-27).
      final profile = UserProfile(
        status: ProfileStatus.pregnancy,
        dueDate: DateTime.now().add(const Duration(days: 90)),
        updatedAt: DateTime.now(),
      );
      final modules = {'pregnancy': _pregnancyContent()};

      final recs = RecommendationService.forProfile(profile, modules);

      expect(recs.length, 2);
      expect(recs[0].text, 'Tip C');
      expect(recs[1].text, 'Tip D');
      expect(recs[0].source, 'Ciąża dla bystrzaków');
      expect(recs[0].reason, contains('tydzień'));
      expect(recs[0].moduleId, 'pregnancy');
    });

    test('mężczyzna w etapie ciąży dostaje też materiał o rodzicielstwie', () {
      final profile = UserProfile(
        status: ProfileStatus.pregnancy,
        gender: ProfileGender.man,
        role: ProfileRole.partner,
        dueDate: DateTime.now().add(const Duration(days: 90)),
        updatedAt: DateTime.now(),
      );

      final recs = RecommendationService.forProfile(profile, {
        'pregnancy': _pregnancyContent(),
        'parenting': _parentingContent(),
      });

      expect(recs, hasLength(3));
      expect(recs.last.moduleId, 'parenting');
      expect(recs.last.text, 'Rozmawiajcie o oczekiwaniach.');
      expect(recs.last.reason, contains('perspektywy'));
    });

    test('dziecko: rekomendacje z etapu zgodnego z wiekiem', () {
      // 60 dni temu → 2 pełne miesiące → etap 0-3 miesiące.
      final profile = UserProfile(
        status: ProfileStatus.baby,
        birthDate: DateTime.now().subtract(const Duration(days: 60)),
        updatedAt: DateTime.now(),
      );
      final modules = {'development': _developmentContent()};

      final recs = RecommendationService.forProfile(profile, modules);

      expect(recs.length, 2);
      expect(recs[0].text, 'Tip G');
      expect(recs[0].reason, contains('miesiąc'));
    });

    test('wiek ponad dostępny zakres nie dostaje starej rekomendacji etapowej',
        () {
      final profile = UserProfile(
        status: ProfileStatus.baby,
        birthDate: DateTime.now().subtract(const Duration(days: 15 * 30)),
        interests: const ['Rozwój dziecka'],
        updatedAt: DateTime.now(),
      );

      expect(
        RecommendationService.forProfile(profile, {
          'development': _developmentContent(),
        }),
        isEmpty,
      );
    });

    test('zainteresowania uzupełniają rekomendacje do limitu 3', () {
      final profile = UserProfile(
        status: ProfileStatus.pregnancy,
        dueDate: DateTime.now().add(const Duration(days: 90)),
        interests: const ['Sen dziecka'],
        updatedAt: DateTime.now(),
      );
      final modules = {
        'pregnancy': _pregnancyContent(),
        'sleep': _sleepContent(),
      };

      final recs = RecommendationService.forProfile(profile, modules);

      expect(recs.length, 3);
      expect(recs[2].text, 'Tip K');
      expect(recs[2].reason, contains('Sen dziecka'));
      expect(recs[2].moduleId, 'sleep');
    });

    test('planowanie: rekomendacje z pierwszego etapu ciąży', () {
      final profile = UserProfile(
        status: ProfileStatus.planning,
        updatedAt: DateTime.now(),
      );
      final modules = {'pregnancy': _pregnancyContent()};

      final recs = RecommendationService.forProfile(profile, modules);

      expect(recs.length, 2);
      expect(recs[0].text, 'Tip A');
      expect(recs[0].reason, contains('planowanie'));
    });

    test('wiedza ogólna: rekomendacje wynikają z wybranych zainteresowań', () {
      final profile = UserProfile(
        status: ProfileStatus.knowledge,
        interests: const ['Sen dziecka'],
        updatedAt: DateTime.now(),
      );

      final recs = RecommendationService.forProfile(profile, {
        'sleep': _sleepContent(),
      });

      expect(recs, hasLength(1));
      expect(recs.single.text, 'Tip K');
      expect(recs.single.reason, contains('Sen dziecka'));
      expect(recs.single.moduleId, 'sleep');
    });

    test('wiedza ogólna bez zainteresowań dostaje ogólne treści katalogu', () {
      final profile = UserProfile(
        status: ProfileStatus.knowledge,
        updatedAt: DateTime.now(),
      );

      final recs = RecommendationService.forProfile(profile, {
        'pregnancy': _pregnancyContent(),
        'development': _developmentContent(),
      });

      expect(recs, hasLength(2));
      expect(recs.map((item) => item.moduleId), ['pregnancy', 'development']);
      expect(
        recs.every((item) => item.reason.contains('katalogu Wiedza')),
        isTrue,
      );
      expect(recs.every((item) => !item.reason.contains('tygodnia')), isTrue);
      expect(recs.every((item) => !item.reason.contains('wieku')), isTrue);
    });

    test('tryb wstrzymania nie podsuwa automatycznych rekomendacji', () {
      final profile = UserProfile(
        status: ProfileStatus.paused,
        dueDate: DateTime.now().add(const Duration(days: 90)),
        interests: const ['Przygotowanie do porodu', 'Sen dziecka'],
        updatedAt: DateTime.now(),
      );

      final recs = RecommendationService.forProfile(profile, {
        'pregnancy': _pregnancyContent(),
        'sleep': _sleepContent(),
      });

      expect(recs, isEmpty);
    });

    test('brak modułów → pusta lista (bez wywalania)', () {
      final profile = UserProfile(
        status: ProfileStatus.pregnancy,
        dueDate: DateTime.now().add(const Duration(days: 90)),
        updatedAt: DateTime.now(),
      );

      expect(RecommendationService.forProfile(profile, {}), isEmpty);
    });
  });

  group('stageForWeek / stageForAgeMonths', () {
    test('stageForWeek wybiera zakres tygodni', () {
      final content = _pregnancyContent();
      expect(RecommendationService.stageForWeek(content, 5)?.title,
          'Pierwszy trymestr');
      expect(RecommendationService.stageForWeek(content, 20)?.title,
          'Drugi trymestr');
      expect(RecommendationService.stageForWeek(content, 35)?.title,
          'Trzeci trymestr');
      // Poza zakresem → ostatni etap.
      expect(RecommendationService.stageForWeek(content, 45)?.title,
          'Trzeci trymestr');
    });

    test('stageForAgeMonths wybiera zakres i nie zgaduje poza biblioteką', () {
      final content = _developmentContent();
      expect(RecommendationService.stageForAgeMonths(content, 1)?.title,
          'Pierwsze reakcje');
      expect(RecommendationService.stageForAgeMonths(content, 4)?.title,
          'Odkrywanie świata');
      expect(RecommendationService.stageForAgeMonths(content, 12), isNull);
      expect(RecommendationService.stageForAgeMonths(content, 15), isNull);
      expect(RecommendationService.stageForAgeMonths(content, -1), isNull);
    });
  });
}
