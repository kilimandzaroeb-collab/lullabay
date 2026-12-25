import 'package:flutter_test/flutter_test.dart';
import 'package:lullabay/data/models/user_profile.dart';
import 'package:lullabay/data/sources/module_json_loader.dart';
import 'package:lullabay/domain/use_cases/daily_suggestion_service.dart';

ModuleContent _pregnancyModule() => const ModuleContent(
      moduleId: 'pregnancy',
      title: 'Ciąża',
      description: '',
      referenceBooks: ['Źródło ciąża'],
      stages: [
        ModuleStageContent(
          weekRange: '1-12',
          title: 'Pierwszy trymestr',
          content: '',
          tips: ['Wskazówka A'],
        ),
        ModuleStageContent(
          weekRange: '13-27',
          title: 'Drugi trymestr',
          content: '',
          referenceBooks: ['Źródło drugiego trymestru'],
          tips: ['Wskazówka B', 'Wskazówka C'],
        ),
        ModuleStageContent(
          weekRange: '28-40',
          title: 'Trzeci trymestr',
          content: '',
          tips: ['Wskazówka D'],
        ),
      ],
    );

ModuleContent _sleepModule() => const ModuleContent(
      moduleId: 'sleep',
      title: 'Sen',
      description: '',
      referenceBooks: ['Źródło sen'],
      stages: [
        ModuleStageContent(
          ageRange: '0-3 miesiące',
          title: 'Pierwsze tygodnie',
          content: '',
          tips: ['Wskazówka dla noworodka'],
        ),
        ModuleStageContent(
          ageRange: '3-6 miesięcy',
          title: 'Ustalenie rytmu',
          content: '',
          tips: ['Wskazówka dla niemowlęcia'],
        ),
      ],
    );

ModuleContent _parentingModule() => const ModuleContent(
      moduleId: 'parenting',
      title: 'Rodzicielstwo',
      description: '',
      referenceBooks: ['Materiały o rodzicielstwie'],
      stages: [
        ModuleStageContent(
          ageRange: '0-3 miesiące',
          title: 'Wsparcie rodzica',
          content: '',
          tips: ['Rozmawiajcie o oczekiwaniach.'],
        ),
      ],
    );

void main() {
  group('DailySuggestionService', () {
    final asOf = DateTime(2026, 12, 12);

    test('dobiera materiał do tygodnia ciąży i wybranego zainteresowania', () {
      final profile = UserProfile(
        status: ProfileStatus.pregnancy,
        role: ProfileRole.pregnantPerson,
        dueDate: asOf.add(const Duration(days: 182)),
        interests: const ['Przygotowanie do porodu'],
        updatedAt: asOf,
      );

      final suggestion = DailySuggestionService.forProfile(
        profile: profile,
        modules: {'pregnancy': _pregnancyModule()},
        date: asOf,
      );

      expect(suggestion, isNotNull);
      expect(suggestion!.article.moduleId, 'pregnancy');
      expect(suggestion.article.stageIndex, 1);
      expect(suggestion.scope, contains('13–27'));
      expect(suggestion.reason, contains('Przygotowanie do porodu'));
      expect(suggestion.source, 'Źródło drugiego trymestru');
    });

    test('wiedza ogólna pokazuje tylko wybrany temat bez sugerowania wieku', () {
      final profile = UserProfile(
        status: ProfileStatus.knowledge,
        interests: const ['Sen dziecka'],
        updatedAt: asOf,
      );

      final suggestion = DailySuggestionService.forProfile(
        profile: profile,
        modules: {'sleep': _sleepModule()},
        date: asOf,
      );

      expect(suggestion, isNotNull);
      expect(suggestion!.article.moduleId, 'sleep');
      expect(suggestion.scope, 'Katalog Wiedza • swobodne odkrywanie');
      expect(suggestion.scope, isNot(contains('miesięcy')));
      expect(suggestion.reason, contains('Sen dziecka'));
    });

    test('bez zainteresowań tryb wiedzy ogólnej nie zakłada etapu', () {
      final profile = UserProfile(
        status: ProfileStatus.knowledge,
        updatedAt: asOf,
      );

      final suggestion = DailySuggestionService.forProfile(
        profile: profile,
        modules: {
          'sleep': _sleepModule(),
          'pregnancy': _pregnancyModule(),
        },
        date: asOf,
      );

      expect(suggestion, isNotNull);
      expect(suggestion!.scope, 'Katalog Wiedza • swobodne odkrywanie');
      expect(suggestion.reason, contains('swobodnego odkrywania'));
      expect(suggestion.scope, isNot(contains('tygodnie')));
      expect(suggestion.scope, isNot(contains('miesięcy')));
    });

    test('tryb wstrzymania nie dobiera automatycznej karty', () {
      final profile = UserProfile(
        status: ProfileStatus.paused,
        dueDate: asOf.add(const Duration(days: 90)),
        interests: const ['Przygotowanie do porodu', 'Sen dziecka'],
        updatedAt: asOf,
      );

      final suggestion = DailySuggestionService.forProfile(
        profile: profile,
        modules: {
          'pregnancy': _pregnancyModule(),
          'sleep': _sleepModule(),
        },
        date: asOf,
      );

      expect(suggestion, isNull);
    });

    test('mężczyzna w ciąży może poznać treść rodzicielską z wyprzedzeniem', () {
      final profile = UserProfile(
        status: ProfileStatus.pregnancy,
        gender: ProfileGender.man,
        role: ProfileRole.partner,
        dueDate: asOf.add(const Duration(days: 182)),
        updatedAt: asOf,
      );

      final suggestion = DailySuggestionService.forProfile(
        profile: profile,
        modules: {'parenting': _parentingModule()},
        date: asOf,
      );

      expect(suggestion, isNotNull);
      expect(suggestion!.article.moduleId, 'parenting');
      expect(suggestion.scope, contains('do poznania z wyprzedzeniem'));
      expect(suggestion.text, 'Rozmawiajcie o oczekiwaniach.');
    });

    test('dobiera moduł zainteresowania i etap wieku dziecka', () {
      final profile = UserProfile(
        status: ProfileStatus.baby,
        role: ProfileRole.father,
        birthDate: asOf.subtract(const Duration(days: 120)),
        interests: const ['Sen dziecka'],
        updatedAt: asOf,
      );

      final suggestion = DailySuggestionService.forProfile(
        profile: profile,
        modules: {'sleep': _sleepModule()},
        date: asOf,
      );

      expect(suggestion, isNotNull);
      expect(suggestion!.article.moduleId, 'sleep');
      expect(suggestion.article.stageIndex, 1);
      expect(suggestion.text, 'Wskazówka dla niemowlęcia');
      expect(suggestion.reason, contains('Sen dziecka'));
    });

    test('temat wybrany w ciąży jest jasno oznaczony jako materiał na później', () {
      final profile = UserProfile(
        status: ProfileStatus.pregnancy,
        role: ProfileRole.partner,
        dueDate: asOf.add(const Duration(days: 140)),
        interests: const ['Sen dziecka'],
        updatedAt: asOf,
      );

      final sleepSuggestion = DailySuggestionService.forProfile(
        profile: profile,
        modules: {'sleep': _sleepModule()},
        date: DateTime(2026, 12, 13),
      );
      expect(sleepSuggestion, isNotNull);
      expect(sleepSuggestion!.scope, contains('z wyprzedzeniem'));
      expect(sleepSuggestion.reason, contains('materiał można poznać'));
    });

    test('nie proponuje materiału z wyciszonego tematu', () {
      final profile = UserProfile(
        status: ProfileStatus.baby,
        birthDate: asOf.subtract(const Duration(days: 60)),
        interests: const ['Sen dziecka'],
        updatedAt: asOf,
      );

      final suggestion = DailySuggestionService.forProfile(
        profile: profile,
        modules: {'sleep': _sleepModule()},
        date: asOf,
        mutedTopicIds: const {'sleep'},
      );

      expect(suggestion, isNull);
    });
  });
}
