import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/calendar_event.dart';

/// Zapis wydarzeń kalendarza w lokalnym SharedPreferences (offline-first).
class CalendarEventRepository {
  static const _storageKey = 'lullabay_calendar_events_v1';

  Future<List<CalendarEvent>> getEvents() async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_storageKey);
    if (raw == null || raw.isEmpty) return [];

    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      final events = decoded
          .map((item) =>
              CalendarEvent.fromJson(item as Map<String, dynamic>))
          .toList();
      events.sort((a, b) => a.startsAt.compareTo(b.startsAt));
      return events;
    } on FormatException {
      return [];
    } on TypeError {
      return [];
    }
  }

  Future<void> saveEvents(List<CalendarEvent> events) async {
    final preferences = await SharedPreferences.getInstance();
    final raw = jsonEncode(events.map((event) => event.toJson()).toList());
    await preferences.setString(_storageKey, raw);
  }
}
