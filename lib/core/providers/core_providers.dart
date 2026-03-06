import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../network/auth_interceptor.dart';
import '../network/dio_client.dart';
import '../storage/hive_service.dart';

/// Provider for the DioClient instance.
/// Use this to inject the HTTP client into repositories.
final dioClientProvider = Provider<DioClient>((ref) {
  final client = DioClient();
  client.addInterceptor(AuthInterceptor(ref));
  return client;
});

/// Provider for the HiveService instance.
/// Use this to inject the local storage service into repositories.
final hiveServiceProvider = Provider<HiveService>((ref) {
  return HiveService();
});
