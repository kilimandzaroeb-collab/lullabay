import 'package:go_router/go_router.dart';
import '../screens/home_screen.dart';
import '../screens/module_screen.dart';

class AppRouter {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const HomeScreen(),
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
      case 'pregnancy': return 'Ciąża';
      case 'sleep': return 'Sen';
      case 'nutrition': return 'Żywienie';
      case 'development': return 'Rozwój';
      case 'parenting': return 'Rodzicielstwo';
      case 'play': return 'Zabawy';
      default: return 'Moduł';
    }
  }
}
