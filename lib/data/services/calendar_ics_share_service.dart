import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui';

import 'package:share_plus/share_plus.dart';

import '../models/calendar_event.dart';
import 'calendar_ics_export_service.dart';

/// Hands an already-confirmed ICS export to the platform's share UI.
/// No content is transmitted until the user confirms the target in that UI.
class CalendarIcsShareService {
  final CalendarIcsExportService _exportService;

  const CalendarIcsShareService({
    CalendarIcsExportService exportService = const CalendarIcsExportService(),
  }) : _exportService = exportService;

  Future<ShareResultStatus> shareEvents(
    Iterable<CalendarEvent> events, {
    DateTime? generatedAt,
    Rect? sharePositionOrigin,
  }) async {
    final content = _exportService.buildCalendar(
      events,
      generatedAt: generatedAt,
    );
    final result = await SharePlus.instance.share(
      ShareParams(
        title: 'Eksport kalendarza',
        files: [
          XFile.fromData(
            Uint8List.fromList(utf8.encode(content)),
            mimeType: 'text/calendar',
          ),
        ],
        fileNameOverrides: [CalendarIcsExportService.fileName],
        sharePositionOrigin: sharePositionOrigin,
      ),
    );
    return result.status;
  }
}
