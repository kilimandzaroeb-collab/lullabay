import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Small Android bridge for refreshing or requesting the optional care widget.
/// The data itself remains in the existing local care-entry store.
class CareWidgetPlatformBridge {
  static const String _channelName = 'lullabay/care_widget';

  final MethodChannel _channel;

  const CareWidgetPlatformBridge({
    MethodChannel channel = const MethodChannel(_channelName),
  }) : _channel = channel;

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<void> refreshWidget() async {
    if (!_isAndroid) return;
    try {
      await _channel.invokeMethod<void>('refresh');
    } on MissingPluginException {
      // Unit tests and unsupported Android shells can omit the native receiver.
    } on PlatformException {
      // A widget refresh must never block saving or editing the local care log.
    }
  }

  /// Requests the system's add-widget confirmation when the launcher supports it.
  /// Returns false when the platform/launcher cannot start that flow.
  Future<bool> requestPinWidget() async {
    if (!_isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>('requestPinWidget') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}
