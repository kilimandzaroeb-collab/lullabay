import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:lullabay/core/animations/lullabay_animations.dart';
import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/typography.dart';
import 'package:lullabay/core/providers/calendar_providers.dart';
import 'package:lullabay/core/providers/content_library_provider.dart';
import 'package:lullabay/core/providers/content_providers.dart';
import 'package:lullabay/core/providers/profile_providers.dart';
import 'package:lullabay/data/models/calendar_event.dart';
import 'package:lullabay/data/models/content_library.dart';
import 'package:lullabay/data/models/module_model.dart';
import 'package:lullabay/data/models/pregnancy_size_comparison.dart';
import 'package:lullabay/data/models/user_profile.dart';
import 'package:lullabay/data/sources/module_json_loader.dart';
import 'package:lullabay/domain/use_cases/pregnancy_calculator.dart';
import 'package:lullabay/domain/use_cases/recommendation_service.dart';
import 'package:lullabay/presentation/widgets/daily_suggestion_section.dart';
import 'package:lullabay/presentation/widgets/weekly_digest_section.dart';

/// Rekomendacje „Najważniejsze teraz" — ładowane z JSON-ów modułów
/// i dobierane na podstawie profilu (etap + zainteresowania).
final recommendationsProvider =
    FutureProvider<List<Recommendation>>((ref) async {
  final profile = ref.watch(userProfileProvider).asData?.value;
  if (profile == null) return [];
  final loader = ModuleJsonLoader();
  final modules = await loader.loadAll(mvpModules.map((m) => m.id).toList());
  return RecommendationService.forProfile(profile, modules);
});

/// Dashboard „Dla mnie” — osobiste centrum aplikacji.
///
/// Najpierw pokazuje etap, codzienną wskazówkę, rekomendacje i skróty;
/// wydarzenia, podsumowanie tygodnia i zapisaną bibliotekę zostawia niżej.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(userProfileProvider);
    return Scaffold(
      backgroundColor: LullabayColors.sand,
      body: SafeArea(
        child: profileAsync.when(
          data: (profile) => _DashboardContent(profile: profile),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => const Center(
            child: Text('Nie udało się wczytać profilu.'),
          ),
        ),
      ),
    );
  }
}

class _DashboardContent extends ConsumerWidget {
  final UserProfile? profile;

  const _DashboardContent({required this.profile});

  String _greeting() {
    final hour = DateTime.now().hour;
    return hour >= 18 ? 'Dobry wieczór' : 'Dzień dobry';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LullabayAnimations.fadeSlideUp(
            child: _DashboardHeader(
              greeting: _greeting(),
              profile: profile,
            ),
          ),
          const SizedBox(height: 16),
          LullabayAnimations.fadeSlideUp(
            duration: const Duration(milliseconds: 850),
            child: _DashboardStageCard(
              profile: profile,
              onTap: () => context.go(
                profile?.status == ProfileStatus.knowledge ? '/wiedza' : '/etap',
              ),
            ),
          ),
          const SizedBox(height: 18),
          const DailySuggestionSection(),
          const SizedBox(height: 22),
          _RecommendationsSection(),
          const SizedBox(height: 18),
          _ShortcutsSection(profile: profile),
          const SizedBox(height: 26),
          _NextEventSection(),
          const SizedBox(height: 26),
          const WeeklyDigestSection(),
          const SizedBox(height: 26),
          _ForYouSection(profile: profile),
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
        return Icons.menu_book_outlined;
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
              fontSize: 27,
              color: LullabayColors.clay,
            ),
          ),
        ),
        if (currentProfile != null) ...[
          const SizedBox(width: 8),
          Container(
            constraints: const BoxConstraints(maxWidth: 148),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: LullabayColors.sage.withOpacity(0.35),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _contextIcon(currentProfile),
                  size: 16,
                  color: LullabayColors.leaf,
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    _contextLabel(currentProfile),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: LullabayTypography.labelSmall.copyWith(
                      fontSize: 11,
                      color: LullabayColors.leaf,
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

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';

  @override
  Widget build(BuildContext context) {
    final currentProfile = profile;
    var title = 'Twój etap';
    var subtitle = 'Dopasuj aplikację do swojej sytuacji.';
    var actionLabel = 'Przewodnik po etapie';
    double? progress;
    PregnancySizeComparison? comparison;

    if (currentProfile?.status == ProfileStatus.pregnancy) {
      final dueDate = currentProfile!.dueDate;
      if (dueDate != null) {
        final info = PregnancyCalculator.fromDueDate(dueDate);
        title = info.weekDayLabel;
        subtitle = info.overdue
            ? 'Termin porodu: ${_formatDate(info.dueDate)} • po terminie'
            : 'Termin porodu: ${_formatDate(info.dueDate)} • za ${info.daysUntilDue} dni';
        progress = (info.week / 40).clamp(0.0, 1.0).toDouble();
        comparison = PregnancySizeComparison.forWeek(info.week);
      } else {
        title = 'Ciąża';
        subtitle = 'Otwórz przewodnik po etapie';
      }
    } else if (currentProfile?.status == ProfileStatus.baby) {
      final birthDate = currentProfile!.birthDate;
      if (birthDate != null) {
        final age = PregnancyCalculator.fromBirthDate(birthDate);
        title = age.label;
        subtitle = 'Data urodzenia: ${_formatDate(birthDate)}';
        progress = (age.months / 12).clamp(0.0, 1.0).toDouble();
      } else {
        title = 'Etap dziecka';
        subtitle = 'Otwórz przewodnik po etapie';
      }
    } else if (currentProfile?.status == ProfileStatus.planning) {
      title = 'Planowanie';
      subtitle = 'Przygotowania do dziecka';
    } else if (currentProfile?.status == ProfileStatus.knowledge) {
      title = 'Wiedza ogólna';
      subtitle = 'Odkrywaj tematy w swoim tempie';
      actionLabel = 'Przeglądaj wiedzę';
    }

    return Semantics(
      button: true,
      label: currentProfile?.status == ProfileStatus.knowledge
          ? 'Wiedza ogólna. Przeglądaj katalog Wiedza.'
          : 'Twój etap: $title. Otwórz przewodnik po etapie.',
      child: Material(
        color: LullabayColors.cream,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(22),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: LullabayColors.sage.withOpacity(0.45)),
              boxShadow: [
                BoxShadow(
                  color: LullabayColors.clay.withOpacity(0.06),
                  blurRadius: 16,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            currentProfile?.status == ProfileStatus.knowledge
                                ? 'WIEDZA'
                                : 'TWÓJ ETAP',
                            style: LullabayTypography.labelSmall.copyWith(
                              fontSize: 10,
                              color: LullabayColors.clay,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.1,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: LullabayTypography.displayLarge.copyWith(
                              fontSize: 22,
                              height: 1.12,
                              color: LullabayColors.charcoal,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: LullabayTypography.labelSmall.copyWith(
                              fontSize: 11,
                              color: LullabayColors.charcoal.withOpacity(0.72),
                            ),
                          ),
                          if (comparison != null) ...[
                            const SizedBox(height: 5),
                            Row(
                              children: [
                                Text(
                                  comparison.emoji,
                                  style: const TextStyle(fontSize: 15),
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    'Orientacyjnie: ${comparison.item}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: LullabayTypography.labelSmall.copyWith(
                                      fontSize: 10,
                                      color: LullabayColors.leaf,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              'Obrazowe porównanie, nie pomiar medyczny.',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: LullabayTypography.labelSmall.copyWith(
                                fontSize: 9,
                                color: LullabayColors.charcoal.withOpacity(0.55),
                              ),
                            ),
                          ],
                          const SizedBox(height: 8),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                actionLabel,
                                style: LullabayTypography.labelSmall.copyWith(
                                  fontSize: 11,
                                  color: LullabayColors.leaf,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 3),
                              const Icon(
                                Icons.arrow_forward,
                                size: 14,
                                color: LullabayColors.leaf,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    const _StagePathIllustration(),
                  ],
                ),
                if (progress != null) ...[
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 4,
                      backgroundColor: LullabayColors.sage.withOpacity(0.28),
                      valueColor:
                          const AlwaysStoppedAnimation(LullabayColors.leaf),
                    ),
                  ),
                ],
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
      child: Container(
        width: 72,
        height: 94,
        decoration: BoxDecoration(
          color: LullabayColors.sage.withOpacity(0.25),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(painter: _StagePathPainter()),
            ),
            const Positioned(
              right: 8,
              top: 8,
              child: Icon(
                Icons.spa_outlined,
                size: 20,
                color: LullabayColors.leaf,
              ),
            ),
            const Positioned(
              left: 9,
              bottom: 8,
              child: Icon(
                Icons.circle,
                size: 10,
                color: LullabayColors.clay,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StagePathPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = LullabayColors.leaf.withOpacity(0.46)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    final path = Path()
      ..moveTo(size.width * 0.18, size.height * 0.82)
      ..cubicTo(
        size.width * 0.78,
        size.height * 0.70,
        size.width * 0.08,
        size.height * 0.37,
        size.width * 0.77,
        size.height * 0.25,
      );
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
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
        fontSize: 20,
        color: LullabayColors.leaf,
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
        color: LullabayColors.charcoal.withOpacity(0.6),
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
              height: 176,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: recs.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(width: 10),
                itemBuilder: (context, index) =>
                    _RecommendationCard(rec: recs[index]),
              ),
            );
          },
          loading: () => const SizedBox(
            height: 150,
            child: Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          ),
          error: (e, _) => const _EmptyNote(
            'Nie udało się wczytać rekomendacji.',
          ),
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
      width: 188,
      height: 176,
      child: Material(
        color: LullabayColors.cream,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: () => context.push('/module/${rec.moduleId}'),
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: LullabayColors.sage.withOpacity(0.45)),
              boxShadow: [
                BoxShadow(
                  color: LullabayColors.clay.withOpacity(0.045),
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
                        color: LullabayColors.sage.withOpacity(0.32),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.lightbulb_outline,
                        size: 17,
                        color: LullabayColors.leaf,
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
                          color: LullabayColors.clay,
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
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: LullabayTypography.bodyMedium.copyWith(
                      fontSize: 13,
                      height: 1.35,
                      color: LullabayColors.charcoal,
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
                    color: LullabayColors.leaf,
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
          data: (events) {
            final now = DateTime.now();
            final upcoming = events.where((event) {
              return event.status == CalendarEventStatus.scheduled &&
                  !event.startsAt.isBefore(now);
            }).toList()
              ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
            if (upcoming.isEmpty) {
              return _EmptyNextEvent(
                onAdd: () => context.go('/kalendarz'),
              );
            }
            final event = upcoming.first;
            return InkWell(
              onTap: () => context.go('/kalendarz'),
              borderRadius: BorderRadius.circular(20),
              child: Container(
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
                      event.title,
                      style: LullabayTypography.bodyMedium.copyWith(
                        color: LullabayColors.charcoal,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${_formatDashboardDate(event.startsAt)} • '
                      '${_formatDashboardTime(event.startsAt)}',
                      style: LullabayTypography.labelSmall.copyWith(
                        color: LullabayColors.leaf,
                      ),
                    ),
                    if (event.reminderLabel != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Przypomnienie: ${event.reminderLabel}',
                        style: LullabayTypography.labelSmall.copyWith(
                          color: LullabayColors.charcoal.withOpacity(0.65),
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Text(
                      'Otwórz kalendarz',
                      style: LullabayTypography.labelSmall.copyWith(
                        color: LullabayColors.clay,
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
        color: LullabayColors.cream,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            message,
            style: LullabayTypography.bodyMedium.copyWith(
              color: LullabayColors.charcoal.withOpacity(0.75),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: onAdd,
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: LullabayColors.clay),
              foregroundColor: LullabayColors.clay,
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
                  foregroundColor: LullabayColors.leaf,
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
    final foreground = isPrimary ? LullabayColors.cream : LullabayColors.leaf;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Ink(
          decoration: BoxDecoration(
            color: isPrimary ? LullabayColors.leaf : LullabayColors.cream,
            borderRadius: BorderRadius.circular(24),
            border: isPrimary
                ? null
                : Border.all(color: LullabayColors.sage.withOpacity(0.65)),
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
    final interests = profile?.interests ?? [];
    final library = ref.watch(contentLibraryProvider).asData?.value;
    final modules = ref.watch(moduleContentsProvider).asData?.value;
    final recent = library?.recentArticles(limit: 2) ?? [];
    final favorites = library?.favoriteArticles.take(2).toList() ?? [];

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
                .map((interest) => Chip(
                      label: Text(interest),
                      backgroundColor: LullabayColors.sage.withOpacity(0.3),
                      side: BorderSide.none,
                      labelStyle: LullabayTypography.labelSmall.copyWith(
                        color: LullabayColors.leaf,
                      ),
                    ))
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
              color: LullabayColors.charcoal,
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
      color: LullabayColors.cream,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(icon, color: LullabayColors.clay, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      moduleTitle.toUpperCase(),
                      style: LullabayTypography.labelSmall.copyWith(
                        color: LullabayColors.clay,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      title,
                      style: LullabayTypography.bodyMedium.copyWith(
                        color: LullabayColors.charcoal,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      scope,
                      style: LullabayTypography.labelSmall.copyWith(
                        color: LullabayColors.leaf,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: LullabayColors.clay),
            ],
          ),
        ),
      ),
    );
  }
}
