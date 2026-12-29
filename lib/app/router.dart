import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../presentation/auth/forgot_password_screen.dart';
import '../presentation/auth/login_screen.dart';
import '../presentation/courses/course_detail_screen.dart';
import '../presentation/courses/explore_screen.dart';
import '../presentation/courses/my_courses_screen.dart';
import '../presentation/home/home_screen.dart';
import '../presentation/lessons/lesson_viewer_screen.dart';
import '../presentation/profile/account_settings_screen.dart';
import '../presentation/profile/profile_screen.dart';
import '../presentation/profile/sync_diagnostics_screen.dart';
import '../presentation/secondary/bookmarks_screen.dart';
import '../presentation/secondary/course_chat_screen.dart';
import '../presentation/secondary/course_reviews_screen.dart';
import '../presentation/secondary/notes_hub_screen.dart';
import '../presentation/secondary/notifications_screen.dart';
import '../presentation/secondary/watch_history_screen.dart';
import '../presentation/shared/app_shell.dart';
import '../presentation/splash/splash_screen.dart';
import '../presentation/state/auth_notifier.dart';

final Provider<GoRouter> appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = ValueNotifier<int>(0);
  ref.listen(authProvider, (_, _) => refreshNotifier.value++);
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final auth = ref.read(authProvider);
      final loc = state.matchedLocation;
      if (auth.isLoading) return loc == '/splash' ? null : '/splash';
      final isSignedIn = auth.value != null;
      final isAuthRoute = loc == '/login' || loc == '/forgot-password';
      if (!isSignedIn && !isAuthRoute) return '/login';
      if (isSignedIn && (isAuthRoute || loc == '/splash')) return '/home';
      return null;
    },
    routes: <RouteBase>[
      GoRoute(
        path: '/splash',
        builder: (_, _) => const SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (_, _) => const LoginScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (_, _) => const ForgotPasswordScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AdaptiveAppShell(navigationShell: shell),
        branches: <StatefulShellBranch>[
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/courses',
                builder: (_, _) => const MyCoursesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/explore',
                builder: (_, _) => const ExploreScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/profile',
                builder: (_, _) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/course/:courseId',
        builder: (_, state) => CourseDetailScreen(
          courseId: state.pathParameters['courseId']!,
        ),
      ),
      GoRoute(
        path: '/course/:courseId/chat',
        builder: (_, state) => CourseChatScreen(
          courseId: state.pathParameters['courseId']!,
        ),
      ),
      GoRoute(
        path: '/course/:courseId/reviews',
        builder: (_, state) => CourseReviewsScreen(
          courseId: state.pathParameters['courseId']!,
        ),
      ),
      GoRoute(
        path: '/lesson/:courseId/:lessonId',
        builder: (_, state) => LessonViewerScreen(
          courseId: state.pathParameters['courseId']!,
          lessonId: state.pathParameters['lessonId']!,
          initialSeekSeconds: int.tryParse(
            state.uri.queryParameters['at'] ?? '',
          ),
        ),
      ),
      GoRoute(
        path: '/bookmarks',
        builder: (_, _) => const BookmarksScreen(),
      ),
      GoRoute(
        path: '/history',
        builder: (_, _) => const WatchHistoryScreen(),
      ),
      GoRoute(
        path: '/notes',
        builder: (_, _) => const NotesHubScreen(),
      ),
      GoRoute(
        path: '/notifications',
        builder: (_, _) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/sync-diagnostics',
        builder: (_, _) => const SyncDiagnosticsScreen(),
      ),
      GoRoute(
        path: '/account',
        builder: (_, _) => const AccountSettingsScreen(),
      ),
    ],
  );
});
