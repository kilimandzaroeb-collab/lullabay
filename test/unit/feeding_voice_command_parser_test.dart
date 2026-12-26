import 'package:test/test.dart';

import 'package:lullabay/core/utils/feeding_voice_command_parser.dart';

void main() {
  group('FeedingVoiceCommandParser', () {
    test('accepts only the short supported Polish commands', () {
      expect(
        FeedingVoiceCommandParser.match(['Zapisz karmienie.']),
        'zapisz karmienie',
      );
      expect(
        FeedingVoiceCommandParser.match(['nie', 'Dodaj karmienie teraz!']),
        'dodaj karmienie teraz',
      );
    });

    test('normalizes repeated whitespace and punctuation', () {
      expect(
        FeedingVoiceCommandParser.match(['  ZAPISZ   karmienie,  ']),
        'zapisz karmienie',
      );
    });

    test(
      'rejects extra details instead of guessing a feeding method or amount',
      () {
        expect(
          FeedingVoiceCommandParser.match(['zapisz karmienie piersią']),
          isNull,
        );
        expect(
          FeedingVoiceCommandParser.match(['zapisz karmienie 120 mililitrów']),
          isNull,
        );
        expect(FeedingVoiceCommandParser.match(['zapisz sen']), isNull);
        expect(FeedingVoiceCommandParser.match(const []), isNull);
      },
    );
  });
}
