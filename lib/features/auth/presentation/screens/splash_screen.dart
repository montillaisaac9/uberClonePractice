import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/theme_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/auth_state.dart';
import '../widgets/logo_widget.dart';

/// Splash screen - initial loading screen with session check.
/// Automatically redirects to login or home based on auth state.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  bool _isNavigating = false;

  @override
  void initState() {
    super.initState();
    // Defer the initial check to ensure providers are ready
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeAndNavigate();
    });
  }

  /// Initialize and navigate based on auth state
  Future<void> _initializeAndNavigate() async {
    debugPrint('[SplashScreen] Starting initialization...');

    // Minimum display time for branding (1.5s)
    await Future.delayed(const Duration(milliseconds: 1500));
    if (!mounted) return;

    // Check if already rehydrated
    final currentState = ref.read(authProvider);
    if (currentState.hasRehydrated) {
      debugPrint('[SplashScreen] Already rehydrated, proceeding...');
      await _handleAuthState(currentState);
    } else {
      debugPrint('[SplashScreen] Waiting for rehydration via listener...');
      // Use listen to react when rehydration completes
      ref.listenManual<AuthState>(authProvider, (prev, next) {
        if (next.hasRehydrated && !_isNavigating) {
          debugPrint('[SplashScreen] Rehydration complete via listener');
          _handleAuthState(next);
        }
      });
    }
  }

  /// Handle navigation based on auth state
  Future<void> _handleAuthState(AuthState authState) async {
    if (_isNavigating || !mounted) return;

    debugPrint(
      '[SplashScreen] AuthState: isAuthenticated=${authState.isAuthenticated}, hasTokens=${authState.tokens != null}',
    );

    if (authState.isAuthenticated && authState.tokens != null) {
      debugPrint('[SplashScreen] Validating session...');
      try {
        await ref
            .read(authProvider.notifier)
            .validateSession()
            .timeout(
              const Duration(seconds: 10),
              onTimeout: () {
                debugPrint('[SplashScreen] Session validation timed out!');
                // Proceed anyway, let API middleware handle 401 if needed
              },
            );
      } catch (e) {
        debugPrint('[SplashScreen] Validation error: $e');
      }

      if (!mounted) return;

      // Re-read state after validation (might have changed)
      final updatedState = ref.read(authProvider);
      debugPrint(
        '[SplashScreen] Final decision. IsAuthenticated: ${updatedState.isAuthenticated}',
      );
      _navigateTo(updatedState.isAuthenticated ? '/home' : '/login');
    } else {
      debugPrint('[SplashScreen] No active session, going to login');
      _navigateTo('/login');
    }
  }

  /// Navigate to target route (prevents duplicate navigation)
  void _navigateTo(String route) {
    if (_isNavigating || !mounted) return;
    _isNavigating = true;
    debugPrint('[SplashScreen] Navigating to $route');
    context.go(route);
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);
    final isDark =
        themeMode == ThemeMode.dark ||
        (themeMode == ThemeMode.system &&
            MediaQuery.platformBrightnessOf(context) == Brightness.dark);

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            // Theme toggle - top right
            Positioned(
              top: 16,
              right: 16,
              child: IconButton(
                onPressed: () {
                  ref.read(themeModeProvider.notifier).toggleTheme();
                },
                icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode),
                tooltip: isDark ? 'Modo claro' : 'Modo oscuro',
              ),
            ),
            // Centered content
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const LogoWidget(size: 180, showSubtitle: true),
                  const SizedBox(height: 48),
                  const SizedBox(
                    width: 32,
                    height: 32,
                    child: CircularProgressIndicator(strokeWidth: 3),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
