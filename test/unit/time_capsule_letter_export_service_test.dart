import 'package:flutter_test/flutter_test.dart';
import 'package:lullabay/data/models/time_capsule_letter.dart';
import 'package:lullabay/data/services/time_capsule_letter_export_service.dart';

void main() {
  test(
    'export text includes the selected content and no hidden delivery claim',
    () {
      final letter = TimeCapsuleLetter(
        id: 'letter_1',
        title: 'Do mnie',
        body: 'Pamiętaj o odpoczynku.',
        recipientLabel: 'Ja za rok',
        createdAt: DateTime(2026, 12, 12),
        readAt: DateTime(2027, 12, 12, 9),
      );

      final exported = TimeCapsuleLetterExportService.buildText(letter);

      expect(exported, contains('Do mnie'));
      expect(exported, contains('Dla: Ja za rok'));
      expect(exported, contains('Pamiętaj o odpoczynku.'));
      expect(exported, isNot(contains('zostanie doręczony')));
    },
  );
}
