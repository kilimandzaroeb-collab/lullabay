import 'package:flutter_test/flutter_test.dart';
import 'package:lullabay/data/models/c11_memory_place.dart';
import 'package:lullabay/domain/use_cases/c11_memory_place_export.dart';

void main() {
  final privatePlace = C11MemoryPlace(
    id: 'home-1',
    kind: C11MemoryPlaceKind.visit,
    title: 'Dom pod adresem Lipowa 12',
    eventDate: DateTime.utc(2025, 3, 4),
    latitude: 52.123456,
    longitude: 19.987654,
    createdAt: DateTime.utc(2025, 3, 5),
  );

  test('redacts names and exact coordinates by default', () {
    final text = C11MemoryPlaceExportFormatter.buildText(
      places: [privatePlace],
      includeApproximateCoordinates: false,
    );

    expect(text, contains('Wizyta · 2025-03-04'));
    expect(text, isNot(contains('Lipowa')));
    expect(text, isNot(contains('52.123456')));
    expect(text, isNot(contains('19.987654')));
  });

  test('includes only two-decimal approximate coordinates when opted in', () {
    final text = C11MemoryPlaceExportFormatter.buildText(
      places: [privatePlace],
      includeApproximateCoordinates: true,
    );

    expect(text, contains('Przybliżony obszar: 52.12, 19.99'));
    expect(text, isNot(contains('Lipowa')));
    expect(text, isNot(contains('52.123456')));
  });

  test('empty selection produces no shareable text', () {
    expect(
      C11MemoryPlaceExportFormatter.buildText(
        places: const [],
        includeApproximateCoordinates: true,
      ),
      isEmpty,
    );
  });
}
