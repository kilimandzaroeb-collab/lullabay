/// Small, manually selected task payload for the B6 accountless guest link.
/// This model is intentionally independent from profile, calendar, and care-log
/// data: nothing in those features is imported into a task invitation.
class B6TaskDraft {
  final String text;

  const B6TaskDraft(this.text);

  String get normalizedText => text.trim();
}

enum B6GuestTaskStatus { pending, completed, skipped }

extension B6GuestTaskStatusLabel on B6GuestTaskStatus {
  String get label => switch (this) {
        B6GuestTaskStatus.pending => 'Do zrobienia',
        B6GuestTaskStatus.completed => 'Zrobione',
        B6GuestTaskStatus.skipped => 'Pominięte',
      };
}

class B6TaskDraftValidator {
  static const taskCount = 3;
  static const maxTaskLength = 120;

  static List<String?> validate(List<String> tasks) {
    if (tasks.length != taskCount) {
      return const ['Potrzebne są dokładnie trzy zadania.'];
    }
    return tasks.map(validateOne).toList(growable: false);
  }

  static String? validateOne(String value) {
    final text = value.trim();
    if (text.isEmpty) return 'Wpisz zadanie albo wybierz propozycję.';
    if (text.length > maxTaskLength) {
      return 'Skróć zadanie do $maxTaskLength znaków.';
    }
    if (RegExp(r'[\x00-\x1F\x7F]').hasMatch(text)) {
      return 'Użyj zwykłego tekstu bez znaków sterujących.';
    }
    return null;
  }

  static bool isValid(List<String> tasks) {
    final errors = validate(tasks);
    return errors.length == taskCount && errors.every((error) => error == null);
  }
}

/// Neutral, non-medical starting points. The owner must select/edit them and
/// explicitly preview the final three tasks before sharing.
const b6TaskSuggestions = <String>[
  'Przynieś coś do picia.',
  'Przygotuj prosty posiłek.',
  'Odbierz potrzebną rzecz.',
  'Zajmij się jednym domowym drobiazgiem.',
  'Zadzwoń lub napisz o umówionej porze.',
  'Pomóż przygotować spokojne miejsce do odpoczynku.',
];
