import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:lullabay/data/models/calendar_event.dart';
import 'package:lullabay/data/repositories/calendar_event_repository.dart';
import 'package:lullabay/data/services/calendar_ics_export_service.dart';
import 'package:lullabay/data/services/calendar_ics_share_service.dart';
import 'package:lullabay/data/services/calendar_notification_service.dart';

final calendarIcsExportServiceProvider = Provider<CalendarIcsExportService>(
  (ref) => const CalendarIcsExportService(),
);

final calendarIcsShareServiceProvider = Provider<CalendarIcsShareService>(
  (ref) => CalendarIcsShareService(
    exportService: ref.watch(calendarIcsExportServiceProvider),
  ),
);

final calendarNotificationServiceProvider =
    Provider<CalendarNotificationService>(
  (ref) => CalendarNotificationService(),
);

/// Events and corruption metadata are kept together so consumers cannot
/// mistake a damaged store for an intentionally empty calendar.
class CalendarEventsSnapshot {
  final List<CalendarEvent> events;
  final int invalidRecordCount;
  final bool documentUnreadable;

  const CalendarEventsSnapshot({
    required this.events,
    this.invalidRecordCount = 0,
    this.documentUnreadable = false,
  });

  bool get hasCorruptData => invalidRecordCount > 0 || documentUnreadable;

  factory CalendarEventsSnapshot.fromReadResult(
    CalendarEventReadResult result,
  ) {
    return CalendarEventsSnapshot(
      events: result.events,
      invalidRecordCount: result.invalidRecordCount,
      documentUnreadable: result.documentUnreadable,
    );
  }
}

/// Lokalny stan kalendarza, dostępny także bez połączenia z internetem.
final calendarEventsProvider =
    AsyncNotifierProvider<CalendarEventsNotifier, CalendarEventsSnapshot>(
  CalendarEventsNotifier.new,
);

class CalendarEventsNotifier extends AsyncNotifier<CalendarEventsSnapshot> {
  final CalendarEventRepository _repository = CalendarEventRepository();

  @override
  Future<CalendarEventsSnapshot> build() async {
    final snapshot = CalendarEventsSnapshot.fromReadResult(
      await _repository.loadEvents(),
    );
    await _synchronizeNotifications(snapshot.events);
    return snapshot;
  }

  Future<void> upsert(CalendarEvent event) async {
    final current = await _currentSnapshot();
    _ensureWritable(current);
    final previousRevisions =
        current.events.where((existing) => existing.id == event.id);
    final savedEvent = event.copyWithIcsSequence(
      CalendarIcsExportService.nextSequence(previousRevisions),
    );
    final updated = [
      ...current.events.where((existing) => existing.id != event.id),
      savedEvent,
    ]..sort((a, b) => a.startsAt.compareTo(b.startsAt));
    await _saveAndUpdate(updated);
  }

  Future<void> updateStatus(
    String eventId,
    CalendarEventStatus status,
  ) async {
    final current = await _currentSnapshot();
    _ensureWritable(current);
    final updated = current.events
        .map((event) => event.id == eventId ? event.copyWithStatus(status) : event)
        .toList()
      ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
    await _saveAndUpdate(updated);
  }

  Future<void> delete(String eventId) async {
    final current = await _currentSnapshot();
    _ensureWritable(current);
    final updated = current.events.where((event) => event.id != eventId).toList()
      ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
    await _saveAndUpdate(updated);
  }

  Future<void> repairCorruptData() async {
    final current = await _currentSnapshot();
    if (!current.hasCorruptData) return;
    await _repository.repairEvents(current.events);
    final repaired = CalendarEventsSnapshot(events: current.events);
    state = AsyncData(repaired);
    await _synchronizeNotifications(repaired.events);
  }

  Future<CalendarEventsSnapshot> _currentSnapshot() async {
    final current = state.asData?.value;
    if (current != null) return current;
    return CalendarEventsSnapshot.fromReadResult(await _repository.loadEvents());
  }

  void _ensureWritable(CalendarEventsSnapshot snapshot) {
    if (snapshot.hasCorruptData) throw const CalendarDataCorruptionException();
  }

  Future<void> _saveAndUpdate(List<CalendarEvent> events) async {
    await _repository.saveEvents(events);
    final snapshot = CalendarEventsSnapshot(events: events);
    state = AsyncData(snapshot);
    await _synchronizeNotifications(events);
  }

  Future<void> _synchronizeNotifications(List<CalendarEvent> events) async {
    try {
      await ref.read(calendarNotificationServiceProvider).synchronize(events);
    } catch (_) {
      // Błąd powiadomienia nie może uniemożliwić zapisu wydarzeń offline.
    }
  }
}
