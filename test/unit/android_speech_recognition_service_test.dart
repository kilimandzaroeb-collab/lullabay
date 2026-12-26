import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lullabay/core/services/android_speech_recognition_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('lullabay/voice_capture_test');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    debugDefaultTargetPlatformOverride = null;
  });

  test('returns trimmed non-empty recognition alternatives', () async {
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'recognizeFeeding');
      return ['  Zapisz karmienie. ', 7, '', 'dodaj karmienie'];
    });

    final result = await AndroidSpeechRecognitionService(
      channel: channel,
    ).recognizeOnce();

    expect(result, ['Zapisz karmienie.', 'dodaj karmienie']);
  });

  test(
    'keeps system-dialog cancellation distinct from an empty result',
    () async {
      messenger.setMockMethodCallHandler(channel, (_) async => null);

      final result = await AndroidSpeechRecognitionService(
        channel: channel,
      ).recognizeOnce();

      expect(result, isNull);
    },
  );

  test(
    'maps a missing Android recognizer to a safe user-facing error',
    () async {
      messenger.setMockMethodCallHandler(channel, (_) async {
        throw PlatformException(code: 'VOICE_RECOGNIZER_UNAVAILABLE');
      });

      await expectLater(
        AndroidSpeechRecognitionService(channel: channel).recognizeOnce(),
        throwsA(
          isA<AndroidSpeechRecognitionException>().having(
            (error) => error.userMessage,
            'userMessage',
            contains('niedostępna'),
          ),
        ),
      );
    },
  );
}
