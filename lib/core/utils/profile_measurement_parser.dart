/// Parsing/validation for optional numeric measurements entered in a profile.
/// Empty values are allowed; non-empty values must be finite and non-negative.
class ProfileMeasurementParser {
  const ProfileMeasurementParser._();

  static double? parse(String text) {
    final normalized = text.trim().replaceAll(',', '.');
    if (normalized.isEmpty) return null;
    return double.tryParse(normalized);
  }

  static String? validationError(String text, {required String label}) {
    final normalized = text.trim().replaceAll(',', '.');
    if (normalized.isEmpty) return null;

    final value = double.tryParse(normalized);
    if (value == null || !value.isFinite) {
      return '$label: wpisz poprawną, skończoną liczbę.';
    }
    if (value < 0) {
      return '$label nie może być ujemny.';
    }
    return null;
  }
}
