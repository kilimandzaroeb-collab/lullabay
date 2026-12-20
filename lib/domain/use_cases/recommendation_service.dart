import '../../data/models/user_profile.dart';
import '../../data/sources/module_json_loader.dart';
import 'pregnancy_calculator.dart';

/// Jedna rekomendacja na dashboardzie — z treścią, źródłem i powodem pokazania.
///
/// Zgodnie z planem (sekcja 5.2): każda rekomendacja wskazuje, dlaczego
/// została pokazana, np. „na podstawie etapu" lub „na podstawie zainteresowania".
class Recommendation {
  final String text;

  /// Książka źródłowa (widoczna wiarygodność treści).
  final String source;

  /// Powód pokazania rekomendacji.
  final String reason;

  /// Moduł, do którego prowadzi rekomendacja.
  final String moduleId;

  const Recommendation({
    required this.text,
    required this.source,
    required this.reason,
    required this.moduleId,
  });
}

/// Dobór rekomendacji „Najważniejsze teraz" na podstawie profilu:
/// najpierw etap (tydzień ciąży / wiek dziecka), potem zainteresowania.
/// Treści pochodzą wyłącznie z książek (assets/data/*.json).
class RecommendationService {
  static const int maxRecommendations = 3;

  /// Mapowanie zainteresowań z profilu na moduły.
  static const Map<String, String> interestModuleMap = {
    'Sen dziecka': 'sleep',
    'Karmienie piersią': 'nutrition',
    'Żywienie': 'nutrition',
    'Rozwój dziecka': 'development',
    'Zabawy i Montessori': 'play',
    'Przygotowanie do porodu': 'pregnancy',
    'Aktywność fizyczna': 'pregnancy',
    'Relacje i komunikacja': 'parenting',
    'Wsparcie partnerki i rola ojca': 'parenting',
  };

  static List<Recommendation> forProfile(
    UserProfile profile,
    Map<String, ModuleContent> modules,
  ) {
    final result = <Recommendation>[];

    // 1) Rekomendacje etapowe (najważniejsze).
    switch (profile.status) {
      case ProfileStatus.pregnancy:
        final content = modules['pregnancy'];
        if (profile.dueDate != null && content != null) {
          final info = PregnancyCalculator.fromDueDate(profile.dueDate!);
          final stage = stageForWeek(content, info.week);
          if (stage != null) {
            for (final tip in stage.tips.take(2)) {
              result.add(Recommendation(
                text: tip,
                source: content.firstReference,
                reason: 'na podstawie etapu: ${info.weekDayLabel}',
                moduleId: 'pregnancy',
              ));
            }
          }
        }
        break;
      case ProfileStatus.baby:
        final content = modules['development'];
        if (profile.birthDate != null && content != null) {
          final age = PregnancyCalculator.fromBirthDate(profile.birthDate!);
          final stage = stageForAgeMonths(content, age.months);
          if (stage != null) {
            for (final tip in stage.tips.take(2)) {
              result.add(Recommendation(
                text: tip,
                source: content.firstReference,
                reason: 'na podstawie wieku: ${age.label}',
                moduleId: 'development',
              ));
            }
          }
        }
        break;
      case ProfileStatus.planning:
        final content = modules['pregnancy'];
        if (content != null && content.stages.isNotEmpty) {
          for (final tip in content.stages.first.tips.take(2)) {
            result.add(Recommendation(
              text: tip,
              source: content.firstReference,
              reason: 'na podstawie etapu: planowanie',
              moduleId: 'pregnancy',
            ));
          }
        }
        break;
    }

    // Dla perspektywy mężczyzny lub ról taty wyróżniamy istniejący materiał
    // o wspólnym rodzicielstwie, wsparciu partnerki i relacji z dzieckiem.
    if (profile.shouldHighlightCoParentingContent &&
        result.length < maxRecommendations) {
      final parenting = modules['parenting'];
      if (parenting != null && parenting.stages.isNotEmpty) {
        final parentingStage = profile.status == ProfileStatus.baby &&
                profile.birthDate != null
            ? stageForAgeMonths(
                parenting,
                PregnancyCalculator.fromBirthDate(profile.birthDate!).months,
              )
            : parenting.stages.first;
        final stage = parentingStage ?? parenting.stages.first;
        for (final tip in stage.tips) {
          if (tip.trim().isEmpty || result.any((item) => item.text == tip)) {
            continue;
          }
          result.add(Recommendation(
            text: tip,
            source: stage.referenceBooks.isNotEmpty
                ? stage.referenceBooks.first
                : parenting.firstReference,
            reason: 'Dopasowano do wybranej perspektywy i etapu.',
            moduleId: 'parenting',
          ));
          break;
        }
      }
    }

    // 2) Rekomendacje z zainteresowań (uzupełnienie do limitu).
    for (final interest in profile.interests) {
      if (result.length >= maxRecommendations) break;
      final moduleId = interestModuleMap[interest];
      if (moduleId == null) continue;
      final content = modules[moduleId];
      if (content == null || content.stages.isEmpty) continue;
      final tip = content.stages.first.tips.first;
      if (result.any((r) => r.text == tip)) continue;
      result.add(Recommendation(
        text: tip,
        source: content.firstReference,
        reason: 'na podstawie zainteresowania: $interest',
        moduleId: moduleId,
      ));
    }

    return result;
  }

  /// Etap ciąży dla danego tygodnia (weekRange typu "1-12").
  static ModuleStageContent? stageForWeek(ModuleContent content, int week) {
    if (content.stages.isEmpty) return null;
    for (final stage in content.stages) {
      final range = _parseRange(stage.weekRange);
      if (range != null && week >= range.$1 && week <= range.$2) {
        return stage;
      }
    }
    // Poza zakresem (np. po 40. tygodniu) — ostatni etap.
    return content.stages.last;
  }

  /// Etap rozwoju dla wieku w miesiącach (ageRange typu "0-3 miesiące").
  static ModuleStageContent? stageForAgeMonths(
    ModuleContent content,
    int months,
  ) {
    if (content.stages.isEmpty) return null;
    for (final stage in content.stages) {
      final range = _parseRange(stage.ageRange);
      if (range != null && months >= range.$1 && months < range.$2) {
        return stage;
      }
    }
    return content.stages.last;
  }

  /// Parsuje "1-12" / "0-3 miesiące" → (1, 12) / (0, 3). Null przy braku formatu.
  static (int, int)? _parseRange(String? text) {
    if (text == null) return null;
    final match = RegExp(r'(\d+)\s*-\s*(\d+)').firstMatch(text);
    if (match == null) return null;
    final start = int.tryParse(match.group(1)!);
    final end = int.tryParse(match.group(2)!);
    if (start == null || end == null) return null;
    return (start, end);
  }
}
