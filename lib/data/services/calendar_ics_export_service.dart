import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../models/calendar_event.dart';

/// Builds privacy-preserving iCalendar files from user-selected local events.
///
/// The file contains a neutral summary and the event start instant only. User
/// titles, locations, notes and reminder settings are intentionally omitted.
class CalendarIcsExportService {
  const CalendarIcsExportService();

  static const exportedSummary = 'Wydarzenie';
  static const fileName = 'lullabay_calendar.ics';

  /// Returns scheduled events with unique IDs, sorted by start time.
  ///
  /// Calculates the next non-negative revision for a local event ID.
  static int nextSequence(Iterable<CalendarEvent> previousRevisions) {
    final highest = previousRevisions.fold<int>(
      -1,
      (current, event) =>
          event.icsSequence > current ? event.icsSequence : current,
    );
    return highest + 1;
  }

  /// Duplicate IDs collapse to the highest revision; ties use the last record.
  /// This keeps one stable iCalendar UID for an event across repeated exports.
  static List<CalendarEvent> exportableEvents(Iterable<CalendarEvent> events) {
    final byId = <String, CalendarEvent>{};
    for (final event in events) {
      if (event.id.trim().isEmpty) {
        throw ArgumentError.value(event.id, 'event.id', 'must not be empty');
      }
      final current = byId[event.id];
      if (current == null || event.icsSequence >= current.icsSequence) {
        byId[event.id] = event;
      }
    }

    final scheduled =
        byId.values
            .where((event) => event.status == CalendarEventStatus.scheduled)
            .toList()
          ..sort((left, right) {
            final byStart = left.startsAt.compareTo(right.startsAt);
            return byStart != 0 ? byStart : left.id.compareTo(right.id);
          });
    return List.unmodifiable(scheduled);
  }

  /// Creates an RFC 5545 VCALENDAR document with CRLF line endings.
  ///
  /// DTSTART and DTSTAMP are UTC date-times. UTC keeps instants unambiguous
  /// across device time zones and daylight-saving transitions; the receiving
  /// calendar displays each instant in its own selected time zone. CalendarEvent
  /// does not store a duration, so the export does not invent one.
  String buildCalendar(
    Iterable<CalendarEvent> events, {
    DateTime? generatedAt,
  }) {
    final selected = exportableEvents(events);
    if (selected.isEmpty) {
      throw ArgumentError.value(
        events,
        'events',
        'must contain a scheduled event',
      );
    }

    final stamp = generatedAt ?? DateTime.now();
    final lines = <String>[
      'BEGIN:VCALENDAR',
      'VERSION:2.0',
      'PRODID:-//Lullabay//Calendar Export//PL',
      'CALSCALE:GREGORIAN',
      'METHOD:PUBLISH',
    ];

    for (final event in selected) {
      lines.addAll([
        'BEGIN:VEVENT',
        'UID:${_uidFor(event.id)}',
        'DTSTAMP:${_formatUtcDateTime(stamp)}',
        'DTSTART:${_formatUtcDateTime(event.startsAt)}',
        'SEQUENCE:${event.icsSequence < 0 ? 0 : event.icsSequence}',
        'STATUS:CONFIRMED',
        'CLASS:PRIVATE',
        'SUMMARY:$exportedSummary',
        'END:VEVENT',
      ]);
    }
    lines.add('END:VCALENDAR');

    return '${lines.expand(_foldContentLine).join('\r\n')}\r\n';
  }

  static String _uidFor(String eventId) {
    final digest = sha256.convert(utf8.encode(eventId));
    return '$digest@calendar.lullabay.app';
  }

  static String _formatUtcDateTime(DateTime value) {
    final utc = value.toUtc();
    if (utc.year < 1 || utc.year > 9999) {
      throw ArgumentError.value(value, 'dateTime', 'year must be 0001–9999');
    }
    return '${utc.year.toString().padLeft(4, '0')}'
        '${utc.month.toString().padLeft(2, '0')}'
        '${utc.day.toString().padLeft(2, '0')}T'
        '${utc.hour.toString().padLeft(2, '0')}'
        '${utc.minute.toString().padLeft(2, '0')}'
        '${utc.second.toString().padLeft(2, '0')}Z';
  }

  /// RFC 5545 limits content lines to 75 octets (excluding CRLF).
  static List<String> _foldContentLine(String line) {
    final folded = <String>[];
    var current = StringBuffer();
    var currentOctets = 0;

    for (final rune in line.runes) {
      final character = String.fromCharCode(rune);
      final characterOctets = utf8.encode(character).length;
      if (currentOctets + characterOctets > 75) {
        folded.add(current.toString());
        current = StringBuffer(' ');
        currentOctets = 1;
      }
      current.write(character);
      currentOctets += characterOctets;
    }
    folded.add(current.toString());
    return folded;
  }
}
