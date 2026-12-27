/// Local-only project state for C8: one short clip per local calendar date.
///
/// Media files stay inside the app's private files directory. The manifest
/// stores only app-generated file names, never external paths or URLs.
class C8VideoProject {
  final List<C8VideoClip> clips;
  final C8VideoFilmDraft? filmDraft;
  final bool birthdayDraftSuppressed;

  C8VideoProject({
    List<C8VideoClip> clips = const [],
    this.filmDraft,
    this.birthdayDraftSuppressed = false,
  }) : clips = List.unmodifiable(clips);

  int get totalStorageBytes => clips.fold<int>(
    filmDraft == null ? 0 : filmDraft!.sizeBytes,
    (total, clip) => total + clip.sizeBytes,
  );

  bool hasClipForLocalDate(String localDateKey) =>
      clips.any((clip) => clip.localDateKey == localDateKey);

  List<String> get orderedClipIds => clips.map((clip) => clip.id).toList();
}

class C8VideoClip {
  static const maximumDurationMilliseconds = 1000;

  final String id;
  final DateTime recordedAt;
  final String localDateKey;
  final String fileName;
  final int durationMilliseconds;
  final int sizeBytes;

  C8VideoClip({
    required this.id,
    required this.recordedAt,
    required this.localDateKey,
    required this.fileName,
    required this.durationMilliseconds,
    required this.sizeBytes,
  }) {
    if (id.isEmpty || !_isSafeToken(id)) {
      throw ArgumentError.value(id, 'id', 'Nieprawidłowy identyfikator klipu.');
    }
    if (!_isValidDateKey(localDateKey)) {
      throw ArgumentError.value(
        localDateKey,
        'localDateKey',
        'Nieprawidłowy lokalny dzień nagrania.',
      );
    }
    if (!_isSafeMediaFileName(fileName)) {
      throw ArgumentError.value(
        fileName,
        'fileName',
        'Nieprawidłowa nazwa lokalnego pliku.',
      );
    }
    if (durationMilliseconds < 1 ||
        durationMilliseconds > maximumDurationMilliseconds) {
      throw ArgumentError.value(
        durationMilliseconds,
        'durationMilliseconds',
        'Klip musi trwać od 1 do 1000 ms.',
      );
    }
    if (sizeBytes < 1) {
      throw ArgumentError.value(sizeBytes, 'sizeBytes', 'Pusty plik klipu.');
    }
  }

  factory C8VideoClip.fromJson(Map<String, dynamic> json) {
    return C8VideoClip(
      id: json['id'] as String,
      recordedAt: DateTime.parse(json['recordedAt'] as String),
      localDateKey: json['localDateKey'] as String,
      fileName: json['fileName'] as String,
      durationMilliseconds: (json['durationMilliseconds'] as num).toInt(),
      sizeBytes: (json['sizeBytes'] as num).toInt(),
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'recordedAt': recordedAt.toIso8601String(),
    'localDateKey': localDateKey,
    'fileName': fileName,
    'durationMilliseconds': durationMilliseconds,
    'sizeBytes': sizeBytes,
  };
}

class C8VideoFilmDraft {
  final String fileName;
  final DateTime createdAt;
  final List<String> sourceClipIds;
  final int sizeBytes;

  C8VideoFilmDraft({
    required this.fileName,
    required this.createdAt,
    required List<String> sourceClipIds,
    required this.sizeBytes,
  }) : sourceClipIds = List.unmodifiable(sourceClipIds) {
    if (!_isSafeMediaFileName(fileName)) {
      throw ArgumentError.value(
        fileName,
        'fileName',
        'Nieprawidłowa nazwa szkicu filmu.',
      );
    }
    if (sourceClipIds.isEmpty || sourceClipIds.any((id) => !_isSafeToken(id))) {
      throw ArgumentError.value(
        sourceClipIds,
        'sourceClipIds',
        'Szkic musi wskazywać zapisane klipy.',
      );
    }
    if (sizeBytes < 1) {
      throw ArgumentError.value(sizeBytes, 'sizeBytes', 'Pusty plik filmu.');
    }
  }

  factory C8VideoFilmDraft.fromJson(Map<String, dynamic> json) {
    return C8VideoFilmDraft(
      fileName: json['fileName'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      sourceClipIds: (json['sourceClipIds'] as List<dynamic>)
          .map((id) => id as String)
          .toList(),
      sizeBytes: (json['sizeBytes'] as num).toInt(),
    );
  }

  Map<String, Object?> toJson() => {
    'fileName': fileName,
    'createdAt': createdAt.toIso8601String(),
    'sourceClipIds': sourceClipIds,
    'sizeBytes': sizeBytes,
  };
}

bool _isSafeToken(String value) => RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(value);

bool _isValidDateKey(String value) =>
    RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value);

bool _isSafeMediaFileName(String value) =>
    RegExp(r'^[A-Za-z0-9_.-]+\.mp4$').hasMatch(value) && !value.contains('..');
