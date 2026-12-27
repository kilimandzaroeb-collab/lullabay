import 'package:flutter_test/flutter_test.dart';
import 'package:lullabay/data/models/c11_memory_place.dart';

void main() {
  group('C11MemoryPlace', () {
    test('round trips a valid private memory pin through JSON', () {
      final place = C11MemoryPlace(
        id: 'pin-1',
        kind: C11MemoryPlaceKind.firstStep,
        title: 'Pierwszy spacer',
        eventDate: DateTime.utc(2025, 6, 10),
        latitude: 53.123456,
        longitude: 18.987654,
        createdAt: DateTime.utc(2025, 6, 11),
      );

      expect(C11MemoryPlace.fromJson(place.toJson()).toJson(), place.toJson());
      expect(place.isValid, isTrue);
    });

    test('rejects invalid coordinate ranges and non-finite values', () {
      final invalid = C11MemoryPlace(
        id: 'pin-1',
        kind: C11MemoryPlaceKind.other,
        title: 'Miejsce',
        eventDate: DateTime(2025),
        latitude: 91,
        longitude: double.nan,
        createdAt: DateTime(2025),
      );

      expect(invalid.isValid, isFalse);
      expect(
        () => C11MemoryPlace.fromJson(invalid.toJson()),
        throwsFormatException,
      );
    });

    test(
      'unknown memory kinds fall back to Other for forward compatibility',
      () {
        final place = C11MemoryPlace.fromJson({
          'id': 'pin-1',
          'kind': 'a-future-kind',
          'title': 'Miejsce',
          'eventDate': '2025-01-01T00:00:00.000Z',
          'latitude': 52.0,
          'longitude': 19.0,
          'createdAt': '2025-01-02T00:00:00.000Z',
        });

        expect(place.kind, C11MemoryPlaceKind.other);
      },
    );
  });
}
