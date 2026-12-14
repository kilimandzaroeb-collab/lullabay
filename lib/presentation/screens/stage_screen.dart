import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:lullabay/core/animations/lullabay_animations.dart';
import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/typography.dart';
import 'package:lullabay/core/providers/profile_providers.dart';
import 'package:lullabay/data/models/user_profile.dart';
import 'package:lullabay/data/sources/module_json_loader.dart';
import 'package:lullabay/domain/use_cases/pregnancy_calculator.dart';
import 'package:lullabay/domain/use_cases/recommendation_service.dart';
import 'package:lullabay/presentation/widgets/stage_summary_card.dart';

const _stageModuleIds = [
  'pregnancy',
  'development',
  'sleep',
  'nutrition',
  'parenting',
  'play',
];

/// Treści do osi czasu są ładowane lokalnie z assets — ekran działa offline.
final stageContentProvider =
    FutureProvider<Map<String, ModuleContent>>((ref) async {
  return ModuleJsonLoader().loadAll(_stageModuleIds);
});

/// Widok „Etap” — nawigacja po tygodniach ciąży lub miesiącach życia dziecka.
///
/// Selektor pozwala wracać do wcześniejszych i podglądać kolejne okresy.
/// Ekran pokazuje dokładny zakres, jaki rzeczywiście znajduje się w JSON-ach;
/// nie udaje, że dostępne treści są osobnym opisem każdego tygodnia.
class StageScreen extends ConsumerWidget {
  const StageScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(userProfileProvider);
    final contentAsync = ref.watch(stageContentProvider);

    return Scaffold(
      backgroundColor: LullabayColors.sand,
      body: SafeArea(
        child: profileAsync.when(
          data: (profile) {
            if (profile == null) {
              return _MessageState(
                icon: Icons.person_outline,
                title: 'Uzupełnij swój profil',
                message:
                    'Wybierz etap, aby zobaczyć materiały uporządkowane w czasie.',
                actionLabel: 'Uzupełnij profil',
                onAction: () => context.go('/onboarding'),
              );
            }

            final Widget stageContent;
            if (profile.status == ProfileStatus.planning) {
              stageContent = _PlanningOverview(
                onOpenKnowledge: () => context.go('/wiedza'),
              );
            } else {
              stageContent = contentAsync.when(
                data: (modules) => _StageTimelineView(
                  key: ValueKey(
                    '${profile.status.name}-${profile.dueDate}-${profile.birthDate}',
                  ),
                  profile: profile,
                  modules: modules,
                ),
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (error, _) => _MessageState(
                  icon: Icons.menu_book_outlined,
                  title: 'Nie udało się wczytać materiałów',
                  message:
                      'Treści są zapisane w aplikacji. Spróbuj wczytać je ponownie.',
                  actionLabel: 'Spróbuj ponownie',
                  onAction: () => ref.invalidate(stageContentProvider),
                ),
              );
            }

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LullabayAnimations.fadeSlideUp(
                    child: Text(
                      'Etap',
                      style: LullabayTypography.displayLarge.copyWith(
                        color: LullabayColors.clay,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Wiedza uporządkowana w czasie — bez obowiązkowego '
                    'harmonogramu. Możesz wracać do wcześniejszych okresów '
                    'i zaglądać do kolejnych.',
                    style: LullabayTypography.bodyMedium.copyWith(
                      color: LullabayColors.charcoal.withOpacity(0.72),
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 24),
                  StageSummaryCard(profile: profile),
                  const SizedBox(height: 24),
                  stageContent,
                ],
              ),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => const _MessageState(
            icon: Icons.error_outline,
            title: 'Nie udało się wczytać profilu',
            message: 'Spróbuj ponownie za chwilę.',
          ),
        ),
      ),
    );
  }
}

class _StageTimelineView extends StatefulWidget {
  final UserProfile profile;
  final Map<String, ModuleContent> modules;

  const _StageTimelineView({
    super.key,
    required this.profile,
    required this.modules,
  });

  @override
  State<_StageTimelineView> createState() => _StageTimelineViewState();
}

class _StageTimelineViewState extends State<_StageTimelineView> {
  late int _selectedWeek;
  late int _selectedAgeMonth;

  int get _currentWeek {
    final dueDate = widget.profile.dueDate;
    if (dueDate == null) return 1;
    return PregnancyCalculator.fromDueDate(dueDate).week.clamp(1, 40).toInt();
  }

  int get _currentAgeMonth {
    final birthDate = widget.profile.birthDate;
    if (birthDate == null) return 0;
    return PregnancyCalculator.fromBirthDate(birthDate).months
        .clamp(0, 11)
        .toInt();
  }

  @override
  void initState() {
    super.initState();
    _selectedWeek = _currentWeek;
    _selectedAgeMonth = _currentAgeMonth;
  }

  @override
  Widget build(BuildContext context) {
    return widget.profile.status == ProfileStatus.pregnancy
        ? _pregnancyTimeline()
        : _babyTimeline();
  }

  Widget _pregnancyTimeline() {
    final module = widget.modules['pregnancy'];
    if (module == null) return const _NoStageData();

    final stage = RecommendationService.stageForWeek(module, _selectedWeek);
    if (stage == null) return const _NoStageData();

    final sourceRange = _formatRange(stage.weekRange);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _UnitSelector(
          title: 'Przeglądaj tydzień ciąży',
          selectedValue: _selectedWeek,
          currentValue: _currentWeek,
          firstValue: 1,
          lastValue: 40,
          itemLabel: (value) => '$value. tydzień',
          currentLabel: 'Aktualnie: $_currentWeek. tydzień ciąży',
          onChanged: (value) => setState(() => _selectedWeek = value),
        ),
        const SizedBox(height: 16),
        _NoticeCard(
          icon: Icons.info_outline,
          title: 'Zakres dostępnej treści',
          message:
              'Wybrany tydzień to $_selectedWeek. Materiał poniżej obejmuje '
              'cały zakres tygodni $sourceRange — obecne dane nie zawierają '
              'osobnego opisu każdego tygodnia.',
        ),
        const SizedBox(height: 16),
        _LiteratureStageCard(
          moduleTitle: module.title,
          stageTitle: stage.title,
          rangeLabel: 'Treść źródłowa: tygodnie $sourceRange',
          content: stage.content,
          tips: stage.tips,
          sources: module.referenceBooks,
        ),
        const SizedBox(height: 12),
        const _EducationalDisclaimer(
          text:
              'Treści mają charakter edukacyjny i nie zastępują indywidualnej '
              'konsultacji ze specjalistą.',
        ),
      ],
    );
  }

  Widget _babyTimeline() {
    final age = widget.profile.birthDate == null
        ? null
        : PregnancyCalculator.fromBirthDate(widget.profile.birthDate!);
    final currentLabel = age == null
        ? 'Wiek nie został podany w profilu'
        : 'Aktualnie: ${age.label} życia dziecka';
    final selectedLabel = _monthLabel(_selectedAgeMonth);

    final cards = <Widget>[];
    for (final moduleId in const [
      'development',
      'sleep',
      'nutrition',
      'parenting',
      'play',
    ]) {
      final module = widget.modules[moduleId];
      if (module == null) continue;
      final stage = RecommendationService.stageForAgeMonths(
        module,
        _selectedAgeMonth,
      );
      if (stage == null) continue;
      final ageRangeLabel =
          stage.ageRange ?? 'zakres wieku niepodany';

      cards.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: _LiteratureStageCard(
            moduleTitle: module.title,
            stageTitle: stage.title,
            rangeLabel: 'Treść źródłowa: $ageRangeLabel',
            content: stage.content,
            tips: stage.tips,
            sources: module.referenceBooks,
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _UnitSelector(
          title: 'Przeglądaj miesiąc życia',
          selectedValue: _selectedAgeMonth,
          currentValue: _currentAgeMonth,
          firstValue: 0,
          lastValue: 11,
          itemLabel: _monthLabel,
          currentLabel: currentLabel,
          onChanged: (value) => setState(() => _selectedAgeMonth = value),
        ),
        const SizedBox(height: 16),
        _NoticeCard(
          icon: Icons.favorite_border,
          title: 'Orientacyjne zakresy',
          message:
              'Wybrany okres: $selectedLabel. Zakresy rozwoju są orientacyjne '
              '— nie są testem ani terminem, który każde dziecko musi osiągnąć.',
        ),
        const SizedBox(height: 20),
        Text(
          'Tematy na ten okres',
          style: LullabayTypography.displayLarge.copyWith(
            fontSize: 21,
            color: LullabayColors.leaf,
          ),
        ),
        const SizedBox(height: 12),
        if (cards.isEmpty)
          const _NoStageData()
        else
          ...cards,
        const _EducationalDisclaimer(
          text:
              'Treści mają charakter edukacyjny. W razie pytań dotyczących '
              'zdrowia lub rozwoju dziecka skonsultuj je ze specjalistą. Data '
              'ostatniej weryfikacji nie jest jeszcze zapisana w danych modułów.',
        ),
      ],
    );
  }

  static String _monthLabel(int ageMonth) {
    return '${ageMonth + 1}. miesiąc życia';
  }

  static String _formatRange(String? range) {
    if (range == null || range.isEmpty) return 'niepodany';
    return range.replaceAll('-', '–');
  }
}

class _UnitSelector extends StatelessWidget {
  final String title;
  final int selectedValue;
  final int currentValue;
  final int firstValue;
  final int lastValue;
  final String Function(int value) itemLabel;
  final String currentLabel;
  final ValueChanged<int> onChanged;

  const _UnitSelector({
    required this.title,
    required this.selectedValue,
    required this.currentValue,
    required this.firstValue,
    required this.lastValue,
    required this.itemLabel,
    required this.currentLabel,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: LullabayColors.cream,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: LullabayColors.sage.withOpacity(0.55)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: LullabayTypography.bodyMedium.copyWith(
              color: LullabayColors.charcoal,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              IconButton(
                tooltip: 'Poprzedni okres',
                onPressed: selectedValue > firstValue
                    ? () => onChanged(selectedValue - 1)
                    : null,
                icon: const Icon(Icons.chevron_left),
                color: LullabayColors.clay,
              ),
              Expanded(
                child: Container(
                  height: 52,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: LullabayColors.sand,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: LullabayColors.clay.withOpacity(0.35),
                    ),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<int>(
                      value: selectedValue,
                      isExpanded: true,
                      borderRadius: BorderRadius.circular(12),
                      items: [
                        for (var value = firstValue;
                            value <= lastValue;
                            value++)
                          DropdownMenuItem<int>(
                            value: value,
                            child: Text(
                              itemLabel(value),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (value) {
                        if (value != null) onChanged(value);
                      },
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Następny okres',
                onPressed: selectedValue < lastValue
                    ? () => onChanged(selectedValue + 1)
                    : null,
                icon: const Icon(Icons.chevron_right),
                color: LullabayColors.clay,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            selectedValue == currentValue
                ? '$currentLabel • to Twój obecny etap'
                : currentLabel,
            style: LullabayTypography.labelSmall.copyWith(
              color: LullabayColors.leaf,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _LiteratureStageCard extends StatelessWidget {
  final String moduleTitle;
  final String stageTitle;
  final String rangeLabel;
  final String content;
  final List<String> tips;
  final List<String> sources;

  const _LiteratureStageCard({
    required this.moduleTitle,
    required this.stageTitle,
    required this.rangeLabel,
    required this.content,
    required this.tips,
    required this.sources,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: LullabayColors.cream,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: LullabayColors.charcoal.withOpacity(0.04),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            moduleTitle.toUpperCase(),
            style: LullabayTypography.labelSmall.copyWith(
              color: LullabayColors.clay,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            stageTitle,
            style: LullabayTypography.displayLarge.copyWith(
              fontSize: 23,
              color: LullabayColors.charcoal,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            rangeLabel,
            style: LullabayTypography.labelSmall.copyWith(
              color: LullabayColors.leaf,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (content.trim().isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              content,
              style: LullabayTypography.bodyMedium.copyWith(
                color: LullabayColors.charcoal.withOpacity(0.82),
                height: 1.6,
              ),
            ),
          ],
          if (tips.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text(
              'Wskazówki z materiałów',
              style: LullabayTypography.bodyMedium.copyWith(
                color: LullabayColors.charcoal,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            for (final tip in tips)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 3),
                      child: Icon(
                        Icons.check_circle_outline,
                        size: 17,
                        color: LullabayColors.leaf,
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        tip,
                        style: LullabayTypography.bodyMedium.copyWith(
                          color: LullabayColors.charcoal.withOpacity(0.82),
                          height: 1.45,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
          if (sources.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Divider(color: LullabayColors.sage),
            const SizedBox(height: 8),
            Text(
              'Źródła modułu',
              style: LullabayTypography.labelSmall.copyWith(
                color: LullabayColors.clay,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              sources.join(' • '),
              style: LullabayTypography.labelSmall.copyWith(
                color: LullabayColors.charcoal.withOpacity(0.68),
                height: 1.45,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Data ostatniej weryfikacji nie jest jeszcze zapisana w danych modułu.',
              style: LullabayTypography.labelSmall.copyWith(
                color: LullabayColors.charcoal.withOpacity(0.54),
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _NoticeCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  const _NoticeCard({
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: LullabayColors.sage.withOpacity(0.3),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: LullabayColors.leaf, size: 21),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: LullabayTypography.bodyMedium.copyWith(
                    color: LullabayColors.charcoal,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: LullabayTypography.labelSmall.copyWith(
                    color: LullabayColors.charcoal.withOpacity(0.75),
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EducationalDisclaimer extends StatelessWidget {
  final String text;

  const _EducationalDisclaimer({required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline,
            size: 16,
            color: LullabayColors.clay,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: LullabayTypography.labelSmall.copyWith(
                color: LullabayColors.charcoal.withOpacity(0.65),
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanningOverview extends StatelessWidget {
  final VoidCallback onOpenKnowledge;

  const _PlanningOverview({required this.onOpenKnowledge});

  @override
  Widget build(BuildContext context) {
    const topics = [
      'Przygotowanie',
      'Zdrowie',
      'Rozmowy ze specjalistą',
      'Dobrostan',
      'Relacje',
      'Organizacja',
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: LullabayColors.cream,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Etap planowania',
            style: LullabayTypography.displayLarge.copyWith(
              fontSize: 22,
              color: LullabayColors.charcoal,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Planowanie ma własne tempo. Wybieraj tematy, które są dla Ciebie '
            'przydatne — bez presji realizowania listy zadań.',
            style: LullabayTypography.bodyMedium.copyWith(
              color: LullabayColors.charcoal.withOpacity(0.75),
              height: 1.5,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final topic in topics)
                Chip(
                  label: Text(topic),
                  backgroundColor: LullabayColors.sand,
                  side: BorderSide.none,
                  labelStyle: LullabayTypography.labelSmall.copyWith(
                    color: LullabayColors.charcoal,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Dedykowane materiały etapowe dla planowania nie są jeszcze '
            'zapisane w bibliotece. Cały katalog Wiedza pozostaje dostępny.',
            style: LullabayTypography.labelSmall.copyWith(
              color: LullabayColors.charcoal.withOpacity(0.66),
              height: 1.45,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: onOpenKnowledge,
              icon: const Icon(Icons.menu_book_outlined),
              label: const Text('Otwórz katalog Wiedza'),
              style: ElevatedButton.styleFrom(
                backgroundColor: LullabayColors.clay,
                foregroundColor: LullabayColors.cream,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NoStageData extends StatelessWidget {
  const _NoStageData();

  @override
  Widget build(BuildContext context) {
    return const _NoticeCard(
      icon: Icons.menu_book_outlined,
      title: 'Brak treści dla tego okresu',
      message:
          'Materiały dla tego etapu pojawią się, gdy zostaną dodane do biblioteki.',
    );
  }
}

class _MessageState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _MessageState({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: LullabayColors.cream,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 36, color: LullabayColors.clay),
              const SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center,
                style: LullabayTypography.displayLarge.copyWith(
                  fontSize: 21,
                  color: LullabayColors.charcoal,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: LullabayTypography.bodyMedium.copyWith(
                  color: LullabayColors.charcoal.withOpacity(0.7),
                  height: 1.5,
                ),
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: onAction,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: LullabayColors.clay,
                    foregroundColor: LullabayColors.cream,
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(actionLabel!),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
