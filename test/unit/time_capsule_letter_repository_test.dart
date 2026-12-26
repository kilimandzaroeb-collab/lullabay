import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lullabay/data/models/time_capsule_letter.dart';
import 'package:lullabay/data/repositories/time_capsule_letter_repository.dart';

void main() {
  late Directory root;
  late TimeCapsuleLetterRepository repository;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('time-capsule-test-');
    repository = TimeCapsuleLetterRepository(
      rootPathProvider: () async => root.path,
    );
  });

  tearDown(() async {
    if (await root.exists()) await root.delete(recursive: true);
  });

  TimeCapsuleLetter letter({
    String id = 'letter_1',
    DateTime? readAt,
    bool reminderEnabled = false,
  }) => TimeCapsuleLetter(
    id: id,
    title: 'Do przyszłości',
    body: 'To jest lokalny list testowy.',
    recipientLabel: 'Ja później',
    createdAt: DateTime.utc(2026, 12, 12),
    readAt: readAt ?? DateTime.utc(2044, 12, 12),
    reminderEnabled: reminderEnabled,
  );

  test('stores letters locally and sorts by reading date', () async {
    final later = letter(id: 'later', readAt: DateTime.utc(2044, 12, 12));
    final sooner = letter(id: 'sooner', readAt: DateTime.utc(2027, 12, 12));
    await repository.add(later);
    await repository.add(sooner);

    expect((await repository.list()).map((entry) => entry.id), [
      'sooner',
      'later',
    ]);
  });

  test('updates a reminder preference and deletes the letter', () async {
    final original = letter();
    await repository.add(original);
    final updated = original.copyWith(reminderEnabled: true);
    await repository.update(updated);

    expect((await repository.list()).single.reminderEnabled, isTrue);
    await repository.delete(original.id);
    expect(await repository.list(), isEmpty);
  });

  test('refuses malformed data instead of silently overwriting it', () async {
    final directory = Directory(
      '${root.path}${Platform.pathSeparator}time_capsule_letters',
    );
    await directory.create(recursive: true);
    final index = File(
      '${directory.path}${Platform.pathSeparator}letters.json',
    );
    await index.writeAsString('{not json');

    await expectLater(repository.list(), throwsFormatException);
    await expectLater(repository.add(letter()), throwsFormatException);
    expect(await index.readAsString(), '{not json');
  });

  test('persists data as JSON without any network-backed dependency', () async {
    await repository.add(letter());
    final index = File(
      '${root.path}${Platform.pathSeparator}time_capsule_letters${Platform.pathSeparator}letters.json',
    );
    final decoded = jsonDecode(await index.readAsString()) as List<dynamic>;
    expect(decoded.single['body'], 'To jest lokalny list testowy.');
  });
}
