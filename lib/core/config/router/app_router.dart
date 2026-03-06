import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../features/auth/presentation/screens/splash_screen.dart';
import '../../../features/auth/presentation/screens/login_screen.dart';
import '../../../features/auth/presentation/screens/register_screen.dart';
import '../../../features/auth/presentation/screens/home_screen.dart';
import '../../../features/auth/presentation/providers/auth_provider.dart';
import 'go_router_refresh_stream.dart';
import '../../../features/profile/presentation/screens/profile_wizard_screen.dart';
import '../../../features/transport/presentation/screens/transport_home_screen.dart';
import '../../../shared/screens/critical_permissions_screen.dart';

/// Provider for the GoRouter instance.
/// This allows the router to react to auth state changes and permissions.
final appRouterProvider = Provider<GoRouter>((ref) {
  final authNotifier = ref.read(authProvider.notifier);

  return GoRouter(
    initialLocation: '/',
    debugLogDiagnostics: kDebugMode,
    refreshListenable: GoRouterRefreshStream(authNotifier.stream),

    // Redirect based on auth state and permissions
    redirect: (context, state) {
      final authState = ref.read(authProvider);
      final isLoggedIn = authState.isAuthenticated;
      final hasRehydrated = authState.hasRehydrated;

      final isOnSplash = state.matchedLocation == '/';
      final isOnAuthPage =
          state.matchedLocation == '/login' ||
          state.matchedLocation == '/register';

      debugPrint(
        '[Router] Redirect check: '
        'path=${state.matchedLocation}, '
        'isLoggedIn=$isLoggedIn, '
        'hasRehydrated=$hasRehydrated',
      );

      // Don't redirect until rehydration is complete
      if (!hasRehydrated) {
        debugPrint('[Router] Not rehydrated, staying on splash/waiting');
        if (!isOnSplash) {
          return '/';
        }
        return null;
      }

      // If on splash and rehydrated, let splash handle navigation
      if (isOnSplash) {
        debugPrint('[Router] On splash, letting screen handle it');
        return null;
      }

      // If not logged in and not on auth page, go to login
      if (!isLoggedIn && !isOnAuthPage) {
        debugPrint(
          '[Router] Not logged in, redirecting to /login from ${state.matchedLocation}',
        );
        return '/login';
      }

      // If logged in and on auth page, go to home
      if (isLoggedIn && isOnAuthPage) {
        debugPrint('[Router] Logged in and on auth page, redirecting to /home');
        return '/home';
      }

      return null;
    },

    routes: [
      // Splash screen - initial route
      GoRoute(
        path: '/',
        name: 'splash',
        builder: (context, state) => const SplashScreen(),
      ),

      // Login screen
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),

      // Register screen
      GoRoute(
        path: '/register',
        name: 'register',
        builder: (context, state) => const RegisterScreen(),
      ),

      // Permissions screen - after auth, before home
      GoRoute(
        path: '/permissions',
        name: 'permissions',
        builder: (context, state) => const CriticalPermissionsScreen(),
      ),

      // Home screen (Main Ride Interface)
      GoRoute(
        path: '/home',
        name: 'home',
        builder: (context, state) => const TransportHomeScreen(),
      ),

      // Welcome screen (Old Placeholder)
      GoRoute(
        path: '/welcome',
        name: 'welcome',
        builder: (context, state) => const HomeScreen(),
      ),

      // Profile completion wizard
      GoRoute(
        path: '/profile-wizard',
        name: 'profile-wizard',
        builder: (context, state) => const ProfileWizardScreen(),
      ),

      // Transport home (Alias for /home)
      GoRoute(
        path: '/transport',
        name: 'transport',
        builder: (context, state) => const TransportHomeScreen(),
      ),
    ],
  );
});
