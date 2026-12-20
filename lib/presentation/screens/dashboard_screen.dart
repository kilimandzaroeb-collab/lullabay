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
import 'package:lullabay/data/models/user_profile.dart';
import 'package:lullabay/data/sources/module_json_loader.dart';
import 'package:lullabay/domain/use_cases/pregnancy_calculator.dart';
import 'package:lullabay/domain/use_cases/recommendation_service.dart';
import 'package:lullabay/presentation/widgets/daily_suggestion_section.dart';
import 'package:lullabay/presentation/widgets/stage_summary_card.dart';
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

/// Dashboard „Dla mnie" — osobiste centrum aplikacji (plan, sekcja 5).
///
/// Kolejność treści wg planu: nagłówek kontekstowy → karta etapu →
/// najważniejsze teraz → najbliższe wydarzenie → skróty → dla Ciebie.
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

  String _stageSubtitle() {
    final p = profile;
    if (p == null) return '';
    switch (p.status) {
      case ProfileStatus.pregnancy:
        if (p.dueDate != null) {
          final info = PregnancyCalculator.fromDueDate(p.dueDate!);
          return '${info.week}. tydzień ciąży';
        }
        return 'Ciąża';
      case ProfileStatus.baby:
        if (p.birthDate != null) {
          final age = PregnancyCalculator.fromBirthDate(p.birthDate!);
          return '${age.label} życia dziecka';
        }
        return 'Dziecko';
      case ProfileStatus.planning:
        return 'Przygotowania do dziecka';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1) Nagłówek kontekstowy
          LullabayAnimations.fadeSlideUp(
            child: Text(
              _greeting(),
              style: LullabayTypography.displayLarge.copyWith(
                color: LullabayColors.clay,
              ),
            ),
          ),
          const SizedBox(height: 4),
          LullabayAnimations.fadeSlideUp(
            duration: const Duration(milliseconds: 800),
            child: Text(
              _stageSubtitle(),
              style: LullabayTypography.bodyMedium.copyWith(
                color: LullabayColors.charcoal.withOpacity(0.7),
              ),
            ),
          ),
          const SizedBox(height: 28),

          // 2) Karta etapu
          LullabayAnimations.fadeSlideUp(
            duration: const Duration(milliseconds: 900),
            child: StageSummaryCard(
              profile: profile,
              showPregnancySizeComparison: true,
              onTap: () => context.go('/etap'),
            ),
          ),
          if (profile?.status == ProfileStatus.baby) ...[
            const SizedBox(height: 16),
            const _CareDiaryShortcut(),
          ],
          const SizedBox(height: 24),
          const DailySuggestionSection(),
          const SizedBox(height: 32),

          // 3) Najważniejsze teraz
          _RecommendationsSection(),
          const SizedBox(height: 32),

          // 4) Najbliższe wydarzenie
          _NextEventSection(),
          const SizedBox(height: 32),

          // 5) Skróty
          _ShortcutsSection(),
          const SizedBox(height: 32),

          // 6) Tygodniowe podsumowanie bez ocen i zaległości.
          const WeeklyDigestSection(),
          const SizedBox(height: 32),

          // 7) Dla Ciebie
          _ForYouSection(profile: profile),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

/// Quick access to the care diary and one-handed feeding entry from the baby context.
class _CareDiaryShortcut extends StatelessWidget {
  const _CareDiaryShortcut();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: LullabayColors.cream,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: LullabayColors.sage.withOpacity(0.55)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Dziennik codziennej opieki',
            style: LullabayTypography.bodyMedium.copyWith(
              color: LullabayColors.charcoal,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Zapisuj tylko to, co jest dla Was przydatne. Wpisy możesz później zmienić lub usunąć.',
            style: LullabayTypography.labelSmall.copyWith(
              color: LullabayColors.charcoal.withOpacity(0.68),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => context.push('/opieka?add=feeding'),
              icon: const Icon(Icons.add),
              label: const Text('Dodaj karmienie'),
              style: ElevatedButton.styleFrom(
                backgroundColor: LullabayColors.clay,
                foregroundColor: LullabayColors.cream,
                minimumSize: const Size.fromHeight(46),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => context.push('/opieka'),
              icon: const Icon(Icons.history, size: 18),
              label: const Text('Otwórz historię'),
            ),
          ),
        ],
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

/// Sekcja „Najważniejsze teraz" — rekomendacje z książek.
class _RecommendationsSection extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recsAsync = ref.watch(recommendationsProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle('Najważniejsze teraz'),
        const SizedBox(height: 12),
        recsAsync.when(
          data: (recs) {
            if (recs.isEmpty) {
              return const _EmptyNote(
                'Brak rekomendacji dla Twojego etapu.',
              );
            }
            return Column(
              children: recs
                  .map((rec) => _RecommendationCard(rec: rec))
                  .toList(),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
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

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => context.push('/module/${rec.moduleId}'),
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: LullabayColors.cream,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: LullabayColors.sage.withOpacity(0.5),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.lightbulb_outline,
                    color: LullabayColors.clay,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      rec.text,
                      style: LullabayTypography.bodyMedium.copyWith(
                        color: LullabayColors.charcoal,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                rec.reason,
                style: LullabayTypography.labelSmall.copyWith(
                  color: LullabayColors.leaf.withOpacity(0.9),
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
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

/// Sekcja „Skróty" (plan, sekcja 5.1 pkt 5).
class _ShortcutsSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle('Skróty'),
        const SizedBox(height: 12),
        Row(
          children: [
            _ShortcutCard(
              icon: Icons.help_outline,
              label: 'Zapytaj',
              onTap: () => context.go('/wiedza'),
            ),
            const SizedBox(width: 12),
            _ShortcutCard(
              icon: Icons.search,
              label: 'Wyszukaj wiedzę',
              onTap: () => context.go('/wiedza'),
            ),
            const SizedBox(width: 12),
            _ShortcutCard(
              icon: Icons.notifications_outlined,
              label: 'Dodaj przypomnienie',
              onTap: () => context.go('/kalendarz'),
            ),
          ],
        ),
      ],
    );
  }
}

class _ShortcutCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ShortcutCard({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 8),
          decoration: BoxDecoration(
            color: LullabayColors.cream,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              Icon(icon, size: 28, color: LullabayColors.clay),
              const SizedBox(height: 8),
              Text(
                label,
                style: LullabayTypography.labelSmall.copyWith(
                  color: LullabayColors.charcoal.withOpacity(0.8),
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
            ],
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
