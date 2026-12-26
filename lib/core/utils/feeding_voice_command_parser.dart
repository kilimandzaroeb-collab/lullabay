/// Accepts only short, explicit Polish commands that mean “log feeding now”.
/// Additional details are deliberately rejected instead of inferred or saved.
class FeedingVoiceCommandParser {
  static const Set<String> _acceptedPhrases = {
    'zapisz karmienie',
    'zapisz karmienie teraz',
    'dodaj karmienie',
    'dodaj karmienie teraz',
  };

  static String? match(Iterable<String> alternatives) {
    for (final alternative in alternatives) {
      final normalized = _normalize(alternative);
      if (_acceptedPhrases.contains(normalized)) return normalized;
    }
    return null;
  }

  static String _normalize(String value) => value
      .toLowerCase()
      .replaceAll(RegExp(r'[.,!?;:…]+'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}
