import 'package:flutter_test/flutter_test.dart';
import 'package:lullabay/data/models/time_capsule_letter.dart';

void main() {
  final createdAt = DateTime.utc(2026, 12, 12, 9);
  final readAt = DateTime.utc(2044, 12, 12, 9);

  TimeCapsuleLetter makeLetter({
    String id = 'capsule_1',
    String title = 'Do przyszłej mnie',
    String body = 'Mam nadzieję, że czytasz ten list spokojnie.',
    String? recipientLabel = 'Ja za 18 lat',
    DateTime? readDate,
    bool reminderEnabled = false,
  }) => TimeCapsuleLetter(
    id: id,
    title: title,
    body: body,
    recipientLabel: recipientLabel,
    createdAt: createdAt,
    readAt: readDate ?? readAt,
    reminderEnabled: reminderEnabled,
  );

  test(
    'serializes and restores a valid letter and local reminder preference',
    () {
      final letter = makeLetter(reminderEnabled: true);

      expect(letter.isValid, isTrue);
      expect(
        TimeCapsuleLetter.fromJson(letter.toJson()).toJson(),
        letter.toJson(),
      );
      expect(letter.copyWith(reminderEnabled: false).reminderEnabled, isFalse);
    },
  );

  test('rejects unsupported versions and unsafe identifiers', () {
    final unsupported = makeLetter().toJson()..['version'] = 2;
    expect(
      () => TimeCapsuleLetter.fromJson(unsupported),
      throwsFormatException,
    );

    final unsafe = makeLetter(id: '../letter').toJson();
    expect(() => TimeCapsuleLetter.fromJson(unsafe), throwsFormatException);
  });

  test('requires a title, body, bounded recipient label, and future date', () {
    expect(makeLetter(title: ' ').isValid, isFalse);
    expect(makeLetter(body: ' ').isValid, isFalse);
    expect(makeLetter(recipientLabel: 'x' * 101).isValid, isFalse);
    expect(makeLetter(readDate: createdAt).isValid, isFalse);
  });
}
