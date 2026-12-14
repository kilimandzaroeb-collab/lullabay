import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:lullabay/data/models/calendar_event.dart';
import 'package:lullabay/data/repositories/calendar_event_repository.dart';
import 'package:lullabay/data/services/calendar_notification_service.dart';

final calendarNotificationServiceProvider =
    Provider<CalendarNotificationService>(
  (ref) => CalendarNotificationService(),
);

/// Lokalny stan kalendarza, dostępny także bez połączenia z internetem.
final calendarEventsProvider =
    AsyncNotifierProvider<CalendarEventsNotifier, List<CalendarEvent>>(
  CalendarEventsNotifier.new,
);

class CalendarEventsNotifier extends AsyncNotifier<List<CalendarEvent>> {
  final CalendarEventRepository _repository = CalendarEventRepository();

  @override
  Future<List<CalendarEvent>> build() async {
    final events = await _repository.getEvents();
    await _synchronizeNotifications(events);
    return events;
  }

  Future<void> upsert(CalendarEvent event) async {
    final current = state.asData?.value ?? await _repository.getEvents();
    final updated = [
      ...current.where((existing) => existing.id != event.id),
      event,
    ]..sort((a, b) => a.startsAt.compareTo(b.startsAt));
    await _saveAndUpdate(updated);
  }

  Future<void> updateStatus(
    String eventId,
    CalendarEventStatus status,
  ) async {
    final current = state.asData?.value ?? await _repository.getEvents();
    final updated = current
        .map((event) => event.id == eventId ? event.copyWithStatus(status) : event)
        .toList()
      ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
    await _saveAndUpdate(updated);
  }

  Future<void> delete(String eventId) async {
    final current = state.asData?.value ?? await _repository.getEvents();
    final updated = current.where((event) => event.id != eventId).toList()
      ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
    await _saveAndUpdate(updated);
  }

  Future<void> _saveAndUpdate(List<CalendarEvent> events) async {
    await _repository.saveEvents(events);
    state = AsyncData<List<CalendarEvent>>(events);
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
