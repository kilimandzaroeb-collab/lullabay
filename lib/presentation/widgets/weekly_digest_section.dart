import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:lullabay/core/design/colors.dart';
import 'package:lullabay/core/design/typography.dart';
import 'package:lullabay/core/providers/calendar_providers.dart';
import 'package:lullabay/core/providers/content_library_provider.dart';
import 'package:lullabay/core/providers/content_providers.dart';
import 'package:lullabay/core/providers/daily_suggestion_provider.dart';
import 'package:lullabay/core/providers/profile_providers.dart';
import 'package:lullabay/data/models/calendar_event.dart';
import 'package:lullabay/data/models/content_library.dart';
import 'package:lullabay/data/models/user_profile.dart';
import 'package:lullabay/data/sources/module_json_loader.dart';
import 'package:lullabay/domain/use_cases/daily_suggestion_service.dart';

/// Spokojne tygodniowe podsumowanie: materiały, wydarzenia i jedna propozycja.
class WeeklyDigestSection extends ConsumerWidget {
  const WeeklyDigestSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider).asData?.value;
    final settings = ref.watch(dailySuggestionSettingsProvider).asData?.value;
    final library = ref.watch(contentLibraryProvider).asData?.value;
    final modules = ref.watch(moduleContentsProvider).asData?.value;
    final eventsSnapshot = ref.watch(calendarEventsProvider).asData?.value;
    final events = eventsSnapshot?.events ?? const [];
    final now = DateTime.now();

    if (profile == null ||
        profile.status.pausesPregnancyContent ||
        settings == null ||
        library == null ||
        modules == null ||
        !settings.shouldShowWeeklyDigestOn(now)) {
      return const SizedBox.shrink();
    }

    final weekStart = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - DateTime.monday));
    final paused = profile.status.pausesPregnancyContent;
    final recent = library
        .recentArticles(limit: ContentLibraryState.maxRecentArticles)
        .where((entry) => !entry.lastOpenedAt.isBefore(weekStart))
        .where((entry) => !paused || entry.article.moduleId != 'pregnancy')
        .take(2)
        .toList();
    final favorites = library.favoriteArticles
        .where((article) => !paused || article.moduleId != 'pregnancy')
        .take(2)
        .toList();
    final upcomingEvents = events.where((event) {
      return event.status == CalendarEventStatus.scheduled &&
          !event.startsAt.isBefore(now) &&
          !event.startsAt.isAfter(now.add(const Duration(days: 7)));
    }).toList()
      ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
    final nextWeekSuggestion = DailySuggestionService.forProfile(
      profile: profile,
      modules: modules,
      date: now.add(const Duration(days: 7)),
      mutedTopicIds: settings.mutedTopicIds,
    );

    return _WeeklyDigestCard(
      recent: recent,
      favorites: favorites,
      upcomingEvents: upcomingEvents.take(2).toList(),
      modules: modules,
      nextWeekSuggestion: nextWeekSuggestion,
      onOpenArticle: (article) => _openArticle(context, ref, article),
      onOpenCalendar: () => context.go('/kalendarz'),
      onOpenSuggestion: nextWeekSuggestion == null
          ? null
          : () => _openArticle(
                context,
                ref,
                nextWeekSuggestion.article,
              ),
      onDismiss: () => _dismiss(context, ref, now),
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
      // Materiał pozostaje dostępny, nawet jeśli historia nie została zapisana.
    }
    if (!context.mounted) return;
    context.push('/module/${article.moduleId}?stage=${article.stageIndex}');
  }

  Future<void> _dismiss(
    BuildContext context,
    WidgetRef ref,
    DateTime now,
  ) async {
    try {
      await ref
          .read(dailySuggestionSettingsProvider.notifier)
          .dismissWeeklyDigest(date: now);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Nie udało się ukryć podsumowania.')),
        );
      }
    }
  }
}

class _WeeklyDigestCard extends StatelessWidget {
  final List<RecentArticleEntry> recent;
  final List<ArticleReference> favorites;
  final List<CalendarEvent> upcomingEvents;
  final Map<String, ModuleContent> modules;
  final DailySuggestion? nextWeekSuggestion;
  final ValueChanged<ArticleReference> onOpenArticle;
  final VoidCallback onOpenCalendar;
  final VoidCallback? onOpenSuggestion;
  final VoidCallback onDismiss;

  const _WeeklyDigestCard({
    required this.recent,
    required this.favorites,
    required this.upcomingEvents,
    required this.modules,
    required this.nextWeekSuggestion,
    required this.onOpenArticle,
    required this.onOpenCalendar,
    required this.onOpenSuggestion,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final suggestion = nextWeekSuggestion;
    final savedArticles = <ArticleReference>[];
    for (final article in [...recent.map((entry) => entry.article), ...favorites]) {
      if (!savedArticles.any((saved) => saved.id == article.id)) {
        savedArticles.add(article);
      }
      if (savedArticles.length == 3) break;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.lullabayColors.cream,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: context.lullabayColors.clay.withOpacity(0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome_outlined, color: context.lullabayColors.clay),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Wasz tydzień w pigułce',
                  style: LullabayTypography.displayLarge.copyWith(
                    fontSize: 20,
                    color: context.lullabayColors.leaf,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Pomiń podsumowanie do przyszłego tygodnia',
                onPressed: onDismiss,
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Spokojny przegląd — bez ocen, serii i nadrabiania.',
            style: LullabayTypography.labelSmall.copyWith(
              color: context.lullabayColors.mutedText,
            ),
          ),
          const SizedBox(height: 16),
          if (savedArticles.isNotEmpty) ...[
            _DigestLabel('Materiały, do których możesz wrócić'),
            const SizedBox(height: 6),
            for (final article in savedArticles)
              _DigestArticleTile(
                article: article,
                modules: modules,
                onTap: () => onOpenArticle(article),
              ),
            const SizedBox(height: 12),
          ] else ...[
            Text(
              'Nie ma tu nic do nadrabiania. Zapisane i otwarte materiały '
              'pojawią się, jeśli będziesz mieć ochotę do nich wrócić.',
              style: LullabayTypography.bodyMedium.copyWith(
                color: context.lullabayColors.mutedText,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 12),
          ],
          _DigestLabel('Nadchodzące wydarzenia'),
          const SizedBox(height: 6),
          if (upcomingEvents.isEmpty)
            Text(
              'Brak wydarzeń w najbliższym tygodniu.',
              style: LullabayTypography.labelSmall.copyWith(
                color: context.lullabayColors.mutedText,
              ),
            )
          else
            for (final event in upcomingEvents)
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: InkWell(
                  onTap: onOpenCalendar,
                  child: Row(
                    children: [
                      Icon(
                        Icons.event_outlined,
                        size: 18,
                        color: context.lullabayColors.clay,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          event.title,
                          style: LullabayTypography.bodyMedium.copyWith(
                            color: context.lullabayColors.charcoal,
                          ),
                        ),
                      ),
                      Text(
                        _formatDate(event.startsAt),
                        style: LullabayTypography.labelSmall.copyWith(
                          color: context.lullabayColors.leaf,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          const SizedBox(height: 12),
          if (suggestion != null) ...[
            _DigestLabel('Jedna propozycja na kolejny tydzień'),
            const SizedBox(height: 6),
            Text(
              suggestion.text,
              style: LullabayTypography.bodyMedium.copyWith(
                color: context.lullabayColors.charcoal,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: onOpenSuggestion,
              icon: const Icon(Icons.menu_book_outlined),
              label: const Text('Zobacz materiał'),
            ),
          ],
        ],
      ),
    );
  }

  static String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}';
}

class _DigestArticleTile extends StatelessWidget {
  final ArticleReference article;
  final Map<String, ModuleContent> modules;
  final VoidCallback onTap;

  const _DigestArticleTile({
    required this.article,
    required this.modules,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final module = modules[article.moduleId];
    if (module == null || article.stageIndex >= module.stages.length) {
      return const SizedBox.shrink();
    }
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: Icon(Icons.menu_book_outlined, color: context.lullabayColors.clay),
      title: Text(module.stages[article.stageIndex].title),
      subtitle: Text(module.title),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}

class _DigestLabel extends StatelessWidget {
  final String text;
  const _DigestLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: LullabayTypography.bodyMedium.copyWith(
        color: context.lullabayColors.charcoal,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}
