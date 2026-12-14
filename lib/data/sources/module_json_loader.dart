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
  final List<String> tips;

  const ModuleStageContent({
    this.weekRange,
    this.ageRange,
    required this.title,
    required this.content,
    required this.tips,
  });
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

  /// Pierwsza książka źródłowa modułu (do podpisów rekomendacji).
  String get firstReference =>
      referenceBooks.isNotEmpty ? referenceBooks.first : 'Lullabay';
}

/// Ładowanie treści modułów z plików JSON (offline, z assets).
class ModuleJsonLoader {
  Future<ModuleContent> load(String moduleId) async {
    final raw =
        await rootBundle.loadString('assets/data/module_$moduleId.json');
    final json = jsonDecode(raw) as Map<String, dynamic>;

    final references = (json['references'] as List<dynamic>?)
            ?.map((r) => (r as Map<String, dynamic>)['book']?.toString() ?? '')
            .where((b) => b.isNotEmpty)
            .toList() ??
        [];

    final stages = (json['stages'] as List<dynamic>?)
            ?.map((s) {
              final m = s as Map<String, dynamic>;
              return ModuleStageContent(
                weekRange: m['weekRange']?.toString(),
                ageRange: m['ageRange']?.toString(),
                title: m['title']?.toString() ?? '',
                content: m['content']?.toString() ?? '',
                tips: (m['tips'] as List<dynamic>?)
                        ?.map((t) => t.toString())
                        .toList() ??
                    [],
              );
            })
            .toList() ??
        [];

    return ModuleContent(
      moduleId: json['moduleId']?.toString() ?? moduleId,
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      referenceBooks: references,
      stages: stages,
    );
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
