import 'package:flutter_test/flutter_test.dart';
import 'package:lullabay/data/sources/module_json_loader.dart';

void main() {
  group('ModuleContent.fromJson', () {
    test('odczytuje dodatkowe sekcje etapowe i źródła konkretnego etapu', () {
      final module = ModuleContent.fromJson(
        {
          'moduleId': 'pregnancy',
          'title': 'Ciąża',
          'description': 'Opis modułu',
          'references': [
            {'book': 'Książka ogólna', 'author': 'Autorka'},
          ],
          'stages': [
            {
              'weekRange': '1-12',
              'title': 'Pierwszy trymestr',
              'content': 'Opis bazowy',
              'bodyChanges': ['Nudności i zmęczenie.'],
              'curiosities': ['Rozwija się łożysko.'],
              'references': ['Książka etapowa'],
              'tips': ['Przykładowa wskazówka.'],
            },
          ],
        },
        fallbackModuleId: 'fallback',
      );

      expect(module.moduleId, 'pregnancy');
      expect(module.firstReference, 'Książka ogólna');
      expect(module.stages, hasLength(1));
      expect(module.stages.single.bodyChanges, ['Nudności i zmęczenie.']);
      expect(module.stages.single.curiosities, ['Rozwija się łożysko.']);
      expect(module.stages.single.referenceBooks, ['Książka etapowa']);
      expect(module.stages.single.tips, ['Przykładowa wskazówka.']);
    });

    test('starsze pliki bez nowych pól pozostają zgodne', () {
      final module = ModuleContent.fromJson(
        {
          'title': 'Starszy moduł',
          'references': ['Książka A'],
          'stages': [
            {
              'ageRange': '0-3 miesiące',
              'title': 'Etap',
              'content': 'Treść',
              'tips': ['Wskazówka'],
            },
          ],
        },
        fallbackModuleId: 'legacy',
      );

      expect(module.moduleId, 'legacy');
      expect(module.referenceBooks, ['Książka A']);
      expect(module.stages.single.bodyChanges, isEmpty);
      expect(module.stages.single.curiosities, isEmpty);
      expect(module.stages.single.referenceBooks, isEmpty);
      expect(module.stages.single.content, 'Treść');
      expect(module.stages.single.tips, ['Wskazówka']);
    });

    test('pomija puste wartości oraz niepoprawne elementy list', () {
      final module = ModuleContent.fromJson(
        {
          'references': [
            {'book': '  Książka  '},
            {'book': ''},
            5,
          ],
          'stages': [
            {
              'title': 'Etap',
              'content': '',
              'bodyChanges': [' Zmiana ', '', null],
              'curiosities': 'nie lista',
              'tips': [],
            },
          ],
        },
        fallbackModuleId: 'module',
      );

      expect(module.referenceBooks, ['Książka']);
      expect(module.stages.single.bodyChanges, ['Zmiana']);
      expect(module.stages.single.curiosities, isEmpty);
    });
  });
}
