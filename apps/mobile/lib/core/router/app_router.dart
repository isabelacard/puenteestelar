import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/auth_screen.dart';
import '../../features/auth/presentation/forgot_password_screen.dart';
import '../../features/auth/presentation/verify_email_screen.dart';
import '../../features/auth/presentation/welcome_screen.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../../features/badges/presentation/badges_screen.dart';
import '../../features/characters/domain/character_model.dart';
import '../../features/characters/presentation/customize_character_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/home/presentation/planet_detail_screen.dart';
import '../../features/home/presentation/tutorial_help_screen.dart';
import '../../features/home/providers/home_provider.dart';
import '../../features/onboarding/presentation/onboarding_character_screen.dart';
import '../../features/onboarding/presentation/onboarding_tutorial_screen.dart';
import '../../features/profile/presentation/edit_profile_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/review/presentation/review_session_screen.dart';
import '../../features/teaching/presentation/teaching_session_screen.dart';
import '../widgets/cosmic_background.dart';
import '../widgets/puente_nav_bar.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

class _AuthRouterRefresh extends ChangeNotifier {
  _AuthRouterRefresh(Ref ref) {
    ref.listen<AuthState>(authProvider, (prev, next) {
      if (prev?.isAuthenticated != next.isAuthenticated ||
          prev?.hasCheckedSession != next.hasCheckedSession ||
          prev?.onboardingCompleted != next.onboardingCompleted) {
        notifyListeners();
      }
    });
  }
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshListenable = _AuthRouterRefresh(ref);
  ref.onDispose(refreshListenable.dispose);

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/',
    refreshListenable: refreshListenable,
    redirect: (context, state) {
      final auth = ref.read(authProvider);
      if (!auth.hasCheckedSession) return null;

      final loc = state.matchedLocation;
      final isPublicRoute =
          loc == '/' ||
          loc == '/auth' ||
          loc == '/forgot-password' ||
          loc == '/verify-email';

      if (!auth.isAuthenticated) {
        return isPublicRoute ? null : '/auth?tab=login';
      }

      if (isPublicRoute) {
        return auth.onboardingCompleted ? '/home' : '/onboarding/tutorial';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/',
        name: 'welcome',
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: '/auth',
        name: 'auth',
        builder: (context, state) {
          final tab = state.uri.queryParameters['tab'];
          return AuthScreen(initialIsSignUp: tab != 'login');
        },
      ),
      GoRoute(
        path: '/forgot-password',
        name: 'forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/verify-email',
        name: 'verify-email',
        builder: (context, state) {
          final email = state.uri.queryParameters['email'] ?? '';
          final cooldown =
              int.tryParse(state.uri.queryParameters['cooldown'] ?? '') ?? 60;
          final autoResend = state.uri.queryParameters['autoResend'] == '1';
          return VerifyEmailScreen(
            email: email,
            initialCooldown: cooldown,
            autoResend: autoResend,
          );
        },
      ),
      GoRoute(
        path: '/onboarding/tutorial',
        name: 'onboarding-tutorial',
        builder: (context, state) => const OnboardingTutorialScreen(),
      ),
      GoRoute(
        path: '/onboarding/caregiver',
        name: 'onboarding-caregiver',
        builder: (context, state) => const OnboardingCharacterScreen(
          role: CharacterRole.caregiver,
        ),
      ),
      GoRoute(
        path: '/onboarding/child',
        name: 'onboarding-child',
        builder: (context, state) => const OnboardingCharacterScreen(
          role: CharacterRole.child,
        ),
      ),
      GoRoute(
        path: '/home/planet/:planetId',
        name: 'planet-detail',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final planetId = state.pathParameters['planetId'] ?? 'familia';
          return PlanetDetailScreen(planetId: planetId);
        },
      ),
      GoRoute(
        path: '/teach/:planetId/:levelNumber',
        name: 'teach-level',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final planetId = state.pathParameters['planetId'] ?? 'familia';
          final levelNumber =
              int.tryParse(state.pathParameters['levelNumber'] ?? '1') ?? 1;
          return TeachingSessionScreen(
            planetId: planetId,
            levelNumber: levelNumber,
          );
        },
      ),
      GoRoute(
        path: '/review/:planetId/:levelNumber',
        name: 'review-level',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final planetId = state.pathParameters['planetId'] ?? 'familia';
          final levelNumber =
              int.tryParse(state.pathParameters['levelNumber'] ?? '1') ?? 1;
          return ReviewSessionScreen(
            planetId: planetId,
            levelNumber: levelNumber,
          );
        },
      ),
      GoRoute(
        path: '/profile/edit',
        name: 'edit-profile',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const EditProfileScreen(),
      ),
      GoRoute(
        path: '/tutorial-help',
        name: 'tutorial-help',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final mode = state.uri.queryParameters['mode'];
          return TutorialHelpScreen(
            initialMode:
                mode == 'review' ? GameMode.review : GameMode.teaching,
          );
        },
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return _MainShellScaffold(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                name: 'home',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/badges',
                name: 'badges',
                builder: (context, state) => const BadgesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/customize',
                name: 'customize',
                builder: (context, state) => const CustomizeCharacterScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                name: 'profile',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

class _MainShellScaffold extends StatelessWidget {
  const _MainShellScaffold({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return ResponsiveMobileFrame(
      child: Scaffold(
        extendBody: true,
        body: Stack(
          children: [
            Positioned.fill(child: navigationShell),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: PuenteNavBar(
                currentIndex: navigationShell.currentIndex,
                onTap: (index) {
                  navigationShell.goBranch(
                    index,
                    initialLocation: index == navigationShell.currentIndex,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
