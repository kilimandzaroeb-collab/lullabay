import 'dart:convert';

import 'package:flutter/services.dart';

/// Treść jednego etapu modułu (np. trymestr ciąży, przedział wieku dziecka).
class ModuleStageContent {
  /// Zakres tygodni ciąży, np. "1-12" (tylko moduł ciąży).
  final String? weekRange;

  /// Zakres wieku dziecka, np. "0-3 miesiące" (pozostałe moduły).
  final String? ageRange;

  final String title;
  final String content;

  /// Opcjonalne, wyodrębnione informacje o zmianach w ciele.
  final List<String> bodyChanges;

  /// Krótkie fakty/obserwacje zapisane w materiałach źródłowych.
  final List<String> curiosities;

  /// Źródła konkretnego etapu; pusta lista oznacza źródła całego modułu.
  final List<String> referenceBooks;

  final List<String> tips;

  const ModuleStageContent({
    this.weekRange,
    this.ageRange,
    required this.title,
    required this.content,
    this.bodyChanges = const <String>[],
    this.curiosities = const <String>[],
    this.referenceBooks = const <String>[],
    required this.tips,
  });

  factory ModuleStageContent.fromJson(Map<String, dynamic> json) {
    return ModuleStageContent(
      weekRange: json['weekRange']?.toString(),
      ageRange: json['ageRange']?.toString(),
      title: json['title']?.toString() ?? '',
      content: json['content']?.toString() ?? '',
      bodyChanges: _readStringList(json['bodyChanges']),
      curiosities: _readStringList(json['curiosities']),
      referenceBooks: _readReferences(json['references']),
      tips: _readStringList(json['tips']),
    );
  }
}

/// Treść modułu wczytana z `assets/data/module_<id>.json`.
class ModuleContent {
  final String moduleId;
  final String title;
  final String description;

  /// Tytuły książek źródłowych (z sekcji references).
  final List<String> referenceBooks;

  final List<ModuleStageContent> stages;

  const ModuleContent({
    required this.moduleId,
    required this.title,
    required this.description,
    required this.referenceBooks,
    required this.stages,
  });

  factory ModuleContent.fromJson(
    Map<String, dynamic> json, {
    required String fallbackModuleId,
  }) {
    final rawStages = json['stages'];
    final stages = <ModuleStageContent>[];
    if (rawStages is List) {
      for (final rawStage in rawStages) {
        if (rawStage is Map) {
          stages.add(
            ModuleStageContent.fromJson(Map<String, dynamic>.from(rawStage)),
          );
        }
      }
    }

    return ModuleContent(
      moduleId: json['moduleId']?.toString() ?? fallbackModuleId,
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      referenceBooks: _readReferences(json['references']),
      stages: stages,
    );
  }

  /// Pierwsza książka źródłowa modułu (do podpisów rekomendacji).
  String get firstReference =>
      referenceBooks.isNotEmpty ? referenceBooks.first : 'Lullabay';
}

List<String> _readStringList(Object? value) {
  if (value is! List) return const <String>[];
  return value
      .whereType<String>()
      .map((item) => item.trim())
      .where((item) => item.isNotEmpty)
      .toList(growable: false);
}

List<String> _readReferences(Object? value) {
  if (value is! List) return const <String>[];
  final references = <String>[];
  for (final reference in value) {
    String? title;
    if (reference is Map) {
      title = reference['book']?.toString() ??
          reference['title']?.toString();
    } else if (reference is String) {
      title = reference;
    }
    final normalized = title?.trim();
    if (normalized != null && normalized.isNotEmpty) {
      references.add(normalized);
    }
  }
  return references.toList(growable: false);
}

/// Ładowanie treści modułów z plików JSON (offline, z assets).
class ModuleJsonLoader {
  Future<ModuleContent> load(String moduleId) async {
    final raw =
        await rootBundle.loadString('assets/data/module_$moduleId.json');
    final json = Map<String, dynamic>.from(jsonDecode(raw) as Map);
    return ModuleContent.fromJson(json, fallbackModuleId: moduleId);
  }

  /// Wczytuje treść wszystkich podanych modułów (klucz: moduleId).
  Future<Map<String, ModuleContent>> loadAll(List<String> moduleIds) async {
    final result = <String, ModuleContent>{};
    for (final id in moduleIds) {
      result[id] = await load(id);
    }
    return result;
  }
}
