/// Safe, user-facing error from local video capture/validation.
class C8VideoCaptureException implements Exception {
  final String message;
  const C8VideoCaptureException(this.message);

  @override
  String toString() => message;
}
