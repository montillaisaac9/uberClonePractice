import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/storage/hive_service.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/utils/result.dart';
import '../../domain/entities/user.dart';
import '../../domain/entities/auth_tokens.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/usecases/check_auth_status_usecase.dart';
import '../../domain/usecases/register_user_usecase.dart';
import '../../domain/usecases/register_params.dart';
import '../../domain/usecases/login_user_usecase.dart';
import '../../data/auth_remote_datasource.dart';
import '../../data/repositories/auth_repository_impl.dart';
import 'auth_state.dart';

/// Storage keys for auth data
const String _tokensStorageKey = 'auth_tokens';
const String _userStorageKey = 'auth_user';

/// Provider for auth remote data source
final authRemoteDataSourceProvider = Provider<AuthRemoteDataSource>((ref) {
  final dioClient = ref.watch(dioClientProvider);
  return AuthRemoteDataSource(dioClient);
});

/// Provider for auth repository
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final remoteDataSource = ref.watch(authRemoteDataSourceProvider);
  return AuthRepositoryImpl(remoteDataSource);
});

/// Provider for check auth status use case
final checkAuthStatusUseCaseProvider = Provider<CheckAuthStatusUseCase>((ref) {
  final repository = ref.watch(authRepositoryProvider);
  return CheckAuthStatusUseCase(repository);
});

/// Provider for register user use case
final registerUserUseCaseProvider = Provider<RegisterUserUseCase>((ref) {
  final repository = ref.watch(authRepositoryProvider);
  return RegisterUserUseCase(repository);
});

/// Provider for login user use case
final loginUserUseCaseProvider = Provider<LoginUserUseCase>((ref) {
  final repository = ref.watch(authRepositoryProvider);
  return LoginUserUseCase(repository);
});

/// Main auth state provider
/// Note: Use cases are NOT injected via constructor to avoid circular dependency.
/// The chain authProvider → useCaseProvider → repositoryProvider → dataSourceProvider
/// → dioClientProvider → AuthInterceptor → authProvider would be circular.
/// Instead, use cases are read lazily inside methods via _ref.read().
final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref);
});

/// Auth state notifier - manages authentication state and operations
class AuthNotifier extends StateNotifier<AuthState> {
  final Ref _ref;
  bool _isRehydrating = false;

  AuthNotifier(this._ref) : super(AuthState.initial()) {
    _rehydrate();
  }

  /// Load auth state from storage on initialization
  Future<void> _rehydrate() async {
    if (_isRehydrating) return;
    _isRehydrating = true;

    debugPrint('[AuthNotifier] Starting rehydration...');

    try {
      final hiveService = _ref.read(hiveServiceProvider);

      // Ensure auth box is open
      debugPrint('[AuthNotifier] Opening Hive box...');
      await hiveService.openBox<String>(HiveBoxes.auth);
      debugPrint('[AuthNotifier] Hive box opened.');

      // Try to load tokens
      final tokensJson = hiveService.getValue<String>(
        HiveBoxes.auth,
        _tokensStorageKey,
      );
      debugPrint('[AuthNotifier] Tokens loaded: ${tokensJson != null}');

      // Try to load user
      final userJson = hiveService.getValue<String>(
        HiveBoxes.auth,
        _userStorageKey,
      );
      debugPrint('[AuthNotifier] User loaded: ${userJson != null}');

      if (tokensJson != null && userJson != null) {
        try {
          final tokens = AuthTokens.fromJson(
            jsonDecode(tokensJson) as Map<String, dynamic>,
          );
          final userMap = jsonDecode(userJson) as Map<String, dynamic>;
          final user = User(
            id: userMap['id'] as int,
            email: userMap['email'] as String,
            name: userMap['name'] as String,
          );

          debugPrint('[AuthNotifier] Rehydrated with user: ${user.email}');

          state = state.copyWith(
            tokens: tokens,
            user: user,
            isAuthenticated: true,
            hasRehydrated: true,
          );

          // Update Dio client with token
          _ref.read(dioClientProvider).setAuthToken(tokens.accessToken);
        } catch (e) {
          debugPrint(
            '[AuthNotifier] Error parsing stored auth data: $e. Clearing session.',
          );
          await _clearSession();
          state = state.copyWith(hasRehydrated: true);
        }
      } else {
        debugPrint(
          '[AuthNotifier] No stored auth data found (or incomplete). Clearing session to be safe.',
        );
        if (tokensJson != null || userJson != null) {
          await _clearSession();
        }
        state = state.copyWith(hasRehydrated: true);
      }
    } catch (e) {
      debugPrint('[AuthNotifier] Error during rehydration: $e');
      state = state.copyWith(hasRehydrated: true);
    }

    debugPrint(
      '[AuthNotifier] Rehydration complete. hasRehydrated=${state.hasRehydrated}',
    );
    _isRehydrating = false;
  }

  /// Login with email and password using LoginUserUseCase
  Future<void> login(String email, String password) async {
    state = state.copyWith(isLoading: true, clearError: true);

    final params = LoginParams(email: email, password: password);
    final loginUseCase = _ref.read(loginUserUseCaseProvider);
    final result = await loginUseCase(params);

    switch (result) {
      case Success(value: final authResult):
        await _persistSession(authResult.tokens, authResult.user);
        _ref
            .read(dioClientProvider)
            .setAuthToken(authResult.tokens.accessToken);

        state = state.copyWith(
          user: authResult.user,
          tokens: authResult.tokens,
          isAuthenticated: true,
          isLoading: false,
        );

        debugPrint(
          '[AuthNotifier] Login successful for: ${authResult.user.email}',
        );

      case Failure(error: final e):
        debugPrint('[AuthNotifier] Login error: $e');
        state = state.copyWith(isLoading: false, errorMessage: _parseError(e));
      // Note: Don't throw here - error is already set in state
      // UI will react via ref.watch(authProvider)
    }
  }

  /// Register a new user using RegisterUserUseCase
  Future<void> register({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);

    final params = RegisterParams(
      firstName: firstName,
      lastName: lastName,
      email: email,
      password: password,
    );

    final registerUseCase = _ref.read(registerUserUseCaseProvider);
    final result = await registerUseCase(params);

    switch (result) {
      case Success(value: final authResult):
        await _persistSession(authResult.tokens, authResult.user);
        _ref
            .read(dioClientProvider)
            .setAuthToken(authResult.tokens.accessToken);

        state = state.copyWith(
          user: authResult.user,
          tokens: authResult.tokens,
          isAuthenticated: true,
          isLoading: false,
        );

        debugPrint(
          '[AuthNotifier] Registration successful for: ${authResult.user.email}',
        );
        debugPrint(
          '[AuthNotifier] State updated: isAuthenticated=${state.isAuthenticated}, tokens=${state.tokens != null}, user=${state.user?.email}',
        );

      case Failure(error: final e):
        debugPrint('[AuthNotifier] Registration error: $e');
        state = state.copyWith(isLoading: false, errorMessage: _parseError(e));
      // Note: Don't throw here - error is already set in state
      // UI will react via ref.watch(authProvider)
    }
  }

  /// Validate current session using Use Case
  Future<void> validateSession() async {
    if (state.tokens == null) {
      // No token to validate, ensure state is clean
      await _clearSession();
      state = state.copyWith(isAuthenticated: false);
      return;
    }

    final checkAuthStatusUseCase = _ref.read(checkAuthStatusUseCaseProvider);
    final result = await checkAuthStatusUseCase();

    switch (result) {
      case Success(value: final user):
        // Update user if changed
        if (state.user != user) {
          state = state.copyWith(user: user);
          await _persistUser(user);
        }
        debugPrint('[AuthNotifier] Session validated for: ${user.email}');
      case Failure(error: final e):
        debugPrint(
          '[AuthNotifier] Session validation failed: $e. Logging out...',
        );
        // If validation fails, we assume the session is invalid (expired, etc)
        // We clear the session locally so the UI can redirect to login.
        await logout();
    }
  }

  /// Refresh authentication tokens
  Future<void> refreshTokens() async {
    if (state.tokens?.refreshToken == null) {
      throw Exception('No refresh token available');
    }

    try {
      final repository = _ref.read(authRepositoryProvider);
      final newTokens = await repository.refreshToken(
        state.tokens!.refreshToken,
      );

      await _persistTokens(newTokens);

      // Update Dio client with new token
      _ref.read(dioClientProvider).setAuthToken(newTokens.accessToken);

      state = state.copyWith(tokens: newTokens);

      debugPrint('[AuthNotifier] Tokens refreshed successfully');
    } catch (e) {
      debugPrint('[AuthNotifier] Token refresh failed: $e');
      rethrow;
    }
  }

  /// Logout current user
  Future<void> logout() async {
    debugPrint('[AuthNotifier] Logging out...');

    try {
      // Try to call logout API (but don't fail if it errors)
      if (state.tokens != null) {
        final repository = _ref.read(authRepositoryProvider);
        await repository.logout().catchError((_) {});
      }
    } finally {
      // Always clear local state regardless of API result
      await _clearSession();

      // Clear Dio auth token
      _ref.read(dioClientProvider).clearAuthToken();

      state = AuthState.initial().copyWith(hasRehydrated: true);

      debugPrint('[AuthNotifier] Logout complete');
    }
  }

  /// Clear error message
  void clearError() {
    state = state.copyWith(clearError: true);
  }

  // ============================================
  // Private helper methods
  // ============================================

  /// Persist both tokens and user to storage
  Future<void> _persistSession(AuthTokens tokens, User user) async {
    await _persistTokens(tokens);
    await _persistUser(user);
  }

  /// Persist tokens to storage
  Future<void> _persistTokens(AuthTokens tokens) async {
    try {
      final hiveService = _ref.read(hiveServiceProvider);
      await hiveService.openBox<String>(HiveBoxes.auth);
      await hiveService.putValue<String>(
        HiveBoxes.auth,
        _tokensStorageKey,
        jsonEncode(tokens.toJson()),
      );
    } catch (e) {
      debugPrint('[AuthNotifier] Error persisting tokens: $e');
    }
  }

  /// Persist user to storage
  Future<void> _persistUser(User user) async {
    try {
      final hiveService = _ref.read(hiveServiceProvider);
      await hiveService.openBox<String>(HiveBoxes.auth);
      await hiveService.putValue<String>(
        HiveBoxes.auth,
        _userStorageKey,
        jsonEncode({'id': user.id, 'email': user.email, 'name': user.name}),
      );
    } catch (e) {
      debugPrint('[AuthNotifier] Error persisting user: $e');
    }
  }

  /// Clear auth session data (tokens and user) from local storage
  Future<void> _clearSession() async {
    try {
      final hiveService = _ref.read(hiveServiceProvider);
      await hiveService.clearAuthData();
      debugPrint('[AuthNotifier] Auth data cleared successfully');
    } catch (e) {
      debugPrint('[AuthNotifier] Error clearing session: $e');
    }
  }

  /// Parse error to user-friendly message
  String _parseError(dynamic error) {
    // TODO: Improve error parsing based on API response format
    if (error.toString().contains('401')) {
      return 'Credenciales inválidas';
    }
    if (error.toString().contains('409')) {
      return 'El email ya está registrado';
    }
    if (error.toString().contains('400')) {
      return 'Datos inválidos';
    }
    if (error.toString().contains('SocketException') ||
        error.toString().contains('Connection')) {
      return 'Error de conexión. Verifica tu internet.';
    }
    return 'Ha ocurrido un error. Intenta de nuevo.';
  }
}
