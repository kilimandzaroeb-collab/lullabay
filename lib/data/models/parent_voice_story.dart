/// A locally recorded narration. The app stores only user-entered metadata and
/// the audio file; it does not synthesize or clone a voice.
class ParentVoiceStory {
  static const int storageVersion = 1;
  static final RegExp _safeId = RegExp(r'^[a-zA-Z0-9_-]{1,80}$');
  static final RegExp _safeAudioFile = RegExp(
    r'^story_[a-zA-Z0-9_-]{1,80}\.m4a$',
  );

  final String id;
  final String title;
  final String storyText;
  final String audioFileName;
  final DateTime createdAt;
  final int durationMilliseconds;

  const ParentVoiceStory({
    required this.id,
    required this.title,
    required this.storyText,
    required this.audioFileName,
    required this.createdAt,
    required this.durationMilliseconds,
  });

  bool get isValid =>
      _safeId.hasMatch(id) &&
      title.trim().isNotEmpty &&
      storyText.trim().isNotEmpty &&
      _safeAudioFile.hasMatch(audioFileName) &&
      durationMilliseconds > 0;

  Duration get duration => Duration(milliseconds: durationMilliseconds);

  Map<String, Object?> toJson() => {
    'version': storageVersion,
    'id': id,
    'title': title,
    'storyText': storyText,
    'audioFileName': audioFileName,
    'createdAt': createdAt.toIso8601String(),
    'durationMilliseconds': durationMilliseconds,
  };

  factory ParentVoiceStory.fromJson(Object? value) {
    if (value is! Map<String, dynamic> ||
        value['version'] != storageVersion ||
        value['id'] is! String ||
        value['title'] is! String ||
        value['storyText'] is! String ||
        value['audioFileName'] is! String ||
        value['createdAt'] is! String ||
        value['durationMilliseconds'] is! int) {
      throw const FormatException('Nieprawidłowe dane nagrania bajki.');
    }

    final story = ParentVoiceStory(
      id: value['id'] as String,
      title: (value['title'] as String).trim(),
      storyText: value['storyText'] as String,
      audioFileName: value['audioFileName'] as String,
      createdAt: DateTime.parse(value['createdAt'] as String),
      durationMilliseconds: value['durationMilliseconds'] as int,
    );
    if (!story.isValid) {
      throw const FormatException('Nieprawidłowe dane nagrania bajki.');
    }
    return story;
  }
}
