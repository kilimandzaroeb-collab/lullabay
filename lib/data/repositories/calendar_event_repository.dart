import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/calendar_event.dart';

/// Wynik odczytu kalendarza. Poprawne rekordy są zachowywane nawet wtedy,
/// gdy pojedynczy wpis lub cały dokument nie daje się odczytać.
class CalendarEventReadResult {
  final List<CalendarEvent> events;
  final int invalidRecordCount;
  final bool documentUnreadable;

  const CalendarEventReadResult({
    required this.events,
    this.invalidRecordCount = 0,
    this.documentUnreadable = false,
  });

  bool get hasCorruptData => invalidRecordCount > 0 || documentUnreadable;
}

class CalendarDataCorruptionException implements Exception {
  const CalendarDataCorruptionException();

  @override
  String toString() =>
      'Kalendarz zawiera uszkodzone dane. Najpierw użyj opcji naprawy.';
}

/// Zapis wydarzeń kalendarza w lokalnym SharedPreferences (offline-first).
class CalendarEventRepository {
  static const _storageKey = 'lullabay_calendar_events_v1';
  static const _corruptBackupKey = 'lullabay_calendar_events_corrupt_backup_v1';

  Future<CalendarEventReadResult> loadEvents() async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_storageKey);
    if (raw == null || raw.isEmpty) {
      return const CalendarEventReadResult(events: []);
    }

    dynamic decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException {
      return const CalendarEventReadResult(
        events: [],
        documentUnreadable: true,
      );
    }
    if (decoded is! List) {
      return const CalendarEventReadResult(
        events: [],
        documentUnreadable: true,
      );
    }

    final events = <CalendarEvent>[];
    var invalidRecordCount = 0;
    for (final item in decoded) {
      try {
        if (item is! Map) {
          invalidRecordCount++;
          continue;
        }
        final event = CalendarEvent.fromJson(Map<String, dynamic>.from(item));
        if (event.id.trim().isEmpty || event.title.trim().isEmpty) {
          invalidRecordCount++;
          continue;
        }
        events.add(event);
      } catch (_) {
        // Keep readable events instead of losing the entire calendar.
        invalidRecordCount++;
      }
    }

    events.sort((a, b) => a.startsAt.compareTo(b.startsAt));
    return CalendarEventReadResult(
      events: events,
      invalidRecordCount: invalidRecordCount,
    );
  }

  /// Compatibility helper for callers that only need readable records.
  Future<List<CalendarEvent>> getEvents() async =>
      (await loadEvents()).events;

  /// Normal writes refuse to replace corrupted source data. The user must
  /// explicitly run [repairEvents], which first preserves a local backup.
  Future<void> saveEvents(List<CalendarEvent> events) async {
    final current = await loadEvents();
    if (current.hasCorruptData) throw const CalendarDataCorruptionException();
    await _writeEvents(events);
  }

  Future<void> repairEvents(List<CalendarEvent> readableEvents) async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_storageKey);
    if (raw != null) {
      final backupSaved = await preferences.setString(_corruptBackupKey, raw);
      if (!backupSaved) {
        throw StateError('Nie udało się utworzyć kopii uszkodzonego kalendarza.');
      }
    }
    final repaired = jsonEncode(
      readableEvents.map((event) => event.toJson()).toList(),
    );
    final saved = await preferences.setString(_storageKey, repaired);
    if (!saved) throw StateError('Nie udało się zapisać naprawionego kalendarza.');
  }

  Future<void> _writeEvents(List<CalendarEvent> events) async {
    final preferences = await SharedPreferences.getInstance();
    final raw = jsonEncode(events.map((event) => event.toJson()).toList());
    final saved = await preferences.setString(_storageKey, raw);
    if (!saved) throw StateError('Nie udało się zapisać wydarzeń kalendarza.');
  }
}
