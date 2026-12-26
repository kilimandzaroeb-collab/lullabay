import '../models/time_capsule_letter.dart';

typedef TimeCapsuleRootPathProvider = Future<String> Function();

/// Web builds do not claim durable, private letter storage in this first slice.
class TimeCapsuleLetterRepository {
  TimeCapsuleLetterRepository({TimeCapsuleRootPathProvider? rootPathProvider});

  bool get isSupported => false;

  Future<List<TimeCapsuleLetter>> list() async => const [];

  Future<void> add(TimeCapsuleLetter letter) => Future.error(
    UnsupportedError('Skrzynka czasu nie jest dostępna w przeglądarce.'),
  );

  Future<void> update(TimeCapsuleLetter letter) => Future.error(
    UnsupportedError('Skrzynka czasu nie jest dostępna w przeglądarce.'),
  );

  Future<void> delete(String id) => Future.error(
    UnsupportedError('Skrzynka czasu nie jest dostępna w przeglądarce.'),
  );
}
