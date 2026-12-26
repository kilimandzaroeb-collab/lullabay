import 'package:flutter_test/flutter_test.dart';
import 'package:lullabay/domain/models/b6_shared_task.dart';

void main() {
  group('B6TaskDraftValidator', () {
    test('requires exactly three non-empty tasks', () {
      expect(B6TaskDraftValidator.isValid(['A', 'B', 'C']), isTrue);
      expect(B6TaskDraftValidator.isValid(['A', 'B']), isFalse);
      expect(B6TaskDraftValidator.isValid(['A', '   ', 'C']), isFalse);
    });

    test('trims for validation and caps each task at 120 characters', () {
      expect(B6TaskDraftValidator.validateOne('  Przynieś wodę  '), isNull);
      expect(B6TaskDraftValidator.validateOne(List.filled(120, 'x').join()), isNull);
      expect(B6TaskDraftValidator.validateOne(List.filled(121, 'x').join()), isNotNull);
    });

    test('does not accept control characters in a task title', () {
      expect(B6TaskDraftValidator.validateOne('Pierwsza\ndruga'), isNotNull);
      expect(B6TaskDraftValidator.validateOne('Zwykły tekst'), isNull);
    });

    test('status labels are neutral and explicit', () {
      expect(B6GuestTaskStatus.pending.label, 'Do zrobienia');
      expect(B6GuestTaskStatus.completed.label, 'Zrobione');
      expect(B6GuestTaskStatus.skipped.label, 'Pominięte');
    });

    test('suggestions are neutral task text only', () {
      expect(b6TaskSuggestions, isNotEmpty);
      expect(b6TaskSuggestions.every((task) => task.length <= 120), isTrue);
      expect(b6TaskSuggestions.every((task) => !task.contains('\n')), isTrue);
    });
  });
}
