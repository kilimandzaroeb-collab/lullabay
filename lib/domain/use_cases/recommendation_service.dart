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

/// Dobór rekomendacji „Najważniejsze teraz” na podstawie profilu.
/// Profile etapowe używają dat i zainteresowań; tryb wiedzy ogólnej nie
/// zakłada etapu i uzupełnia pulę treściami do swobodnego odkrywania.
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
    if (profile.status.pausesPregnancyContent) return const [];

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
      case ProfileStatus.knowledge:
      case ProfileStatus.paused:
        // Bez aktywnego etapu nie tworzymy rekomendacji etapowych. W trybie
        // pauzy nie podsuwamy automatycznie materiałów z modułu ciąży.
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
        if (parentingStage != null) {
          for (final tip in parentingStage.tips) {
            if (tip.trim().isEmpty || result.any((item) => item.text == tip)) {
              continue;
            }
            result.add(Recommendation(
              text: tip,
              source: parentingStage.referenceBooks.isNotEmpty
                  ? parentingStage.referenceBooks.first
                  : parenting.firstReference,
              reason: profile.status == ProfileStatus.knowledge
                  ? 'Dopasowano do wybranej perspektywy.'
                  : 'Dopasowano do wybranej perspektywy i etapu.',
              moduleId: 'parenting',
            ));
            break;
          }
        }
      }
    }

    // 2) Rekomendacje z zainteresowań (uzupełnienie do limitu).
    for (final interest in profile.interests) {
      if (result.length >= maxRecommendations) break;
      final moduleId = interestModuleMap[interest];
      if (moduleId == null ||
          (profile.status.pausesPregnancyContent && moduleId == 'pregnancy')) {
        continue;
      }
      final content = modules[moduleId];
      if (content == null || content.stages.isEmpty) continue;
      final reason = 'na podstawie zainteresowania: $interest';
      final recommendation = profile.status == ProfileStatus.baby &&
              profile.birthDate != null
          ? _recommendationFromStage(
              stageForAgeMonths(
                content,
                PregnancyCalculator.fromBirthDate(profile.birthDate!).months,
              ),
              moduleId: moduleId,
              reason: reason,
              fallbackSource: content.firstReference,
            )
          : _firstRecommendationFromModule(
              content,
              moduleId: moduleId,
              reason: reason,
            );
      if (recommendation == null ||
          result.any((item) => item.text == recommendation.text)) {
        continue;
      }
      result.add(recommendation);
    }

    // A general-knowledge profile has no current stage. If the user has not
    // selected interests (or has room after those selections), keep the
    // dashboard useful with clearly unanchored picks from the full catalog.
    if (profile.status.isGeneralMode && result.length < maxRecommendations) {
      for (final entry in modules.entries) {
        if (result.length >= maxRecommendations) break;
        if (profile.status.pausesPregnancyContent &&
            entry.key == 'pregnancy') {
          continue;
        }
        final recommendation = _firstRecommendationFromModule(
          entry.value,
          moduleId: entry.key,
          reason: 'Propozycja do swobodnego odkrywania w katalogu Wiedza.',
        );
        if (recommendation == null ||
            result.any((item) => item.text == recommendation.text)) {
          continue;
        }
        result.add(recommendation);
      }
    }

    return result;
  }

  static Recommendation? _firstRecommendationFromModule(
    ModuleContent content, {
    required String moduleId,
    required String reason,
  }) {
    for (final stage in content.stages) {
      final recommendation = _recommendationFromStage(
        stage,
        moduleId: moduleId,
        reason: reason,
        fallbackSource: content.firstReference,
      );
      if (recommendation != null) return recommendation;
    }
    return null;
  }

  static Recommendation? _recommendationFromStage(
    ModuleStageContent? stage, {
    required String moduleId,
    required String reason,
    required String fallbackSource,
  }) {
    if (stage == null) return null;
    for (final rawTip in stage.tips) {
      final tip = rawTip.trim();
      if (tip.isEmpty) continue;
      return Recommendation(
        text: tip,
        source: stage.referenceBooks.isNotEmpty
            ? stage.referenceBooks.first
            : fallbackSource,
        reason: reason,
        moduleId: moduleId,
      );
    }
    return null;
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
    if (content.stages.isEmpty || months < 0) return null;
    for (final stage in content.stages) {
      final range = _parseRange(stage.ageRange);
      if (range != null && months >= range.$1 && months < range.$2) {
        return stage;
      }
    }
    // Do not present the final available range as age-matched content after
    // the library's documented range has ended.
    return null;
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
