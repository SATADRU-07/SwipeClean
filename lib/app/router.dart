import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/widgets/main_shell_scaffold.dart';
import '../features/analytics/screens/analytics_screen.dart';
import '../features/albums/screens/albums_screen.dart';
import '../features/cleaning/screens/category_detail_screen.dart';
import '../features/cleaning/screens/clean_hub_screen.dart';
import '../features/deletion_queue/screens/deletion_queue_screen.dart';
import '../features/duplicates/screens/duplicates_analysis_screen.dart';
import '../features/history/screens/history_screen.dart';
import '../features/home/screens/home_screen.dart';
import '../features/onboarding/screens/onboarding_screen.dart';
import '../features/permissions/screens/permissions_screen.dart';
import '../features/permissions/screens/preparing_gallery_screen.dart';
import '../features/settings/screens/settings_screen.dart';
import '../features/splash/screens/splash_screen.dart';
import '../features/swipe/screens/swipe_clean_screen.dart';

class AppRoutes {
  const AppRoutes._();

  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String permissions = '/permissions';
  static const String preparingGallery = '/preparing-gallery';
  static const String home = '/home';
  static const String clean = '/clean';
  static const String analytics = '/analytics';
  static const String history = '/history';
  static const String settings = '/settings';
  static const String swipe = '/swipe';
  static const String category = '/category';
  static const String mediaPreview = '/media-preview';
  static const String albums = '/albums';
  static const String duplicates = '/duplicates';
  static const String similar = '/similar';
  static const String deletionQueue = '/deletion-queue';
  static const String cleaningResults = '/cleaning-results';
}

final _rootNavigatorKey = GlobalKey<NavigatorState>();

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: AppRoutes.splash,
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.permissions,
        builder: (context, state) => const PermissionsScreen(),
      ),
      GoRoute(
        path: AppRoutes.preparingGallery,
        builder: (context, state) => const PreparingGalleryScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainShellScaffold(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.clean,
                builder: (context, state) => const CleanHubScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.analytics,
                builder: (context, state) => const AnalyticsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.history,
                builder: (context, state) => const HistoryScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.settings,
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.swipe,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final mode = state.uri.queryParameters['mode'] ?? 'quick';
          final albumId = state.uri.queryParameters['albumId'];
          final albumName = state.uri.queryParameters['albumName'];
          final dateFilter = state.uri.queryParameters['dateFilter'] ?? 'all';
          final sortOption =
              state.uri.queryParameters['sortOption'] ?? 'newest';
          return SwipeCleanScreen(
            mode: mode,
            albumId: albumId,
            albumName: albumName,
            dateFilter: dateFilter,
            sortOption: sortOption,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.duplicates,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) =>
            const DuplicatesAnalysisScreen(initialTab: 0),
      ),
      GoRoute(
        path: AppRoutes.similar,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) =>
            const DuplicatesAnalysisScreen(initialTab: 1),
      ),
      GoRoute(
        path: AppRoutes.category,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final mode = state.uri.queryParameters['mode'] ?? 'photos';
          return CategoryDetailScreen(mode: mode);
        },
      ),
      GoRoute(
        path: AppRoutes.albums,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const AlbumsScreen(),
      ),
      GoRoute(
        path: AppRoutes.deletionQueue,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const DeletionQueueScreen(),
      ),
    ],
  );
});
