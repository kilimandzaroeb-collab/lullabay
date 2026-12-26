import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../models/time_capsule_letter.dart';

typedef TimeCapsuleRootPathProvider = Future<String> Function();

/// Offline storage for letters, kept in the app's private documents directory.
class TimeCapsuleLetterRepository {
  static const _folderName = 'time_capsule_letters';
  static const _indexName = 'letters.json';
  static final RegExp _safeId = RegExp(r'^[a-zA-Z0-9_-]{1,80}$');

  final TimeCapsuleRootPathProvider _rootPathProvider;

  TimeCapsuleLetterRepository({TimeCapsuleRootPathProvider? rootPathProvider})
    : _rootPathProvider = rootPathProvider ?? _defaultRootPathProvider;

  bool get isSupported => true;

  static Future<String> _defaultRootPathProvider() async =>
      (await getApplicationDocumentsDirectory()).path;

  Future<Directory> _directory() async {
    final root = await _rootPathProvider();
    final separator = Platform.pathSeparator;
    final rootPath = root.endsWith(separator) ? root : '$root$separator';
    final directory = Directory('${rootPath}$_folderName');
    await directory.create(recursive: true);
    return directory;
  }

  Future<List<TimeCapsuleLetter>> list() async {
    final directory = await _directory();
    final index = _indexFile(directory);
    if (!await index.exists()) return const [];

    final decoded = jsonDecode(await index.readAsString());
    if (decoded is! List) {
      throw const FormatException('Nieprawidłowy indeks skrzynki czasu.');
    }
    final letters = decoded.map(TimeCapsuleLetter.fromJson).toList();
    letters.sort((a, b) => a.readAt.compareTo(b.readAt));
    return letters;
  }

  Future<void> add(TimeCapsuleLetter letter) async {
    if (!letter.isValid) throw ArgumentError.value(letter, 'letter');
    final letters = await list();
    if (letters.any((existing) => existing.id == letter.id)) {
      throw StateError('List o tym identyfikatorze już istnieje.');
    }
    await _writeIndex(await _directory(), [...letters, letter]);
  }

  Future<void> update(TimeCapsuleLetter letter) async {
    if (!letter.isValid) throw ArgumentError.value(letter, 'letter');
    final letters = await list();
    if (!letters.any((existing) => existing.id == letter.id)) {
      throw StateError('Nie znaleziono listu do aktualizacji.');
    }
    await _writeIndex(
      await _directory(),
      letters
          .map((existing) => existing.id == letter.id ? letter : existing)
          .toList(),
    );
  }

  Future<void> delete(String id) async {
    if (!_safeId.hasMatch(id)) throw ArgumentError.value(id, 'id');
    final letters = await list();
    await _writeIndex(
      await _directory(),
      letters.where((letter) => letter.id != id).toList(),
    );
  }

  File _indexFile(Directory directory) =>
      File('${directory.path}${Platform.pathSeparator}$_indexName');

  Future<void> _writeIndex(
    Directory directory,
    List<TimeCapsuleLetter> letters,
  ) async {
    final index = _indexFile(directory);
    final temp = File('${index.path}.tmp');
    await temp.writeAsString(
      jsonEncode(letters.map((letter) => letter.toJson()).toList()),
      flush: true,
    );

    if (Platform.isWindows && await index.exists()) {
      final backup = File('${index.path}.bak');
      if (await backup.exists()) await backup.delete();
      await index.rename(backup.path);
      try {
        await temp.rename(index.path);
        if (await backup.exists()) await backup.delete();
      } catch (_) {
        if (await index.exists()) await index.delete();
        if (await backup.exists()) await backup.rename(index.path);
        rethrow;
      }
    } else {
      await temp.rename(index.path);
    }
  }
}
