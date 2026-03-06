import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:yavoy_rides/core/providers/core_providers.dart';
import '../../data/repositories/transport_repository_impl.dart';
import '../../domain/repositories/transport_repository.dart';

/// Provider for the transport repository using unified Dio client
final transportRepositoryProvider = Provider<TransportRepository>((ref) {
  final dio = ref.watch(dioClientProvider).dio;
  return TransportRepositoryImpl(
    dio: dio,
  );
});
