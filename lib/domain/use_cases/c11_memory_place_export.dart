import '../../data/models/c11_memory_place.dart';

/// Produces a share preview that never includes exact coordinates or private
/// place titles (which may themselves contain an address).
class C11MemoryPlaceExportFormatter {
  const C11MemoryPlaceExportFormatter._();

  static String buildText({
    required List<C11MemoryPlace> places,
    required bool includeApproximateCoordinates,
  }) {
    if (places.isEmpty) return '';

    final lines = <String>[
      'Wybrane wspomnienia z Lullabay',
      'Dokładne adresy i współrzędne nie są dołączane.',
      '',
    ];

    for (final place in places) {
      lines.add('${place.kind.label} · ${_dateLabel(place.eventDate)}');
      if (includeApproximateCoordinates) {
        final latitude = _roundCoordinate(place.latitude);
        final longitude = _roundCoordinate(place.longitude);
        lines.add('Przybliżony obszar: $latitude, $longitude');
      }
    }
    return lines.join('\n');
  }

  static String _dateLabel(DateTime value) {
    final local = value.toLocal();
    return '${local.year.toString().padLeft(4, '0')}-'
        '${local.month.toString().padLeft(2, '0')}-'
        '${local.day.toString().padLeft(2, '0')}';
  }

  static String _roundCoordinate(double value) =>
      ((value * 100).roundToDouble() / 100).toStringAsFixed(2);
}
