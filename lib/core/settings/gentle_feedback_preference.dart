/// Optional, local-only gentle confirmation after a care-log entry is saved.
/// Disabled by default; it does not track streaks, scores, or missed actions.
class GentleFeedbackPreference {
  static const String storageKey = 'lullabay.gentle_feedback.v1';

  final bool enabled;

  const GentleFeedbackPreference({this.enabled = false});

  String get careLogConfirmation => confirmationForCareLog();

  String confirmationForCareLog({bool voiceEntry = false}) {
    if (enabled) return 'Wpis zapisano. Dziękujemy za ten mały krok.';
    if (voiceEntry) return 'Zapisano wpis karmienia.';
    return 'Wpis zapisano na tym urządzeniu.';
  }

  GentleFeedbackPreference copyWith({bool? enabled}) =>
      GentleFeedbackPreference(enabled: enabled ?? this.enabled);

  @override
  bool operator ==(Object other) =>
      other is GentleFeedbackPreference && other.enabled == enabled;

  @override
  int get hashCode => enabled.hashCode;
}
