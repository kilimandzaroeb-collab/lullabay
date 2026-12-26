import 'package:flutter_test/flutter_test.dart';
import 'package:lullabay/data/models/parent_voice_story.dart';

void main() {
  final createdAt = DateTime.utc(2026, 12, 12, 9, 30);

  ParentVoiceStory makeStory({
    String id = 'story_123',
    String audioFileName = 'story_story_123.m4a',
    String title = 'Leśna wyprawa',
    String storyText = 'Dawno, dawno temu…',
  }) => ParentVoiceStory(
    id: id,
    title: title,
    storyText: storyText,
    audioFileName: audioFileName,
    createdAt: createdAt,
    durationMilliseconds: 125000,
  );

  test('serializes and restores a valid local story', () {
    final story = makeStory();

    expect(story.isValid, isTrue);
    expect(story.duration, const Duration(minutes: 2, seconds: 5));
    expect(ParentVoiceStory.fromJson(story.toJson()).toJson(), story.toJson());
  });

  test('rejects unsupported versions and path-like filenames', () {
    final json = makeStory().toJson()..['version'] = 2;
    expect(() => ParentVoiceStory.fromJson(json), throwsFormatException);

    final unsafeJson = makeStory(audioFileName: '../story.m4a').toJson();
    expect(() => ParentVoiceStory.fromJson(unsafeJson), throwsFormatException);
  });

  test('rejects empty title, script, and non-positive duration', () {
    expect(makeStory(title: '  ').isValid, isFalse);
    expect(makeStory(storyText: ' ').isValid, isFalse);
    expect(
      ParentVoiceStory(
        id: 'a',
        title: 'Tytuł',
        storyText: 'Tekst',
        audioFileName: 'story_a.m4a',
        createdAt: createdAt,
        durationMilliseconds: 0,
      ).isValid,
      isFalse,
    );
  });
}
