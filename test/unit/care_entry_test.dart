import 'package:flutter_test/flutter_test.dart';
import 'package:lullabay/data/models/care_entry.dart';

void main() {
  test('care entry keeps optional feeding details through JSON round-trip', () {
    final entry = CareEntry(
      id: 'feeding-1',
      type: CareEntryType.feeding,
      startedAt: DateTime(2026, 12, 12, 8, 30),
      endedAt: DateTime(2026, 12, 12, 8, 52),
      durationSeconds: 1320,
      feedingMethods: const ['breastfeeding', 'expressed_milk'],
      breastSides: const ['left', 'right'],
      amount: 45,
      unit: 'ml',
      note: 'Zapis dobrowolny',
    );

    final restored = CareEntry.fromJson(entry.toJson());

    expect(restored.id, entry.id);
    expect(restored.type, CareEntryType.feeding);
    expect(restored.startedAt, entry.startedAt);
    expect(restored.endedAt, entry.endedAt);
    expect(restored.durationSeconds, 1320);
    expect(restored.feedingMethods, ['breastfeeding', 'expressed_milk']);
    expect(restored.breastSides, ['left', 'right']);
    expect(restored.amount, 45);
    expect(restored.note, 'Zapis dobrowolny');
  });

  test('care entry accepts records without duration, side, or amount', () {
    final entry = CareEntry(
      id: 'feeding-optional',
      type: CareEntryType.feeding,
      startedAt: DateTime(2026, 12, 12, 9),
      feedingMethods: const ['breastfeeding'],
    );

    final restored = CareEntry.fromJson(entry.toJson());

    expect(restored.durationSeconds, isNull);
    expect(restored.breastSides, isEmpty);
    expect(restored.amount, isNull);
  });

  test(
    'unknown entry type safely falls back to feeding for old/corrupt data',
    () {
      final entry = CareEntry.fromJson({
        'id': 'legacy',
        'type': 'unknown',
        'startedAt': '2026-12-12T10:00:00.000',
      });

      expect(entry.type, CareEntryType.feeding);
    },
  );

  test('B8 health categories survive a local JSON round-trip', () {
    for (final type in [
      CareEntryType.healthVisit,
      CareEntryType.exam,
      CareEntryType.symptom,
      CareEntryType.medication,
    ]) {
      final original = CareEntry(
        id: 'b8-${type.name}',
        type: type,
        startedAt: DateTime(2026, 12, 12, 10, 30),
        title: 'Wpis użytkownika',
        source: 'Źródło użytkownika',
        note: 'Notatka użytkownika',
      );

      final restored = CareEntry.fromJson(original.toJson());

      expect(restored.type, type);
      expect(restored.title, original.title);
      expect(restored.source, original.source);
      expect(restored.note, original.note);
      expect(restored.amount, isNull);
    }
  });

  test('invalid numeric values are ignored instead of breaking the record', () {
    final entry = CareEntry.fromJson({
      'id': 'measurement-invalid',
      'type': 'measurement',
      'startedAt': '2026-12-12T10:00:00.000',
      'durationSeconds': double.infinity,
      'amount': 'not-a-number',
    });

    expect(entry.durationSeconds, isNull);
    expect(entry.amount, isNull);
  });
}
