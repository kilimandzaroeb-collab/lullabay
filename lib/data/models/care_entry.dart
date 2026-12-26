/// A user-created care log entry. All values are optional unless a screen
/// explicitly needs a label to make an entry understandable.
enum CareEntryType {
  feeding,
  pumping,
  milkStorage,
  sleep,
  diaper,
  observation,
  healthVisit,
  exam,
  symptom,
  medication,
  measurement,
  soothing,
  solidFood,
}

extension CareEntryTypeX on CareEntryType {
  String get label => switch (this) {
    CareEntryType.feeding => 'Karmienie',
    CareEntryType.pumping => 'Odciąganie',
    CareEntryType.milkStorage => 'Przechowywanie pokarmu',
    CareEntryType.sleep => 'Sen',
    CareEntryType.diaper => 'Pielucha',
    CareEntryType.observation => 'Obserwacja',
    CareEntryType.healthVisit => 'Wizyta',
    CareEntryType.exam => 'Badanie',
    CareEntryType.symptom => 'Objaw',
    CareEntryType.medication => 'Lek',
    CareEntryType.measurement => 'Pomiar',
    CareEntryType.soothing => 'Ukojenie i rytuały',
    CareEntryType.solidFood => 'Pokarm uzupełniający',
  };
}

CareEntryType careEntryTypeFromName(String? value) {
  for (final type in CareEntryType.values) {
    if (type.name == value) return type;
  }
  return CareEntryType.feeding;
}

/// Local-only log record. The model stores what the caregiver entered; it does
/// not interpret feeding amounts, symptoms, measurements, or development.
class CareEntry {
  final String id;
  final CareEntryType type;
  final DateTime startedAt;
  final DateTime? endedAt;
  final int? durationSeconds;

  /// Feeding methods, e.g. breastfeeding, expressed milk, formula, other.
  final List<String> feedingMethods;

  /// Breast sides used in a feeding or pumping entry: left, right, both.
  final List<String> breastSides;

  /// A user-selected/free-text category, such as diaper type or sleep type.
  final String? category;

  /// Short label, e.g. food, visit, measurement, ritual, or custom type.
  final String? title;

  /// User-entered amount/value. No amount is inferred from a timer.
  final double? amount;
  final String? unit;

  /// Optional provenance/location supplied by the user (especially for
  /// measurements or stored milk). The app makes no assumptions from it.
  final String? source;
  final String? note;

  const CareEntry({
    required this.id,
    required this.type,
    required this.startedAt,
    this.endedAt,
    this.durationSeconds,
    this.feedingMethods = const [],
    this.breastSides = const [],
    this.category,
    this.title,
    this.amount,
    this.unit,
    this.source,
    this.note,
  });

  factory CareEntry.fromJson(Map<String, dynamic> json) {
    final parsedStart = DateTime.tryParse(json['startedAt']?.toString() ?? '');
    final parsedEnd = DateTime.tryParse(json['endedAt']?.toString() ?? '');
    return CareEntry(
      id: json['id']?.toString() ?? '',
      type: careEntryTypeFromName(json['type']?.toString()),
      startedAt: parsedStart ?? DateTime.fromMillisecondsSinceEpoch(0),
      endedAt: parsedEnd,
      durationSeconds: _integerValue(json['durationSeconds']),
      feedingMethods: _readStringList(json['feedingMethods']),
      breastSides: _readStringList(json['breastSides']),
      category: _nullableString(json['category']),
      title: _nullableString(json['title']),
      amount: _doubleValue(json['amount']),
      unit: _nullableString(json['unit']),
      source: _nullableString(json['source']),
      note: _nullableString(json['note']),
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'type': type.name,
    'startedAt': startedAt.toIso8601String(),
    'endedAt': endedAt?.toIso8601String(),
    'durationSeconds': durationSeconds,
    'feedingMethods': feedingMethods,
    'breastSides': breastSides,
    'category': category,
    'title': title,
    'amount': amount,
    'unit': unit,
    'source': source,
    'note': note,
  };
}

int? _integerValue(Object? value) {
  if (value is! num || !value.isFinite) return null;
  return value.toInt();
}

double? _doubleValue(Object? value) {
  if (value is! num || !value.isFinite) return null;
  return value.toDouble();
}

List<String> _readStringList(Object? value) {
  if (value is! List) return const [];
  return value
      .whereType<String>()
      .map((item) => item.trim())
      .where((item) => item.isNotEmpty)
      .toList(growable: false);
}

String? _nullableString(Object? value) {
  if (value is! String) return null;
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}
