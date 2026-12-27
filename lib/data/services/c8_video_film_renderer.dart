import 'dart:io';

/// One local file in the order selected for a rendered film.
class C8VideoFilmInput {
  final String path;
  final int durationMilliseconds;

  const C8VideoFilmInput({
    required this.path,
    required this.durationMilliseconds,
  });
}

/// Renderer interface kept separate from Flutter/native code for domain tests.
abstract interface class C8VideoFilmRenderer {
  /// Returns a temporary local MP4; the project repository copies it into its
  /// private directory after verifying the source list has not changed.
  Future<File> render(List<C8VideoFilmInput> inputs);
}
