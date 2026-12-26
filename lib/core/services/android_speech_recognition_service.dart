import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Opens Android's system speech-recognition UI only after an explicit tap.
/// Audio and transcripts are not persisted by this service.
class AndroidSpeechRecognitionService {
  static const String _channelName = 'lullabay/voice_capture';

  final MethodChannel _channel;

  const AndroidSpeechRecognitionService({
    MethodChannel channel = const MethodChannel(_channelName),
  }) : _channel = channel;

  Future<List<String>?> recognizeOnce() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      throw const AndroidSpeechRecognitionException('UNSUPPORTED_PLATFORM');
    }

    try {
      final response = await _channel.invokeMethod<Object?>('recognizeFeeding');
      if (response == null) return null;
      if (response is! List) return const [];
      return response
          .whereType<String>()
          .map((result) => result.trim())
          .where((result) => result.isNotEmpty)
          .toList(growable: false);
    } on MissingPluginException {
      throw const AndroidSpeechRecognitionException('UNAVAILABLE');
    } on PlatformException catch (error) {
      throw AndroidSpeechRecognitionException(error.code);
    }
  }
}

class AndroidSpeechRecognitionException implements Exception {
  final String code;

  const AndroidSpeechRecognitionException(this.code);

  String get userMessage => switch (code) {
    'VOICE_RECOGNIZER_UNAVAILABLE' || 'UNAVAILABLE' =>
      'Usługa rozpoznawania mowy jest niedostępna na tym urządzeniu. Nic nie zapisano.',
    'UNSUPPORTED_PLATFORM' =>
      'Wpis głosowy jest dostępny tylko na Androidzie. Nic nie zapisano.',
    'BUSY' => 'Inne rozpoznawanie mowy jest już uruchomione. Nic nie zapisano.',
    _ => 'Rozpoznawanie mowy nie powiodło się. Nic nie zapisano.',
  };
}
