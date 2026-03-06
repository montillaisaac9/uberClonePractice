import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/sources/transport_websocket_handler.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

/// Provider for the Transport WebSocket handler
final transportWebSocketProvider = Provider<TransportWebSocketHandler>((ref) {
  final handler = TransportWebSocketHandler();
  
  // Connect/Reconnect when auth state changes
  final authState = ref.watch(authProvider);
  
  if (authState.isAuthenticated && authState.tokens != null && authState.user != null) {
    handler.connect(authState.tokens!.accessToken, authState.user!.id);
  } else {
    handler.disconnect();
  }
  
  // Properly dispose the handler
  ref.onDispose(() => handler.dispose());
  
  return handler;
});

/// Provider for raw ride events
final rideEventsProvider = StreamProvider<RideEvent>((ref) {
  final handler = ref.watch(transportWebSocketProvider);
  return handler.events;
});
