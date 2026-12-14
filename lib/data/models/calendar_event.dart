/// Wydarzenie użytkownika w lokalnym kalendarzu.
///
/// Dane są przechowywane na urządzeniu i działają offline. Przypomnienie jest
/// na tym etapie zapisaną preferencją przy wydarzeniu; integracja powiadomień
/// systemowych jest osobnym krokiem platformowym.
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

  const CalendarEvent({
    required this.id,
    required this.title,
    required this.startsAt,
    this.location,
    this.note,
    this.reminderMinutesBefore,
    this.type = CalendarEventType.personal,
    this.status = CalendarEventStatus.scheduled,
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
