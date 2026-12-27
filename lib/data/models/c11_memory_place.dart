enum C11MemoryPlaceKind { firstPlace, firstStep, visit, other }

extension C11MemoryPlaceKindDetails on C11MemoryPlaceKind {
  String get label => switch (this) {
    C11MemoryPlaceKind.firstPlace => 'Pierwsze miejsce',
    C11MemoryPlaceKind.firstStep => 'Pierwszy krok',
    C11MemoryPlaceKind.visit => 'Wizyta',
    C11MemoryPlaceKind.other => 'Inne wspomnienie',
  };
}

C11MemoryPlaceKind c11MemoryPlaceKindFromName(String? value) {
  for (final kind in C11MemoryPlaceKind.values) {
    if (kind.name == value) return kind;
  }
  return C11MemoryPlaceKind.other;
}

/// A user-confirmed memory pin. Exact coordinates are kept in app-private
/// local storage; they are not geocoded or sent with map-tile requests.
class C11MemoryPlace {
  final String id;
  final C11MemoryPlaceKind kind;
  final String title;
  final DateTime eventDate;
  final double latitude;
  final double longitude;
  final DateTime createdAt;

  const C11MemoryPlace({
    required this.id,
    required this.kind,
    required this.title,
    required this.eventDate,
    required this.latitude,
    required this.longitude,
    required this.createdAt,
  });

  bool get isValid =>
      id.trim().isNotEmpty &&
      title.trim().isNotEmpty &&
      latitude.isFinite &&
      latitude >= -90 &&
      latitude <= 90 &&
      longitude.isFinite &&
      longitude >= -180 &&
      longitude <= 180;

  factory C11MemoryPlace.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final title = json['title'];
    final eventDate = DateTime.tryParse(json['eventDate']?.toString() ?? '');
    final createdAt = DateTime.tryParse(json['createdAt']?.toString() ?? '');
    final latitude = _coordinate(json['latitude']);
    final longitude = _coordinate(json['longitude']);

    if (id is! String ||
        title is! String ||
        eventDate == null ||
        createdAt == null ||
        latitude == null ||
        longitude == null) {
      throw const FormatException('Invalid C11 memory place.');
    }

    final place = C11MemoryPlace(
      id: id,
      kind: c11MemoryPlaceKindFromName(json['kind']?.toString()),
      title: title,
      eventDate: eventDate,
      latitude: latitude,
      longitude: longitude,
      createdAt: createdAt,
    );
    if (!place.isValid)
      throw const FormatException('Invalid C11 memory place.');
    return place;
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'kind': kind.name,
    'title': title,
    'eventDate': eventDate.toIso8601String(),
    'latitude': latitude,
    'longitude': longitude,
    'createdAt': createdAt.toIso8601String(),
  };
}

double? _coordinate(Object? value) {
  if (value is num && value.isFinite) return value.toDouble();
  if (value is String) return double.tryParse(value);
  return null;
}
