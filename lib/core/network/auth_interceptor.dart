import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/core_providers.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';

/// Interceptor that handles authentication token refresh on 401 errors.
/// Note: Token injection is handled by DioClient.setAuthToken() to avoid
/// circular dependencies with authProvider.
class AuthInterceptor extends Interceptor {
  final Ref _ref;
  bool _isLoggingOut = false;

  AuthInterceptor(this._ref);

  // Note: onRequest is not overridden because the token is already set
  // in DioClient.options.headers via setAuthToken(). Reading authProvider
  // here would cause a CircularDependencyError.

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    // Handle 401 Unauthorized - try to refresh token
    if (err.response?.statusCode == 401) {
      final requestPath = err.requestOptions.path;

      // Skip auth-related endpoints to avoid infinite loops
      if (requestPath.contains('/auth/refresh') ||
          requestPath.contains('/auth/logout')) {
        debugPrint(
          '[AuthInterceptor] 401 on auth endpoint ($requestPath), skipping refresh',
        );
        return handler.next(err);
      }

      debugPrint(
        '[AuthInterceptor] 401 received on $requestPath, attempting token refresh...',
      );

      final authState = _ref.read(authProvider);

      if (authState.tokens?.refreshToken != null) {
        try {
          // Attempt to refresh the token
          await _ref.read(authProvider.notifier).refreshTokens();

          // Get new token
          final newAuthState = _ref.read(authProvider);

          if (newAuthState.tokens != null) {
            debugPrint(
              '[AuthInterceptor] Token refreshed, retrying request...',
            );

            // Update the original request with new token
            err.requestOptions.headers['Authorization'] =
                'Bearer ${newAuthState.tokens!.accessToken}';

            // Retry the request
            final dioClient = _ref.read(dioClientProvider);
            final response = await dioClient.dio.fetch(err.requestOptions);

            return handler.resolve(response);
          }
        } catch (refreshError) {
          debugPrint('[AuthInterceptor] Token refresh failed: $refreshError');
          await _handleLogout();
        }
      } else {
        debugPrint(
          '[AuthInterceptor] No refresh token available, logging out...',
        );
        await _handleLogout();
      }
    }

    handler.next(err);
  }

  Future<void> _handleLogout() async {
    // Prevent recursive logout calls
    if (_isLoggingOut) {
      debugPrint('[AuthInterceptor] Already logging out, skipping...');
      return;
    }
    _isLoggingOut = true;

    try {
      await _ref.read(authProvider.notifier).logout();
    } finally {
      _isLoggingOut = false;
    }
  }
}
