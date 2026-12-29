import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:lullabay/core/animations/lullabay_animations.dart';
import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/illustrations.dart';
import 'package:lullabay/core/design/typography.dart';
import 'package:lullabay/core/providers/calendar_providers.dart';
import 'package:lullabay/core/providers/care_entry_provider.dart';
import 'package:lullabay/core/providers/content_library_provider.dart';
import 'package:lullabay/core/providers/content_providers.dart';
import 'package:lullabay/core/providers/night_feeding_provider.dart';
import 'package:lullabay/core/providers/night_summary_provider.dart';
import 'package:lullabay/core/providers/profile_providers.dart';
import 'package:lullabay/core/settings/night_summary_preference.dart';
import 'package:lullabay/data/models/calendar_event.dart';
import 'package:lullabay/data/models/content_library.dart';
import 'package:lullabay/data/models/module_model.dart';
import 'package:lullabay/data/models/user_profile.dart';
import 'package:lullabay/data/sources/module_json_loader.dart';
import 'package:lullabay/domain/use_cases/night_summary_calculator.dart';
import 'package:lullabay/domain/use_cases/pregnancy_calculator.dart';
import 'package:lullabay/domain/use_cases/recommendation_service.dart';
import 'package:lullabay/presentation/widgets/daily_suggestion_section.dart';
import 'package:lullabay/presentation/widgets/retry_error_state.dart';
import 'package:lullabay/presentation/widgets/weekly_digest_section.dart';

/// Rekomendacje „Najważniejsze teraz" — ładowane z JSON-ów modułów
/// i dobierane na podstawie profilu (etap + zainteresowania).
final recommendationsProvider = FutureProvider<List<Recommendation>>((
  ref,
) async {
  final profile = ref.watch(userProfileProvider).asData?.value;
  if (profile == null) return [];
  final loader = ModuleJsonLoader();
  final modules = await loader.loadAll(mvpModules.map((m) => m.id).toList());
  return RecommendationService.forProfile(profile, modules);
});

/// Dashboard „Dla mnie” — osobiste centrum aplikacji.
///
/// Na wierzchu pokazuje etap, jedną wskazówkę, skróty i najbliższe informacje;
/// dodatkowe rekomendacje, bibliotekę i przegląd tygodnia można rozwinąć na życzenie.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(userProfileProvider);
    return Scaffold(
      backgroundColor: context.lullabayColors.sand,
      body: SafeArea(
        child: profileAsync.when(
          data: (profile) => _DashboardContent(profile: profile),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => RetryErrorState(
            title: 'Nie udało się wczytać profilu',
            message: 'Sprawdź pamięć urządzenia i spróbuj ponownie.',
            onRetry: () => ref.invalidate(userProfileProvider),
          ),
        ),
      ),
    );
  }
}

class _DashboardContent extends ConsumerWidget {
  final UserProfile? profile;

  const _DashboardContent({required this.profile});

  String _greeting() => 'Cześć!';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryPreference = ref
        .watch(nightSummaryPreferenceProvider)
        .asData
        ?.value;
    final showNightSummary =
        profile?.status.pausesPregnancyContent != true &&
        summaryPreference?.enabled == true &&
        summaryPreference?.hasAnyCategory == true;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LullabayAnimations.fadeSlideUp(
            child: _DashboardHeader(greeting: _greeting(), profile: profile),
          ),
          const SizedBox(height: 12),
          LullabayAnimations.fadeSlideUp(
            duration: const Duration(milliseconds: 850),
            child: _DashboardStageCard(
              profile: profile,
              onTap: () => context.go(
                profile?.status.isGeneralMode == true ? '/wiedza' : '/etap',
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (profile?.status.pausesPregnancyContent != true) ...[
            const DailySuggestionSection(),
            const SizedBox(height: 16),
          ],
          _ShortcutsSection(profile: profile),
          if (showNightSummary) ...[
            const SizedBox(height: 22),
            _NightSummarySection(preference: summaryPreference!),
          ],
          const SizedBox(height: 22),
          _NextEventSection(),
          if (profile?.status.pausesPregnancyContent != true) ...[
            const SizedBox(height: 16),
            _MoreForYouSection(profile: profile),
          ],
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

class _DashboardHeader extends StatelessWidget {
  final String greeting;
  final UserProfile? profile;

  const _DashboardHeader({required this.greeting, required this.profile});

  String _contextLabel(UserProfile profile) {
    switch (profile.status) {
      case ProfileStatus.pregnancy:
        if (profile.dueDate == null) return 'Ciąża';
        final info = PregnancyCalculator.fromDueDate(profile.dueDate!);
        return '${info.week}. tydz. ciąży';
      case ProfileStatus.baby:
        if (profile.birthDate == null) return 'Etap dziecka';
        return PregnancyCalculator.fromBirthDate(profile.birthDate!).label;
      case ProfileStatus.planning:
        return 'Planowanie';
      case ProfileStatus.knowledge:
        return 'Wiedza ogólna';
      case ProfileStatus.paused:
        return 'Treści wstrzymane';
    }
  }

  IconData _contextIcon(UserProfile profile) {
    switch (profile.status) {
      case ProfileStatus.pregnancy:
        return Icons.pregnant_woman;
      case ProfileStatus.baby:
        return Icons.baby_changing_station;
      case ProfileStatus.planning:
        return Icons.eco_outlined;
      case ProfileStatus.knowledge:
      case ProfileStatus.paused:
        return Icons.menu_book_outlined;
    }
  }

  String _contextIllustration(UserProfile profile) {
    switch (profile.status) {
      case ProfileStatus.pregnancy:
        return LullabayIllustrations.pregnancy;
      case ProfileStatus.baby:
        return LullabayIllustrations.caregiverBaby;
      case ProfileStatus.planning:
        return LullabayIllustrations.seedling;
      case ProfileStatus.knowledge:
      case ProfileStatus.paused:
        return LullabayIllustrations.openBook;
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentProfile = profile;
    return Row(
      children: [
        Expanded(
          child: Text(
            greeting,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: LullabayTypography.displayLarge.copyWith(
              fontSize: 20,
              color: context.lullabayColors.charcoal,
            ),
          ),
        ),
        if (currentProfile != null) ...[
          const SizedBox(width: 8),
          Container(
            constraints: const BoxConstraints(maxWidth: 148),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: context.lullabayColors.sage.withOpacity(0.35),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ClipOval(
                  child: Image.asset(
                    _contextIllustration(currentProfile),
                    width: 18,
                    height: 18,
                    fit: BoxFit.cover,
                    cacheWidth: 54,
                    excludeFromSemantics: true,
                    errorBuilder: (context, error, stackTrace) => Icon(
                      _contextIcon(currentProfile),
                      size: 16,
                      color: context.lullabayColors.leaf,
                    ),
                  ),
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    _contextLabel(currentProfile),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: LullabayTypography.labelSmall.copyWith(
                      fontSize: 11,
                      color: context.lullabayColors.leaf,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _DashboardStageCard extends StatelessWidget {
  final UserProfile? profile;
  final VoidCallback onTap;

  const _DashboardStageCard({required this.profile, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final currentProfile = profile;
    var title = 'Wybierz swój etap';
    var actionLabel = 'Przewodnik po etapie';
    var topLabel = 'Twój etap:';

    if (currentProfile?.status == ProfileStatus.pregnancy) {
      final dueDate = currentProfile!.dueDate;
      title = dueDate == null
          ? 'Ciąża'
          : PregnancyCalculator.fromDueDate(dueDate).weekDayLabel;
    } else if (currentProfile?.status == ProfileStatus.baby) {
      final birthDate = currentProfile!.birthDate;
      title = birthDate == null
          ? 'Etap dziecka'
          : PregnancyCalculator.fromBirthDate(birthDate).label;
    } else if (currentProfile?.status == ProfileStatus.planning) {
      title = 'Planowanie';
    } else if (currentProfile?.status.isGeneralMode == true) {
      topLabel = 'Twoja przestrzeń:';
      title = 'Odkrywaj w swoim tempie';
      actionLabel = 'Przeglądaj wiedzę';
    }

    return Semantics(
      button: true,
      label: '$topLabel $title. $actionLabel.',
      child: Material(
        color: context.lullabayColors.cream,
        borderRadius: BorderRadius.circular(15),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(15),
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: context.lullabayColors.border),
              boxShadow: [
                BoxShadow(
                  color: context.lullabayColors.charcoal.withOpacity(0.045),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        topLabel,
                        style: LullabayTypography.bodyMedium.copyWith(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: context.lullabayColors.charcoal,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: LullabayTypography.displayLarge.copyWith(
                          fontSize: 18,
                          height: 1.2,
                          color: context.lullabayColors.charcoal,
                        ),
                      ),
                      const SizedBox(height: 9),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              actionLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: LullabayTypography.labelSmall.copyWith(
                                fontSize: 11,
                                color: context.lullabayColors.primaryDark,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: 14,
                            color: context.lullabayColors.primaryDark,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                const _StagePathIllustration(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StagePathIllustration extends StatelessWidget {
  const _StagePathIllustration();

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: SizedBox(
          width: 72,
          height: 72,
          child: Image.asset(
            LullabayIllustrations.stagePath,
            fit: BoxFit.cover,
            alignment: Alignment.centerRight,
            cacheWidth: 216,
            excludeFromSemantics: true,
            errorBuilder: (context, error, stackTrace) => ColoredBox(
              color: context.lullabayColors.butter,
              child: Center(
                child: Icon(
                  Icons.spa_outlined,
                  color: context.lullabayColors.leaf,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Nagłówek sekcji dashboardu.
class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle(this.title);

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: LullabayTypography.displayLarge.copyWith(
        fontSize: 18,
        color: context.lullabayColors.leaf,
      ),
    );
  }
}

/// Delikatna notatka stanu pustego (plan, sekcja 17).
class _EmptyNote extends StatelessWidget {
  final String text;
  const _EmptyNote(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: LullabayTypography.labelSmall.copyWith(
        color: context.lullabayColors.mutedText,
        fontStyle: FontStyle.italic,
      ),
    );
  }
}

/// Sekcja „Najważniejsze teraz” — krótkie, przesuwane karty rekomendacji.
class _RecommendationsSection extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recsAsync = ref.watch(recommendationsProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle('Najważniejsze teraz'),
        const SizedBox(height: 10),
        recsAsync.when(
          data: (recs) {
            if (recs.isEmpty) {
              return const _EmptyNote(
                'Wybierz interesujące tematy w profilu lub odkrywaj pełny katalog wiedzy.',
              );
            }
            return SizedBox(
              height: 136,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: recs.length,
                separatorBuilder: (context, index) => const SizedBox(width: 10),
                itemBuilder: (context, index) =>
                    _RecommendationCard(rec: recs[index]),
              ),
            );
          },
          loading: () => const SizedBox(
            height: 136,
            child: Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          ),
          error: (e, _) =>
              const _EmptyNote('Nie udało się wczytać rekomendacji.'),
        ),
      ],
    );
  }
}

class _RecommendationCard extends StatelessWidget {
  final Recommendation rec;
  const _RecommendationCard({required this.rec});

  String _moduleLabel(String id) {
    switch (id) {
      case 'pregnancy':
        return 'Ciąża';
      case 'sleep':
        return 'Sen i odpoczynek';
      case 'nutrition':
        return 'Karmienie i żywienie';
      case 'development':
        return 'Rozwój dziecka';
      case 'play':
        return 'Zabawa';
      case 'parenting':
        return 'Rodzicielstwo';
      default:
        return 'Dla Ciebie';
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 156,
      height: 136,
      child: Material(
        color: context.lullabayColors.cream,
        borderRadius: BorderRadius.circular(15),
        child: InkWell(
          onTap: () => context.push('/module/${rec.moduleId}'),
          borderRadius: BorderRadius.circular(15),
          child: Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: context.lullabayColors.sage.withOpacity(0.45),
              ),
              boxShadow: [
                BoxShadow(
                  color: context.lullabayColors.clay.withOpacity(0.045),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: context.lullabayColors.sage.withOpacity(0.32),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.lightbulb_outline,
                        size: 17,
                        color: context.lullabayColors.leaf,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        _moduleLabel(rec.moduleId),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: LullabayTypography.labelSmall.copyWith(
                          fontSize: 10,
                          color: context.lullabayColors.clay,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 9),
                Expanded(
                  child: Text(
                    rec.text,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: LullabayTypography.bodyMedium.copyWith(
                      fontSize: 12,
                      height: 1.35,
                      color: context.lullabayColors.charcoal,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  rec.reason,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: LullabayTypography.labelSmall.copyWith(
                    fontSize: 10,
                    color: context.lullabayColors.leaf,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NightSummarySection extends ConsumerWidget {
  final NightSummaryPreference preference;

  const _NightSummarySection({required this.preference});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entriesAsync = ref.watch(careEntriesProvider);
    final now = ref.watch(localClockProvider).asData?.value ?? DateTime.now();
    return entriesAsync.when(
      data: (entries) {
        final summary = NightSummaryCalculator.calculate(
          now: now,
          preference: preference,
          entries: entries,
        );
        if (summary == null) return const SizedBox.shrink();
        return _NightSummaryCard(summary: summary);
      },
      loading: () => const _NightSummaryStatus(
        message: 'Wczytuję wybrane wpisy z Dziennika…',
      ),
      error: (_, __) => const _NightSummaryStatus(
        message: 'Nie udało się odczytać Dziennika; podsumowanie pominięto.',
      ),
    );
  }
}

class _NightSummaryCard extends StatelessWidget {
  final NightSummaryResult summary;

  const _NightSummaryCard({required this.summary});

  String _windowLabel() {
    final start = summary.window.start.toLocal();
    final end = summary.window.end.toLocal();
    final startDate =
        '${start.day.toString().padLeft(2, '0')}.${start.month.toString().padLeft(2, '0')}';
    final endDate =
        '${end.day.toString().padLeft(2, '0')}.${end.month.toString().padLeft(2, '0')}';
    final startTime = formatNightSummaryMinute(start.hour * 60 + start.minute);
    final endTime = formatNightSummaryMinute(end.hour * 60 + end.minute);
    return '$startDate–$endDate · $startTime–$endTime';
  }

  String _countLabel(int count) {
    if (count == 1) return '1 wpis';
    final lastDigit = count % 10;
    final lastTwoDigits = count % 100;
    if (lastDigit >= 2 &&
        lastDigit <= 4 &&
        (lastTwoDigits < 12 || lastTwoDigits > 14)) {
      return '$count wpisy';
    }
    return '$count wpisów';
  }

  String _durationLabel(int seconds) {
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    if (hours > 0 && minutes > 0) return '$hours godz. $minutes min';
    if (hours > 0) return '$hours godz.';
    if (minutes > 0) return '$minutes min';
    return 'mniej niż minutę';
  }

  Widget _metricRow(
    BuildContext context, {
    required String title,
    required String value,
    String? detail,
  }) {
    final palette = context.lullabayColors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.circle, size: 7, color: palette.leaf),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$title · $value',
                  style: LullabayTypography.bodyMedium.copyWith(
                    color: palette.charcoal,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (detail != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    detail,
                    style: LullabayTypography.labelSmall.copyWith(
                      color: palette.mutedText,
                      height: 1.35,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.lullabayColors;
    final children = <Widget>[];

    final sleepCount = summary.sleepEntryCount;
    if (sleepCount != null) {
      String? detail;
      if (sleepCount > 0) {
        final knownSeconds = summary.knownSleepDurationSeconds;
        final incomplete = summary.sleepEntriesWithoutDuration ?? 0;
        detail = knownSeconds == null
            ? 'Brak pełnego zapisu czasu; nie wyliczamy go.'
            : 'Zapisany czas: ${_durationLabel(knownSeconds)}.';
        if (incomplete > 0) {
          detail =
              '$detail ${_countLabel(incomplete)} bez zapisanego końca lub czasu.';
        }
      }
      children.add(
        _metricRow(
          context,
          title: 'Sen',
          value: sleepCount == 0
              ? 'brak zapisanych wpisów'
              : _countLabel(sleepCount),
          detail: detail,
        ),
      );
    }

    final feedingCount = summary.feedingEntryCount;
    if (feedingCount != null) {
      children.add(
        _metricRow(
          context,
          title: 'Karmienia',
          value: feedingCount == 0
              ? 'brak zapisanych wpisów'
              : _countLabel(feedingCount),
        ),
      );
    }
    final diaperCount = summary.diaperEntryCount;
    if (diaperCount != null) {
      children.add(
        _metricRow(
          context,
          title: 'Pieluchy',
          value: diaperCount == 0
              ? 'brak zapisanych wpisów'
              : _countLabel(diaperCount),
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.mint,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.sage.withOpacity(0.55)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.nights_stay_outlined, color: palette.primaryDark),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Twoja noc w liczbach',
                  style: LullabayTypography.displayLarge.copyWith(
                    fontSize: 19,
                    color: palette.charcoal,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Zapisane dane · ${_windowLabel()}',
            style: LullabayTypography.labelSmall.copyWith(
              color: palette.mutedText,
            ),
          ),
          const SizedBox(height: 8),
          ...children,
          if (!summary.hasAnyRecordedEntries) ...[
            const SizedBox(height: 4),
            Text(
              'W tym oknie nie ma zapisanych wpisów w wybranych kategoriach. To nie oznacza, że nic się nie wydarzyło.',
              style: LullabayTypography.bodyMedium.copyWith(
                color: palette.charcoal,
                height: 1.4,
              ),
            ),
          ] else ...[
            const SizedBox(height: 4),
            Text(
              'Pokazujemy tylko wpisy, które zapisano — bez norm, ocen i porównań.',
              style: LullabayTypography.labelSmall.copyWith(
                color: palette.mutedText,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _NightSummaryStatus extends StatelessWidget {
  final String message;

  const _NightSummaryStatus({required this.message});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Text(
      message,
      style: LullabayTypography.labelSmall.copyWith(
        color: context.lullabayColors.mutedText,
      ),
    ),
  );
}

/// Sekcja „Najbliższe wydarzenie” — pokazuje najbliższy zapisany wpis.
class _NextEventSection extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eventsAsync = ref.watch(calendarEventsProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle('Najbliższe wydarzenie'),
        const SizedBox(height: 12),
        eventsAsync.when(
          data: (snapshot) {
            final now = DateTime.now();
            final upcoming = snapshot.events.where((event) {
              return event.status == CalendarEventStatus.scheduled &&
                  !event.startsAt.isBefore(now);
            }).toList()..sort((a, b) => a.startsAt.compareTo(b.startsAt));
            if (upcoming.isEmpty) {
              return _EmptyNextEvent(onAdd: () => context.go('/kalendarz'));
            }
            final event = upcoming.first;
            return InkWell(
              onTap: () => context.go('/kalendarz'),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: context.lullabayColors.cream,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event.title,
                      style: LullabayTypography.bodyMedium.copyWith(
                        color: context.lullabayColors.charcoal,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${_formatDashboardDate(event.startsAt)} • '
                      '${_formatDashboardTime(event.startsAt)}',
                      style: LullabayTypography.labelSmall.copyWith(
                        color: context.lullabayColors.leaf,
                      ),
                    ),
                    if (event.reminderLabel != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Przypomnienie: ${event.reminderLabel}',
                        style: LullabayTypography.labelSmall.copyWith(
                          color: context.lullabayColors.mutedText,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Text(
                      'Otwórz kalendarz',
                      style: LullabayTypography.labelSmall.copyWith(
                        color: context.lullabayColors.clay,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
          loading: () => const SizedBox(
            height: 64,
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (_, _) => _EmptyNextEvent(
            onAdd: () => context.go('/kalendarz'),
            message: 'Nie udało się wczytać wydarzeń.',
          ),
        ),
      ],
    );
  }
}

class _EmptyNextEvent extends StatelessWidget {
  final VoidCallback onAdd;
  final String message;

  const _EmptyNextEvent({
    required this.onAdd,
    this.message = 'Nie masz jeszcze wydarzeń. Dodaj pierwsze przypomnienie.',
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.lullabayColors.cream,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            message,
            style: LullabayTypography.bodyMedium.copyWith(
              color: context.lullabayColors.mutedText,
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: onAdd,
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: context.lullabayColors.clay),
              foregroundColor: context.lullabayColors.clay,
              minimumSize: const Size(48, 48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text('Dodaj wydarzenie'),
          ),
        ],
      ),
    );
  }
}

String _formatDashboardDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';

String _formatDashboardTime(DateTime date) =>
    '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

/// Skróty dopasowane do kontekstu, w formie kompaktowych akcji.
class _ShortcutsSection extends StatelessWidget {
  final UserProfile? profile;

  const _ShortcutsSection({required this.profile});

  @override
  Widget build(BuildContext context) {
    final isBaby = profile?.status == ProfileStatus.baby;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(child: _SectionTitle('Skróty')),
            if (isBaby)
              TextButton.icon(
                onPressed: () => context.push('/opieka'),
                icon: const Icon(Icons.history, size: 17),
                label: const Text('Historia opieki'),
                style: TextButton.styleFrom(
                  foregroundColor: context.lullabayColors.leaf,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _ShortcutPill(
                icon: Icons.help_outline,
                label: 'Zapytaj',
                onTap: () => context.push('/zapytaj'),
              ),
              const SizedBox(width: 8),
              _ShortcutPill(
                icon: Icons.search,
                label: 'Szukaj wiedzy',
                onTap: () => context.go('/wiedza'),
              ),
              const SizedBox(width: 8),
              if (isBaby)
                _ShortcutPill(
                  icon: Icons.add,
                  label: 'Dodaj karmienie',
                  isPrimary: true,
                  onTap: () => context.push('/opieka?add=feeding'),
                )
              else
                _ShortcutPill(
                  icon: Icons.notifications_outlined,
                  label: 'Dodaj przypomnienie',
                  isPrimary: true,
                  onTap: () => context.go('/kalendarz'),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Zamyka dodatkowe rekomendacje i bibliotekę, aby nie konkurowały
/// z codzienną wskazówką oraz podstawowymi skrótami.
class _MoreForYouSection extends StatelessWidget {
  final UserProfile? profile;

  const _MoreForYouSection({required this.profile});

  @override
  Widget build(BuildContext context) {
    final palette = context.lullabayColors;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
    );

    return Container(
      decoration: BoxDecoration(
        color: palette.cream,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.border),
      ),
      child: ExpansionTile(
        leading: Icon(Icons.auto_awesome_outlined, color: palette.primaryDark),
        title: Text(
          'Więcej dla Ciebie',
          style: LullabayTypography.bodyMedium.copyWith(
            color: palette.charcoal,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(
          'Rekomendacje, zapisane materiały i tygodniowy przegląd',
          style: LullabayTypography.labelSmall.copyWith(
            color: palette.mutedText,
            height: 1.35,
          ),
        ),
        tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
        childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        iconColor: palette.leaf,
        collapsedIconColor: palette.mutedText,
        shape: shape,
        collapsedShape: shape,
        children: [
          _RecommendationsSection(),
          const SizedBox(height: 18),
          const WeeklyDigestSection(),
          const SizedBox(height: 18),
          _ForYouSection(profile: profile),
        ],
      ),
    );
  }
}

class _ShortcutPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isPrimary;

  const _ShortcutPill({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isPrimary = false,
  });

  @override
  Widget build(BuildContext context) {
    final foreground = isPrimary
        ? context.lullabayColors.cream
        : context.lullabayColors.leaf;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Ink(
          decoration: BoxDecoration(
            color: isPrimary
                ? context.lullabayColors.leaf
                : context.lullabayColors.cream,
            borderRadius: BorderRadius.circular(24),
            border: isPrimary
                ? null
                : Border.all(
                    color: context.lullabayColors.sage.withOpacity(0.65),
                  ),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 17, color: foreground),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: LullabayTypography.labelSmall.copyWith(
                      fontSize: 12,
                      color: foreground,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Sekcja „Dla Ciebie" — zainteresowania, ulubione i ostatnio czytane treści.
class _ForYouSection extends ConsumerWidget {
  final UserProfile? profile;
  const _ForYouSection({required this.profile});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final paused = profile?.status.pausesPregnancyContent == true;
    final interests = paused
        ? const <String>[]
        : (profile?.interests ?? const <String>[]);
    final library = ref.watch(contentLibraryProvider).asData?.value;
    final modules = ref.watch(moduleContentsProvider).asData?.value;
    final recent =
        (library?.recentArticles(
                  limit: ContentLibraryState.maxRecentArticles,
                ) ??
                const <RecentArticleEntry>[])
            .where((entry) => !paused || entry.article.moduleId != 'pregnancy')
            .take(2)
            .toList();
    final favorites = (library?.favoriteArticles ?? const <ArticleReference>[])
        .where((article) => !paused || article.moduleId != 'pregnancy')
        .take(2)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle('Dla Ciebie'),
        const SizedBox(height: 12),
        if (interests.isNotEmpty) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: interests
                .map(
                  (interest) => Chip(
                    label: Text(interest),
                    backgroundColor: context.lullabayColors.sage.withOpacity(
                      0.3,
                    ),
                    side: BorderSide.none,
                    labelStyle: LullabayTypography.labelSmall.copyWith(
                      color: context.lullabayColors.leaf,
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 12),
        ],
        if (recent.isNotEmpty && modules != null) ...[
          _LibrarySectionHeading(
            title: 'Ostatnio czytane',
            actionLabel: 'Pokaż wszystkie',
            onTap: () => context.go('/wiedza?collection=recent'),
          ),
          const SizedBox(height: 8),
          for (final entry in recent)
            _buildArticleCard(
              context,
              ref,
              modules,
              entry.article,
              icon: Icons.history,
            ),
          const SizedBox(height: 12),
        ],
        if (favorites.isNotEmpty && modules != null) ...[
          _LibrarySectionHeading(
            title: 'Ulubione',
            actionLabel: 'Pokaż wszystkie',
            onTap: () => context.go('/wiedza?collection=favorites'),
          ),
          const SizedBox(height: 8),
          for (final article in favorites)
            _buildArticleCard(
              context,
              ref,
              modules,
              article,
              icon: Icons.bookmark,
            ),
        ],
        if ((recent.isEmpty && favorites.isEmpty) || modules == null) ...[
          const _EmptyNote(
            'Otwórz materiał lub zapisz go w ulubionych, aby wrócić do niego tutaj.',
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: () => context.go('/wiedza'),
            icon: const Icon(Icons.menu_book_outlined),
            label: const Text('Przeglądaj wiedzę'),
          ),
        ],
      ],
    );
  }

  Widget _buildArticleCard(
    BuildContext context,
    WidgetRef ref,
    Map<String, ModuleContent> modules,
    ArticleReference article, {
    required IconData icon,
  }) {
    final module = modules[article.moduleId];
    if (module == null ||
        article.stageIndex < 0 ||
        article.stageIndex >= module.stages.length) {
      return const SizedBox.shrink();
    }
    final stage = module.stages[article.stageIndex];
    final scope = stage.weekRange != null
        ? 'Ciąża • tygodnie ${stage.weekRange!.replaceAll('-', '–')}'
        : 'Dziecko • ${stage.ageRange ?? 'zakres wieku niepodany'}';

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: _ForYouArticleCard(
        title: stage.title,
        moduleTitle: module.title,
        scope: scope,
        icon: icon,
        onTap: () => _openArticle(context, ref, article),
      ),
    );
  }

  Future<void> _openArticle(
    BuildContext context,
    WidgetRef ref,
    ArticleReference article,
  ) async {
    try {
      await ref.read(contentLibraryProvider.notifier).recordOpened(article);
    } catch (_) {
      // Historia jest pomocnicza — lokalny materiał pozostaje dostępny.
    }
    if (!context.mounted) return;
    context.push('/module/${article.moduleId}?stage=${article.stageIndex}');
  }
}

class _LibrarySectionHeading extends StatelessWidget {
  final String title;
  final String actionLabel;
  final VoidCallback onTap;

  const _LibrarySectionHeading({
    required this.title,
    required this.actionLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: LullabayTypography.bodyMedium.copyWith(
              color: context.lullabayColors.charcoal,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        TextButton(onPressed: onTap, child: Text(actionLabel)),
      ],
    );
  }
}

class _ForYouArticleCard extends StatelessWidget {
  final String title;
  final String moduleTitle;
  final String scope;
  final IconData icon;
  final VoidCallback onTap;

  const _ForYouArticleCard({
    required this.title,
    required this.moduleTitle,
    required this.scope,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.lullabayColors.cream,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(icon, color: context.lullabayColors.clay, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      moduleTitle.toUpperCase(),
                      style: LullabayTypography.labelSmall.copyWith(
                        color: context.lullabayColors.clay,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      title,
                      style: LullabayTypography.bodyMedium.copyWith(
                        color: context.lullabayColors.charcoal,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      scope,
                      style: LullabayTypography.labelSmall.copyWith(
                        color: context.lullabayColors.leaf,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: context.lullabayColors.clay),
            ],
          ),
        ),
      ),
    );
  }
}
