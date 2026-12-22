import 'package:flutter_test/flutter_test.dart';
import 'package:lullabay/core/utils/profile_measurement_parser.dart';

void main() {
  group('ProfileMeasurementParser', () {
    test('puste pole jest opcjonalne', () {
      expect(ProfileMeasurementParser.parse('  '), isNull);
      expect(
        ProfileMeasurementParser.validationError('', label: 'Waga'),
        isNull,
      );
    });

    test('akceptuje nieujemne liczby i przecinek dziesiętny', () {
      expect(ProfileMeasurementParser.parse('12,5'), 12.5);
      expect(
        ProfileMeasurementParser.validationError('0', label: 'Waga'),
        isNull,
      );
    });

    test('odrzuca tekst, wartości nieskończone oraz ujemne', () {
      expect(
        ProfileMeasurementParser.validationError('abc', label: 'Wzrost'),
        contains('poprawną'),
      );
      expect(
        ProfileMeasurementParser.validationError('NaN', label: 'Waga'),
        contains('poprawną'),
      );
      expect(
        ProfileMeasurementParser.validationError('Infinity', label: 'Waga'),
        contains('poprawną'),
      );
      expect(
        ProfileMeasurementParser.validationError('-1', label: 'Wzrost'),
        contains('ujemny'),
      );
    });
  });
}
