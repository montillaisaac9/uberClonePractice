import '../../domain/entities/user.dart';
import '../../domain/entities/auth_tokens.dart';

/// Authentication state for the app.
/// Holds user info, tokens, and various status flags.
class AuthState {
  /// Current authenticated user (null if not logged in)
  final User? user;

  /// Authentication tokens (null if not logged in)
  final AuthTokens? tokens;

  /// Whether user is authenticated
  final bool isAuthenticated;

  /// Whether auth state is currently loading
  final bool isLoading;

  /// Whether auth state has been loaded from storage
  final bool hasRehydrated;

  /// Error message from last operation (null if no error)
  final String? errorMessage;

  /// Convenience getter for access token
  String? get token => tokens?.accessToken;

  const AuthState({
    this.user,
    this.tokens,
    this.isAuthenticated = false,
    this.isLoading = false,
    this.hasRehydrated = false,
    this.errorMessage,
  });

  /// Initial state factory
  factory AuthState.initial() => const AuthState();

  /// Create a copy with optional new values
  AuthState copyWith({
    User? user,
    AuthTokens? tokens,
    bool? isAuthenticated,
    bool? isLoading,
    bool? hasRehydrated,
    String? errorMessage,
    bool clearError = false,
    bool clearUser = false,
    bool clearTokens = false,
  }) {
    return AuthState(
      user: clearUser ? null : (user ?? this.user),
      tokens: clearTokens ? null : (tokens ?? this.tokens),
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      isLoading: isLoading ?? this.isLoading,
      hasRehydrated: hasRehydrated ?? this.hasRehydrated,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AuthState &&
          runtimeType == other.runtimeType &&
          user == other.user &&
          tokens == other.tokens &&
          isAuthenticated == other.isAuthenticated &&
          isLoading == other.isLoading &&
          hasRehydrated == other.hasRehydrated &&
          errorMessage == other.errorMessage;

  @override
  int get hashCode =>
      user.hashCode ^
      tokens.hashCode ^
      isAuthenticated.hashCode ^
      isLoading.hashCode ^
      hasRehydrated.hashCode ^
      errorMessage.hashCode;

  @override
  String toString() =>
      'AuthState(user: $user, isAuthenticated: $isAuthenticated, '
      'isLoading: $isLoading, hasRehydrated: $hasRehydrated, '
      'errorMessage: $errorMessage)';
}
