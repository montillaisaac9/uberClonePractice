import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import 'package:dio_smart_retry/dio_smart_retry.dart';

import '../config/env/app_env.dart';

/// Centralized HTTP client using Dio.
/// All network requests should go through this client.
class DioClient {
  late final Dio dio;

  DioClient() {
    dio = Dio(
      BaseOptions(
        baseUrl: AppEnv.baseUrl,
        connectTimeout: Duration(seconds: AppEnv.connectTimeout),
        receiveTimeout: Duration(seconds: AppEnv.receiveTimeout),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    _setupInterceptors();
  }

  void _setupInterceptors() {
    // Advanced logging interceptor
    if (AppEnv.enableLogging) {
      dio.interceptors.add(InterceptorsWrapper(
        onRequest: (options, handler) {
          debugPrint('--- API REQUEST ---');
          debugPrint('Method: ${options.method}');
          debugPrint('URL: ${options.uri}');
          if (options.data != null) {
            debugPrint('Data: ${options.data}');
          }
          debugPrint('Headers: ${options.headers}');
          debugPrint('-------------------');
          return handler.next(options);
        },
        onResponse: (response, handler) {
          debugPrint('--- API RESPONSE ---');
          debugPrint('Status: ${response.statusCode}');
          debugPrint('URL: ${response.requestOptions.uri}');
          debugPrint('Data: ${response.data}');
          debugPrint('--------------------');
          return handler.next(response);
        },
        onError: (DioException e, handler) {
          debugPrint('!!! API ERROR !!!');
          debugPrint('Status: ${e.response?.statusCode}');
          debugPrint('Message: ${e.message}');
          debugPrint('URL: ${e.requestOptions.uri}');
          if (e.response?.data != null) {
            debugPrint('Error Data: ${e.response?.data}');
          }
          debugPrint('!!!!!!!!!!!!!!!!!!');
          return handler.next(e);
        },
      ));
    }

    // Retry interceptor
    dio.interceptors.add(
      RetryInterceptor(
        dio: dio,
        logPrint: (msg) => debugPrint('[Retry] $msg'),
        retries: 3,
        retryDelays: const [
          Duration(seconds: 1),
          Duration(seconds: 2),
          Duration(seconds: 3),
        ],
      ),
    );

    // Auth interceptor
    // dio.interceptors.add(AuthInterceptor());
  }

  /// Add authorization header
  void setAuthToken(String token) {
    dio.options.headers['Authorization'] = 'Bearer $token';
  }

  /// Remove authorization header
  void clearAuthToken() {
    dio.options.headers.remove('Authorization');
  }

  /// Add a custom interceptor
  void addInterceptor(Interceptor interceptor) {
    dio.interceptors.add(interceptor);
  }

  // HTTP Methods

  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    return dio.get<T>(
      path,
      queryParameters: queryParameters,
      options: options,
    );
  }

  Future<Response<T>> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    return dio.post<T>(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
    );
  }

  Future<Response<T>> put<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    return dio.put<T>(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
    );
  }

  Future<Response<T>> patch<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    return dio.patch<T>(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
    );
  }

  Future<Response<T>> delete<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    return dio.delete<T>(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
    );
  }
}
