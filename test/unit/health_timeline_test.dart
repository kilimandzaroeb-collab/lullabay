import 'package:flutter_test/flutter_test.dart';
import 'package:lullabay/data/models/care_entry.dart';
import 'package:lullabay/domain/use_cases/health_timeline.dart';

void main() {
  CareEntry entry(String id, CareEntryType type, int day) => CareEntry(
    id: id,
    type: type,
    startedAt: DateTime(2026, 12, day, 9),
    title: id,
  );

  test('timeline shows only explicitly typed B8 entries, newest first', () {
    final result = HealthTimelineSelection.timeline([
      entry('feeding', CareEntryType.feeding, 12),
      entry('visit-old', CareEntryType.healthVisit, 8),
      entry('measurement', CareEntryType.measurement, 11),
      entry('exam', CareEntryType.exam, 10),
      entry('symptom', CareEntryType.symptom, 9),
      entry('medicine', CareEntryType.medication, 7),
      entry('general-observation', CareEntryType.observation, 6),
    ]);

    expect(result.map((item) => item.id), [
      'exam',
      'symptom',
      'visit-old',
      'medicine',
    ]);
  });

  test(
    'PDF selection contains only checked B8 entries in chronological order',
    () {
      final entries = [
        entry('visit', CareEntryType.healthVisit, 8),
        entry('exam', CareEntryType.exam, 10),
        entry('symptom', CareEntryType.symptom, 9),
        entry('non-b8', CareEntryType.feeding, 7),
      ];

      final result = HealthTimelineSelection.forExport(entries, {
        'symptom',
        'visit',
        'non-b8',
      });

      expect(result.map((item) => item.id), ['visit', 'symptom']);
      expect(HealthTimelineSelection.forExport(entries, {}), isEmpty);
    },
  );
}
