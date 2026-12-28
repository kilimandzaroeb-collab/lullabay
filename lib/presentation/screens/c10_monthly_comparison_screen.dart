import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/typography.dart';
import 'package:lullabay/core/providers/care_entry_provider.dart';
import 'package:lullabay/data/models/care_entry.dart';
import 'package:lullabay/domain/use_cases/c10_monthly_self_comparison.dart';
import 'package:lullabay/presentation/widgets/route_back_button.dart';

/// User-initiated, local-only comparison of the same routine metric across
/// adjacent calendar months. It does not compare people or infer health.
class C10MonthlyComparisonScreen extends ConsumerStatefulWidget {
  final DateTime? now;

  const C10MonthlyComparisonScreen({super.key, this.now});

  @override
  ConsumerState<C10MonthlyComparisonScreen> createState() =>
      _C10MonthlyComparisonScreenState();
}

class _C10MonthlyComparisonScreenState
    extends ConsumerState<C10MonthlyComparisonScreen> {
  C10ComparisonMetric _selectedMetric = C10ComparisonMetric.feedingCount;

  static const _monthNames = <String>[
    'stycznia',
    'lutego',
    'marca',
    'kwietnia',
    'maja',
    'czerwca',
    'lipca',
    'sierpnia',
    'września',
    'października',
    'listopada',
    'grudnia',
  ];

  String _periodLabel(C10CalendarPeriod period) {
    final start = period.startInclusive;
    final monthName = _monthNames[start.month - 1];
    if (!period.isCurrentMonth) {
      final lastDay = DateTime(
        period.endExclusive.year,
        period.endExclusive.month,
        0,
      ).day;
      return '1–$lastDay $monthName ${start.year}';
    }

    final end = period.endExclusive;
    final dateRange = start.day == end.day
        ? '${start.day} $monthName ${start.year}'
        : '${start.day}–${end.day} $monthName ${start.year}';
    return '$dateRange · do ${end.hour.toString().padLeft(2, '0')}:'
        '${end.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.lullabayColors;
    final entriesAsync = ref.watch(careEntriesProvider);
    final now = (widget.now ?? DateTime.now()).toLocal();

    return Scaffold(
      backgroundColor: palette.sand,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: const RouteBackButton(fallbackLocation: '/opieka'),
        title: const Text('Porównanie miesięczne'),
      ),
      body: SafeArea(
        child: entriesAsync.when(
          data: (entries) => _buildContent(context, entries, now),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline),
                  const SizedBox(height: 8),
                  const Text('Nie udało się wczytać dziennika.'),
                  TextButton(
                    onPressed: () => ref.invalidate(careEntriesProvider),
                    child: const Text('Spróbuj ponownie'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    List<CareEntry> entries,
    DateTime now,
  ) {
    final palette = context.lullabayColors;
    final comparison = C10MonthlySelfComparisonCalculator.calculate(
      now: now,
      entries: entries,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        _IntroCard(palette: palette),
        const SizedBox(height: 20),
        Text(
          'Wybierz metrykę',
          style: LullabayTypography.displayLarge.copyWith(
            fontSize: 19,
            color: palette.leaf,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final metric in C10ComparisonMetric.values)
              ChoiceChip(
                label: Text(metric.label),
                selected: _selectedMetric == metric,
                onSelected: (selected) {
                  if (!selected) return;
                  setState(() => _selectedMetric = metric);
                },
              ),
          ],
        ),
        const SizedBox(height: 16),
        _PeriodValueCard(
          palette: palette,
          heading: 'Bieżący miesiąc',
          periodLabel: _periodLabel(comparison.currentMonth),
          metric: _selectedMetric,
          result: comparison.currentValue(_selectedMetric),
        ),
        const SizedBox(height: 10),
        _PeriodValueCard(
          palette: palette,
          heading: 'Poprzedni miesiąc',
          periodLabel: _periodLabel(comparison.previousMonth),
          metric: _selectedMetric,
          result: comparison.previousValue(_selectedMetric),
        ),
        const SizedBox(height: 14),
        Text(
          'Dane za bieżący miesiąc obejmują okres do chwili otwarcia; miesiąc nie jest jeszcze pełny. '
          'Pokazujemy surowe wpisy z okresów o różnej długości — bez '
          'przeliczania na normę, rankingu, oceny ani strzałki trendu.',
          style: LullabayTypography.labelSmall.copyWith(
            color: palette.mutedText,
            height: 1.45,
          ),
        ),
        if (_selectedMetric == C10ComparisonMetric.sleepDuration) ...[
          const SizedBox(height: 8),
          Text(
            'Czas snu sumujemy na podstawie wpisów z jawną godziną zakończenia '
            'lub dodatnim czasem trwania. Nie szacujemy niepełnych wpisów.',
            style: LullabayTypography.labelSmall.copyWith(
              color: palette.mutedText,
              height: 1.45,
            ),
          ),
        ],
        const SizedBox(height: 8),
        Text(
          'Brak wpisu nie oznacza, że zdarzenie się nie odbyło. '
          'To wyłącznie porównanie zapisów na tym urządzeniu, nie ocena '
          'ani informacja medyczna.',
          style: LullabayTypography.labelSmall.copyWith(
            color: palette.mutedText,
            height: 1.45,
          ),
        ),
      ],
    );
  }
}

class _IntroCard extends StatelessWidget {
  final LullabayPalette palette;

  const _IntroCard({required this.palette});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.cream,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.sage.withOpacity(0.45)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.calendar_month_outlined, color: palette.primaryDark),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Porównuj tylko własne zapisy. Wybierz karmienia, sen albo '
              'pieluchy; dane nie są zestawiane z innymi osobami.',
              style: LullabayTypography.bodyMedium.copyWith(
                color: palette.mutedText,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PeriodValueCard extends StatelessWidget {
  final LullabayPalette palette;
  final String heading;
  final String periodLabel;
  final C10ComparisonMetric metric;
  final C10PeriodMetricValue result;

  const _PeriodValueCard({
    required this.palette,
    required this.heading,
    required this.periodLabel,
    required this.metric,
    required this.result,
  });

  @override
  Widget build(BuildContext context) {
    final valueText = _valueText();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.cream,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            heading,
            style: LullabayTypography.bodyMedium.copyWith(
              color: palette.charcoal,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            periodLabel,
            style: LullabayTypography.labelSmall.copyWith(
              color: palette.mutedText,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            valueText,
            style: LullabayTypography.displayLarge.copyWith(
              fontSize: 21,
              color: palette.leaf,
            ),
          ),
          if (metric == C10ComparisonMetric.sleepDuration &&
              result.incompleteEntryCount > 0) ...[
            const SizedBox(height: 6),
            Text(
              '${_pluralize(result.incompleteEntryCount, one: 'niepełny wpis snu pominięto', few: 'niepełne wpisy snu pominięto', many: 'niepełnych wpisów snu pominięto')}.',
              style: LullabayTypography.labelSmall.copyWith(
                color: palette.mutedText,
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _valueText() {
    if (!result.hasRecordedEntries) {
      return 'Brak zapisów w dzienniku w tym okresie.';
    }

    if (metric == C10ComparisonMetric.sleepDuration) {
      final seconds = result.value;
      if (seconds == null) {
        return 'Brak pełnego czasu snu do porównania.';
      }
      return 'Znany łączny czas: ${_formatSleepDuration(seconds)}';
    }

    final count = result.value;
    if (count == null) return 'Brak zapisów w dzienniku w tym okresie.';
    return _pluralize(
      count,
      one: metric == C10ComparisonMetric.feedingCount
          ? 'zapisane karmienie'
          : 'zapisana pielucha',
      few: metric == C10ComparisonMetric.feedingCount
          ? 'zapisane karmienia'
          : 'zapisane pieluchy',
      many: metric == C10ComparisonMetric.feedingCount
          ? 'zapisanych karmień'
          : 'zapisanych pieluch',
    );
  }

  String _formatSleepDuration(int seconds) {
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    final remainingSeconds = seconds % 60;
    if (hours > 0) return '$hours godz. $minutes min';
    if (minutes > 0) return '$minutes min';
    if (remainingSeconds > 0) return '$remainingSeconds s';
    return 'Mniej niż minuta';
  }

  String _pluralize(
    int count, {
    required String one,
    required String few,
    required String many,
  }) {
    final mod100 = count % 100;
    final mod10 = count % 10;
    final form = count == 1
        ? one
        : mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14)
        ? few
        : many;
    return '$count $form';
  }
}
