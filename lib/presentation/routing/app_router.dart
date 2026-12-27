import 'package:go_router/go_router.dart';

import '../../data/models/c8_video_project.dart';
import '../../data/models/care_entry.dart';
import '../../data/repositories/user_profile_repository.dart';
import '../screens/ask_screen.dart';
import '../screens/b6_guest_task_screen.dart';
import '../screens/b6_task_share_screen.dart';
import '../screens/calendar_screen.dart';
import '../screens/c8_video_capture_screen.dart';
import '../screens/c8_video_preview_screen.dart';
import '../screens/c8_video_year_screen.dart';
import '../screens/c9_soothing_sounds_screen.dart';
import '../screens/c10_monthly_comparison_screen.dart';
import '../screens/c11_memory_map_screen.dart';
import '../screens/care_log_screen.dart';
import '../screens/dashboard_screen.dart';
import '../screens/guest_demo_screen.dart';
import '../screens/health_timeline_screen.dart';
import '../screens/knowledge_screen.dart';
import '../screens/main_shell.dart';
import '../screens/memory_album_screen.dart';
import '../screens/module_screen.dart';
import '../screens/onboarding_screen.dart';
import '../screens/parent_voice_stories_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/profile_tab_screen.dart';
import '../screens/stage_screen.dart';
import '../screens/support_share_card_screen.dart';
import '../screens/time_capsule_screen.dart';
import '../widgets/route_back_button.dart';

class AppRouter {
  final router = GoRouter(
    initialLocation: '/',
    // Bez profilu → onboarding. Z profilem → powłoka z dolną nawigacją.
    redirect: (context, state) async {
      // The B6 guest entry is a deliberately isolated route: do not read the
      // device owner's local profile just to decide whether a guest can enter.
      final isB6Guest = state.matchedLocation == '/b6/guest';
      if (isB6Guest) return null;

      final repo = UserProfileRepository();
      final profile = await repo.getProfile();
      final isOnboarding = state.matchedLocation == '/onboarding';
      final isGuestDemo = state.matchedLocation == '/pokaz';
      if (profile == null && !isOnboarding && !isGuestDemo) {
        return '/onboarding';
      }
      if (profile != null && isOnboarding) return '/';
      return null;
    },
    routes: [
      // Powłoka z dolną nawigacją: Dla mnie, Etap, Wiedza, Kalendarz, Profil.
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            MainShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/',
                builder: (context, state) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/etap',
                builder: (context, state) => const StageScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/wiedza',
                builder: (context, state) => KnowledgeScreen(
                  initialCollection: state.uri.queryParameters['collection'],
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/kalendarz',
                builder: (context, state) => const CalendarScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profil',
                builder: (context, state) => const ProfileTabScreen(),
              ),
            ],
          ),
        ],
      ),
      // Ekrany poza powłoką (pushowane na wierzchu).
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/pokaz',
        builder: (context, state) => GuestDemoScreen(
          fallbackLocation: state.extra is String
              ? state.extra as String
              : '/onboarding',
        ),
      ),
      GoRoute(
        path: '/b6/guest',
        builder: (context, state) =>
            B6GuestTaskScreen(inviteToken: state.uri.queryParameters['token']),
      ),
      GoRoute(
        path: '/b6/share',
        builder: (context, state) => const RouteBackScope(
          fallbackLocation: '/profil',
          child: B6TaskShareScreen(),
        ),
      ),
      GoRoute(
        path: '/karta-wsparcia',
        builder: (context, state) => const SupportShareCardScreen(),
      ),
      GoRoute(
        path: '/bajki-glos-rodzica',
        builder: (context, state) => const RouteBackScope(
          fallbackLocation: '/profil',
          child: ParentVoiceStoriesScreen(),
        ),
      ),
      GoRoute(
        path: '/skrzynka-czasu',
        builder: (context, state) => const RouteBackScope(
          fallbackLocation: '/profil',
          child: TimeCapsuleScreen(),
        ),
      ),
      GoRoute(
        path: '/album-wspomnien',
        builder: (context, state) => const RouteBackScope(
          fallbackLocation: '/profil',
          child: MemoryAlbumScreen(),
        ),
      ),
      GoRoute(
        path: '/film-roku',
        builder: (context, state) => const RouteBackScope(
          fallbackLocation: '/profil',
          child: C8VideoYearScreen(),
        ),
      ),
      GoRoute(
        path: '/film-roku/nagraj',
        builder: (context, state) => const RouteBackScope(
          fallbackLocation: '/film-roku',
          child: C8VideoCaptureScreen(),
        ),
      ),
      GoRoute(
        path: '/film-roku/sekwencja',
        builder: (context, state) {
          final clips = state.extra;
          if (clips is! List<C8VideoClip>) {
            return const RouteBackScope(
              fallbackLocation: '/film-roku',
              child: C8VideoYearScreen(),
            );
          }
          return RouteBackScope(
            fallbackLocation: '/film-roku',
            child: C8VideoPreviewScreen.sequence(clips: clips),
          );
        },
      ),
      GoRoute(
        path: '/film-roku/podglad',
        builder: (context, state) {
          final draft = state.extra;
          if (draft is! C8VideoFilmDraft) {
            return const RouteBackScope(
              fallbackLocation: '/film-roku',
              child: C8VideoYearScreen(),
            );
          }
          return RouteBackScope(
            fallbackLocation: '/film-roku',
            child: C8VideoPreviewScreen.film(draft: draft),
          );
        },
      ),
      GoRoute(
        path: '/dzwieki-tla',
        builder: (context, state) => const RouteBackScope(
          fallbackLocation: '/profil',
          child: C9SoothingSoundsScreen(),
        ),
      ),
      GoRoute(
        path: '/profile',
        builder: (context, state) => const RouteBackScope(
          fallbackLocation: '/profil',
          child: ProfileScreen(),
        ),
      ),
      GoRoute(
        path: '/zapytaj',
        builder: (context, state) => const RouteBackScope(
          fallbackLocation: '/wiedza',
          child: AskScreen(),
        ),
      ),
      GoRoute(
        path: '/opieka',
        builder: (context, state) => RouteBackScope(
          fallbackLocation: '/',
          child: CareLogScreen(
            initialType: state.uri.queryParameters['add'] == 'feeding'
                ? CareEntryType.feeding
                : null,
          ),
        ),
      ),
      GoRoute(
        path: '/opieka/porownanie',
        builder: (context, state) => const RouteBackScope(
          fallbackLocation: '/opieka',
          child: C10MonthlyComparisonScreen(),
        ),
      ),
      GoRoute(
        path: '/opieka/mapa-wspomnien',
        builder: (context, state) => const RouteBackScope(
          fallbackLocation: '/opieka',
          child: C11MemoryMapScreen(),
        ),
      ),
      GoRoute(
        path: '/opieka/os-czasu',
        builder: (context, state) => const RouteBackScope(
          fallbackLocation: '/opieka',
          child: HealthTimelineScreen(),
        ),
      ),
      GoRoute(
        path: '/module/:id',
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? 'pregnancy';
          final title = _moduleTitle(id);
          final selectedStageIndex = int.tryParse(
            state.uri.queryParameters['stage'] ?? '',
          );
          return RouteBackScope(
            fallbackLocation: '/wiedza',
            child: ModuleScreen(
              moduleId: id,
              title: title,
              selectedStageIndex: selectedStageIndex,
            ),
          );
        },
      ),
    ],
  );

  static String _moduleTitle(String id) {
    switch (id) {
      case 'pregnancy':
        return 'Ciąża';
      case 'sleep':
        return 'Sen';
      case 'nutrition':
        return 'Żywienie';
      case 'development':
        return 'Rozwój';
      case 'parenting':
        return 'Rodzicielstwo';
      case 'play':
        return 'Zabawy';
      default:
        return 'Moduł';
    }
  }
}
