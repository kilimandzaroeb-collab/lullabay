import 'package:lullabay/data/models/care_entry.dart';

/// B8 is a view over the existing local care log, not a second copy of it.
/// Only these explicitly typed entries appear in the doctor-facing timeline.
const Set<CareEntryType> b8TimelineTypes = {
  CareEntryType.healthVisit,
  CareEntryType.exam,
  CareEntryType.symptom,
  CareEntryType.medication,
};

class HealthTimelineSelection {
  const HealthTimelineSelection._();

  /// Returns B8 entries newest-first for the on-device timeline.
  static List<CareEntry> timeline(List<CareEntry> entries) {
    final filtered =
        entries.where((entry) => b8TimelineTypes.contains(entry.type)).toList()
          ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    return filtered;
  }

  /// Returns only the user's checked entries, oldest-first for a readable PDF.
  static List<CareEntry> forExport(
    List<CareEntry> entries,
    Set<String> selectedIds,
  ) {
    final selected =
        timeline(
            entries,
          ).where((entry) => selectedIds.contains(entry.id)).toList()
          ..sort((a, b) => a.startedAt.compareTo(b.startedAt));
    return selected;
  }
}
