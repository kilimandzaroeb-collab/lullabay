import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../models/parent_voice_story.dart';

typedef ParentVoiceStoryRootPathProvider = Future<String> Function();

/// Private, app-local storage for parent-recorded story audio and its index.
class ParentVoiceStoryRepository {
  static const _folderName = 'parent_voice_stories';
  static const _indexName = 'stories.json';
  static final RegExp _safeId = RegExp(r'^[a-zA-Z0-9_-]{1,80}$');
  static final RegExp _safeAudioFile = RegExp(
    r'^story_[a-zA-Z0-9_-]{1,80}\.m4a$',
  );

  final ParentVoiceStoryRootPathProvider _rootPathProvider;

  ParentVoiceStoryRepository({
    ParentVoiceStoryRootPathProvider? rootPathProvider,
  }) : _rootPathProvider = rootPathProvider ?? _defaultRootPathProvider;

  bool get isSupported => true;

  static Future<String> _defaultRootPathProvider() async =>
      (await getApplicationDocumentsDirectory()).path;

  static String audioFileNameForId(String id) {
    if (!_safeId.hasMatch(id)) throw ArgumentError.value(id, 'id');
    return 'story_$id.m4a';
  }

  Future<Directory> _directory() async {
    final root = await _rootPathProvider();
    final separator = Platform.pathSeparator;
    final rootPath = root.endsWith(separator) ? root : '$root$separator';
    final directory = Directory('${rootPath}$_folderName');
    await directory.create(recursive: true);
    return directory;
  }

  Future<List<ParentVoiceStory>> list() async {
    final directory = await _directory();
    final index = File('${directory.path}${Platform.pathSeparator}$_indexName');
    if (!await index.exists()) return const [];

    final decoded = jsonDecode(await index.readAsString());
    if (decoded is! List) {
      throw const FormatException('Nieprawidłowy indeks nagrań.');
    }
    final stories = decoded.map(ParentVoiceStory.fromJson).toList();
    stories.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return stories;
  }

  Future<String> pathForRecording(String id) async {
    final fileName = audioFileNameForId(id);
    final directory = await _directory();
    return _audioFile(directory, fileName).path;
  }

  Future<void> add(ParentVoiceStory story) async {
    if (!story.isValid) throw ArgumentError.value(story, 'story');
    final directory = await _directory();
    final audioFile = _audioFile(directory, story.audioFileName);
    if (!await audioFile.exists() || await audioFile.length() == 0) {
      throw StateError('Nie znaleziono poprawnego pliku nagrania.');
    }
    final stories = await list();
    if (stories.any((entry) => entry.id == story.id)) {
      throw StateError('Nagranie o tym identyfikatorze już istnieje.');
    }
    await _writeIndex(directory, [...stories, story]);
  }

  Future<String> audioPath(ParentVoiceStory story) async {
    if (!story.isValid) throw ArgumentError.value(story, 'story');
    final file = _audioFile(await _directory(), story.audioFileName);
    if (!await file.exists() || await file.length() == 0) {
      throw StateError('Plik nagrania nie istnieje lub jest pusty.');
    }
    return file.path;
  }

  Future<void> delete(ParentVoiceStory story) async {
    if (!story.isValid) throw ArgumentError.value(story, 'story');
    final directory = await _directory();
    final audioFile = _audioFile(directory, story.audioFileName);
    if (await audioFile.exists()) await audioFile.delete();

    final stories = await list();
    final remaining = stories.where((entry) => entry.id != story.id).toList();
    await _writeIndex(directory, remaining);
  }

  /// Removes an abandoned recording if saving its metadata failed.
  Future<void> discardUnindexedAudio(String fileName) async {
    if (!_safeAudioFile.hasMatch(fileName)) {
      throw ArgumentError.value(fileName, 'fileName');
    }
    final file = _audioFile(await _directory(), fileName);
    if (await file.exists()) await file.delete();
  }

  File _audioFile(Directory directory, String fileName) {
    if (!_safeAudioFile.hasMatch(fileName)) {
      throw ArgumentError.value(fileName, 'fileName');
    }
    return File('${directory.path}${Platform.pathSeparator}$fileName');
  }

  Future<void> _writeIndex(
    Directory directory,
    List<ParentVoiceStory> stories,
  ) async {
    final separator = Platform.pathSeparator;
    final index = File('${directory.path}$separator$_indexName');
    final temp = File('${index.path}.tmp');
    await temp.writeAsString(
      jsonEncode(stories.map((story) => story.toJson()).toList()),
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
