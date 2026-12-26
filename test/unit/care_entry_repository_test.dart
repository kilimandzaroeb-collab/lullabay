import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lullabay/data/models/care_entry.dart';
import 'package:lullabay/data/repositories/care_entry_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('records persist locally and are returned newest first', () async {
    final repository = CareEntryRepository();
    final older = CareEntry(
      id: 'sleep-older',
      type: CareEntryType.sleep,
      startedAt: DateTime(2026, 12, 10, 20),
      endedAt: DateTime(2026, 12, 10, 21),
      category: 'night',
      durationSeconds: 3600,
    );
    final newer = CareEntry(
      id: 'feeding-newer',
      type: CareEntryType.feeding,
      startedAt: DateTime(2026, 12, 12, 8),
      feedingMethods: const ['breastfeeding'],
    );

    await repository.saveEntries([older, newer]);
    final entries = await repository.getEntries();

    expect(entries.map((entry) => entry.id), ['feeding-newer', 'sleep-older']);
    expect(entries.last.category, 'night');
    expect(entries.first.durationSeconds, isNull);
  });

  test('B8 entries use the existing local repository', () async {
    final repository = CareEntryRepository();
    final entry = CareEntry(
      id: 'b8-medication-1',
      type: CareEntryType.medication,
      startedAt: DateTime(2026, 12, 12, 9, 15),
      title: 'Lek wpisany przez użytkownika',
      source: 'Etykieta opakowania',
      note: 'Krótka notatka lokalna.',
    );

    await repository.saveEntries([entry]);
    final restored = await repository.getEntries();

    expect(restored, hasLength(1));
    expect(restored.single.type, CareEntryType.medication);
    expect(restored.single.title, entry.title);
    expect(restored.single.source, entry.source);
    expect(restored.single.note, entry.note);
    expect(restored.single.amount, isNull);
  });

  test('malformed items do not hide otherwise valid local entries', () async {
    final repository = CareEntryRepository();
    final valid = CareEntry(
      id: 'valid-entry',
      type: CareEntryType.observation,
      startedAt: DateTime(2026, 12, 12, 9),
      title: 'Zapis pozostaje dostępny',
    );
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      CareEntryRepository.storageKey,
      jsonEncode([valid.toJson(), null, 'broken-item']),
    );

    final entries = await repository.getEntries();

    expect(entries.map((entry) => entry.id), ['valid-entry']);
  });

  test('deleteAll removes the local care log', () async {
    final repository = CareEntryRepository();
    await repository.saveEntries([
      CareEntry(
        id: 'note-1',
        type: CareEntryType.observation,
        startedAt: DateTime(2026, 12, 12),
        title: 'Moja obserwacja',
      ),
    ]);

    await repository.deleteAll();

    expect(await repository.getEntries(), isEmpty);
  });
}
