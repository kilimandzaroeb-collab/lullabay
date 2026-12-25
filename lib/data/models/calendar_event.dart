/// Wydarzenie użytkownika w lokalnym kalendarzu.
///
/// Dane są przechowywane na urządzeniu i działają offline. Przypomnienie jest
/// opcjonalną preferencją przy wydarzeniu; synchronizację z systemem prowadzi
/// warstwa powiadomień lokalnych. Licznik [icsSequence] umożliwia przekazywanie
/// kolejnych rewizji wydarzenia w eksportach iCalendar.
enum CalendarEventStatus { scheduled, completed, cancelled }
enum CalendarEventType { personal, suggested }

class CalendarEvent {
  final String id;
  final String title;
  final DateTime startsAt;
  final String? location;
  final String? note;
  final int? reminderMinutesBefore;
  final CalendarEventType type;
  final CalendarEventStatus status;
  final int icsSequence;

  const CalendarEvent({
    required this.id,
    required this.title,
    required this.startsAt,
    this.location,
    this.note,
    this.reminderMinutesBefore,
    this.type = CalendarEventType.personal,
    this.status = CalendarEventStatus.scheduled,
    this.icsSequence = 0,
  });

  CalendarEvent copyWithStatus(CalendarEventStatus newStatus) {
    return CalendarEvent(
      id: id,
      title: title,
      startsAt: startsAt,
      location: location,
      note: note,
      reminderMinutesBefore: reminderMinutesBefore,
      type: type,
      status: newStatus,
      icsSequence: icsSequence + 1,
    );
  }

  CalendarEvent copyWithIcsSequence(int newSequence) {
    return CalendarEvent(
      id: id,
      title: title,
      startsAt: startsAt,
      location: location,
      note: note,
      reminderMinutesBefore: reminderMinutesBefore,
      type: type,
      status: status,
      icsSequence: newSequence < 0 ? 0 : newSequence,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'startsAt': startsAt.toIso8601String(),
        'location': location,
        'note': note,
        'reminderMinutesBefore': reminderMinutesBefore,
        'type': type.name,
        'status': status.name,
        'icsSequence': icsSequence,
      };

  factory CalendarEvent.fromJson(Map<String, dynamic> json) {
    return CalendarEvent(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      startsAt: DateTime.parse(json['startsAt'] as String),
      location: json['location']?.toString(),
      note: json['note']?.toString(),
      reminderMinutesBefore: (json['reminderMinutesBefore'] as num?)?.toInt(),
      type: _eventTypeFromValue(json['type']?.toString()),
      status: _eventStatusFromValue(json['status']?.toString()),
      icsSequence: _nonNegativeIcsSequence(json['icsSequence']),
    );
  }

  String? get reminderLabel {
    final minutes = reminderMinutesBefore;
    if (minutes == null) return null;
    if (minutes == 1440) return '1 dzień przed';
    if (minutes == 60) return '1 godzinę przed';
    return '$minutes min przed';
  }
}

int _nonNegativeIcsSequence(Object? value) {
  final sequence = (value as num?)?.toInt() ?? 0;
  return sequence < 0 ? 0 : sequence;
}

CalendarEventType _eventTypeFromValue(String? value) {
  switch (value) {
    case 'suggested':
      return CalendarEventType.suggested;
    case 'personal':
    default:
      return CalendarEventType.personal;
  }
}

CalendarEventStatus _eventStatusFromValue(String? value) {
  switch (value) {
    case 'completed':
      return CalendarEventStatus.completed;
    case 'cancelled':
      return CalendarEventStatus.cancelled;
    case 'scheduled':
    default:
      return CalendarEventStatus.scheduled;
  }
}
