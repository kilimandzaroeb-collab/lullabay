import 'package:go_router/go_router.dart';

import '../../data/repositories/user_profile_repository.dart';
import '../screens/home_screen.dart';
import '../screens/module_screen.dart';
import '../screens/onboarding_screen.dart';
import '../screens/profile_screen.dart';

class AppRouter {
  final router = GoRouter(
    initialLocation: '/',
    // Bez profilu → onboarding. Z profilem → ekran główny.
    redirect: (context, state) async {
      final repo = UserProfileRepository();
      final profile = await repo.getProfile();
      final isOnboarding = state.matchedLocation == '/onboarding';
      if (profile == null && !isOnboarding) return '/onboarding';
      if (profile != null && isOnboarding) return '/';
      return null;
    },
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/profile',
        builder: (context, state) => const ProfileScreen(),
      ),
      GoRoute(
        path: '/module/:id',
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? 'pregnancy';
          final title = _moduleTitle(id);
          return ModuleScreen(moduleId: id, title: title);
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
