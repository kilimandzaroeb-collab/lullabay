/// A user-written, local-only letter for later reading on this device.
class TimeCapsuleLetter {
  static const int storageVersion = 1;
  static final RegExp _safeId = RegExp(r'^[a-zA-Z0-9_-]{1,80}$');

  final String id;
  final String title;
  final String body;
  final String? recipientLabel;
  final DateTime createdAt;
  final DateTime readAt;
  final bool reminderEnabled;

  const TimeCapsuleLetter({
    required this.id,
    required this.title,
    required this.body,
    this.recipientLabel,
    required this.createdAt,
    required this.readAt,
    this.reminderEnabled = false,
  });

  bool get isValid =>
      _safeId.hasMatch(id) &&
      title.trim().isNotEmpty &&
      body.trim().isNotEmpty &&
      (recipientLabel == null || recipientLabel!.trim().length <= 100) &&
      readAt.isAfter(createdAt);

  TimeCapsuleLetter copyWith({bool? reminderEnabled}) => TimeCapsuleLetter(
    id: id,
    title: title,
    body: body,
    recipientLabel: recipientLabel,
    createdAt: createdAt,
    readAt: readAt,
    reminderEnabled: reminderEnabled ?? this.reminderEnabled,
  );

  Map<String, Object?> toJson() => {
    'version': storageVersion,
    'id': id,
    'title': title,
    'body': body,
    'recipientLabel': recipientLabel,
    'createdAt': createdAt.toIso8601String(),
    'readAt': readAt.toIso8601String(),
    'reminderEnabled': reminderEnabled,
  };

  factory TimeCapsuleLetter.fromJson(Object? value) {
    if (value is! Map<String, dynamic> ||
        value['version'] != storageVersion ||
        value['id'] is! String ||
        value['title'] is! String ||
        value['body'] is! String ||
        (value['recipientLabel'] != null &&
            value['recipientLabel'] is! String) ||
        value['createdAt'] is! String ||
        value['readAt'] is! String ||
        value['reminderEnabled'] is! bool) {
      throw const FormatException(
        'Nieprawidłowe dane listu do skrzynki czasu.',
      );
    }

    final letter = TimeCapsuleLetter(
      id: value['id'] as String,
      title: (value['title'] as String).trim(),
      body: value['body'] as String,
      recipientLabel: (value['recipientLabel'] as String?)?.trim(),
      createdAt: DateTime.parse(value['createdAt'] as String),
      readAt: DateTime.parse(value['readAt'] as String),
      reminderEnabled: value['reminderEnabled'] as bool,
    );
    if (!letter.isValid) {
      throw const FormatException(
        'Nieprawidłowe dane listu do skrzynki czasu.',
      );
    }
    return letter;
  }
}
