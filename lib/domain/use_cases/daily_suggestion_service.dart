import '../../data/models/content_library.dart';
import '../../data/models/user_profile.dart';
import '../../data/sources/module_json_loader.dart';
import 'pregnancy_calculator.dart';
import 'recommendation_service.dart';

/// Jedna krótka, lokalna wskazówka prowadząca do pełnego materiału.
class DailySuggestion {
  final ArticleReference article;
  final String moduleTitle;
  final String stageTitle;
  final String scope;
  final String text;
  final String source;
  final String reason;

  const DailySuggestion({
    required this.article,
    required this.moduleTitle,
    required this.stageTitle,
    required this.scope,
    required this.text,
    required this.source,
    required this.reason,
  });
}

/// Dobiera wskazówkę offline na podstawie etapu, zainteresowań i wyciszeń.
class DailySuggestionService {
  static DailySuggestion? forProfile({
    required UserProfile profile,
    required Map<String, ModuleContent> modules,
    required DateTime date,
    Set<String> mutedTopicIds = const <String>{},
  }) {
    final candidates = <DailySuggestion>[];
    for (final moduleId in _preferredModuleIds(profile)) {
      if (mutedTopicIds.contains(moduleId)) continue;
      final module = modules[moduleId];
      if (module == null) continue;
      final stageIndex = _stageIndex(
        profile,
        moduleId,
        module,
        asOf: date,
      );
      if (stageIndex == null ||
          stageIndex < 0 ||
          stageIndex >= module.stages.length) {
        continue;
      }
      final stage = module.stages[stageIndex];
      final tips = stage.tips.map((tip) => tip.trim()).where((tip) => tip.isNotEmpty);
      for (final tip in tips) {
        candidates.add(DailySuggestion(
          article: ArticleReference(moduleId: moduleId, stageIndex: stageIndex),
          moduleTitle: module.title,
          stageTitle: stage.title,
          scope: _scope(
            stage,
            previewForUpcomingStage: profile.status != ProfileStatus.baby &&
                stage.ageRange != null,
          ),
          text: tip,
          source: stage.referenceBooks.isNotEmpty
              ? stage.referenceBooks.join(' • ')
              : module.firstReference,
          reason: _reason(profile, moduleId),
        ));
      }
    }
    if (candidates.isEmpty) return null;

    final dayNumber = DateTime.utc(date.year, date.month, date.day)
        .difference(DateTime.utc(2020, 1, 1))
        .inDays;
    return candidates[dayNumber.abs() % candidates.length];
  }

  static List<String> _preferredModuleIds(UserProfile profile) {
    final selectedModules = <String>[];
    for (final interest in profile.interests) {
      final moduleId = RecommendationService.interestModuleMap[interest];
      if (moduleId != null && !selectedModules.contains(moduleId)) {
        selectedModules.add(moduleId);
      }
    }

    List<String> unique(List<String> ids) => ids.toSet().toList();
    final perspectiveModules = profile.shouldHighlightCoParentingContent
        ? const ['parenting']
        : const <String>[];

    switch (profile.status) {
      case ProfileStatus.pregnancy:
      case ProfileStatus.planning:
        return unique([
          'pregnancy',
          ...perspectiveModules,
          ...selectedModules,
        ]);
      case ProfileStatus.baby:
        final defaults = selectedModules.isEmpty
            ? const ['development', 'sleep', 'nutrition', 'parenting', 'play']
            : const ['development'];
        return unique([
          ...selectedModules,
          ...defaults,
          ...perspectiveModules,
        ]);
    }
  }

  static int? _stageIndex(
    UserProfile profile,
    String moduleId,
    ModuleContent module, {
    required DateTime asOf,
  }) {
    if (module.stages.isEmpty) return null;
    final pregnancyStageIndices = [
      for (var i = 0; i < module.stages.length; i++)
        if (module.stages[i].weekRange != null) i,
    ];
    final ageStageIndices = [
      for (var i = 0; i < module.stages.length; i++)
        if (module.stages[i].ageRange != null) i,
    ];

    if (profile.status == ProfileStatus.pregnancy ||
        profile.status == ProfileStatus.planning) {
      if (pregnancyStageIndices.isNotEmpty) {
        if (profile.status == ProfileStatus.planning || profile.dueDate == null) {
          return pregnancyStageIndices.first;
        }
        final info = PregnancyCalculator.fromDueDate(profile.dueDate!, now: asOf);
        final week = info.week.clamp(1, 40).toInt();
        final selectedStage = RecommendationService.stageForWeek(module, week);
        return selectedStage == null ? null : module.stages.indexOf(selectedStage);
      }

      // A selected baby-care topic can be useful to explore ahead of time,
      // but it is labelled as upcoming content rather than the current stage.
      final isSelectedInterest = profile.interests.any(
            (interest) =>
                RecommendationService.interestModuleMap[interest] == moduleId,
          ) ||
          (moduleId == 'parenting' &&
              profile.shouldHighlightCoParentingContent);
      return isSelectedInterest && ageStageIndices.isNotEmpty
          ? ageStageIndices.first
          : null;
    }

    if (ageStageIndices.isEmpty) return null;
    if (profile.birthDate == null) return ageStageIndices.first;
    final age = PregnancyCalculator.fromBirthDate(profile.birthDate!, now: asOf);
    final selectedStage = RecommendationService.stageForAgeMonths(module, age.months);
    return selectedStage == null ? null : module.stages.indexOf(selectedStage);
  }

  static String _scope(
    ModuleStageContent stage, {
    required bool previewForUpcomingStage,
  }) {
    if (stage.weekRange != null) {
      return 'Ciąża • tygodnie ${stage.weekRange!.replaceAll('-', '–')}';
    }
    final ageRange = stage.ageRange ?? 'zakres wieku niepodany';
    return previewForUpcomingStage
        ? 'Dziecko • $ageRange (do poznania z wyprzedzeniem)'
        : 'Dziecko • $ageRange';
  }

  static String _reason(UserProfile profile, String moduleId) {
    String? matchedInterest;
    for (final interest in profile.interests) {
      if (RecommendationService.interestModuleMap[interest] == moduleId) {
        matchedInterest = interest;
        break;
      }
    }
    final roleContext = _roleContext(profile.role);
    if (matchedInterest != null) {
      if (profile.status != ProfileStatus.baby && moduleId != 'pregnancy') {
        return 'Wybrano na podstawie zainteresowania „$matchedInterest”; '
            'materiał można poznać z wyprzedzeniem.';
      }
      return 'Dopasowano do etapu$roleContext i tematu „$matchedInterest”.';
    }
    if (moduleId == 'parenting' &&
        profile.shouldHighlightCoParentingContent &&
        profile.status != ProfileStatus.baby) {
      return 'Wybrano do poznania z wyprzedzeniem na podstawie Twojej perspektywy.';
    }
    switch (profile.status) {
      case ProfileStatus.pregnancy:
        return 'Dopasowano do aktualnego tygodnia ciąży$roleContext.';
      case ProfileStatus.baby:
        return 'Dopasowano do wieku dziecka$roleContext.';
      case ProfileStatus.planning:
        return 'Dopasowano do etapu przygotowań$roleContext.';
    }
  }

  static String _roleContext(ProfileRole? role) {
    switch (role) {
      case ProfileRole.pregnantPerson:
        return ' i Twojej roli osoby w ciąży';
      case ProfileRole.planningPerson:
        return ' i Twojej roli osoby planującej ciążę';
      case ProfileRole.expectantFather:
        return ' i Twojej roli przyszłego taty';
      case ProfileRole.mother:
        return ' i Twojej roli mamy';
      case ProfileRole.father:
        return ' i Twojej roli taty';
      case ProfileRole.partner:
        return ' i Twojej roli partnera lub partnerki';
      case ProfileRole.caregiver:
        return ' i Twojej roli opiekuna lub opiekunki';
      case ProfileRole.supportingPerson:
        return ' i Twojej roli osoby wspierającej';
      case ProfileRole.other:
      case ProfileRole.preferNotToSay:
      case null:
        return '';
    }
  }
}
