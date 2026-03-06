import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:socket_io_client/socket_io_client.dart' as socket_io;
import 'package:yavoy_rides/core/config/env/app_env.dart';
import '../../domain/entities/entities.dart';

/// WebSocket connection states for UI observation
enum TransportWebSocketState {
  disconnected,
  connecting,
  connected,
  reconnecting,
}

/// Sealed class for all ride-related WebSocket events
sealed class RideEvent {
  final String rideId;
  const RideEvent(this.rideId);
}

class DriverAssignedEvent extends RideEvent {
  final Driver driver;
  const DriverAssignedEvent(super.rideId, this.driver);
}

class DriverLocationEvent extends RideEvent {
  final Location location;
  const DriverLocationEvent(super.rideId, this.location);
}

class DriverArrivedEvent extends RideEvent {
  const DriverArrivedEvent(super.rideId);
}

class RideStartedEvent extends RideEvent {
  const RideStartedEvent(super.rideId);
}

class RideStatusUpdateEvent extends RideEvent {
  final RideStatus status;
  const RideStatusUpdateEvent(super.rideId, this.status);
}

class RideCompletedEvent extends RideEvent {
  final double? finalFare;
  const RideCompletedEvent(super.rideId, {this.finalFare});
}

class RideCancelledEvent extends RideEvent {
  const RideCancelledEvent(super.rideId);
}

class NoDriversAvailableEvent extends RideEvent {
  final String? message;
  const NoDriversAvailableEvent(super.rideId, {this.message});
}

class StopArrivedEvent extends RideEvent {
  final int stopIndex;
  const StopArrivedEvent(super.rideId, this.stopIndex);
}

class StopDepartedEvent extends RideEvent {
  final int stopIndex;
  const StopDepartedEvent(super.rideId, this.stopIndex);
}

class SosAcknowledgedEvent extends RideEvent {
  const SosAcknowledgedEvent(super.rideId);
}

/// Handler for Transport WebSocket communication
/// 
/// ## Network Resilience
/// 
/// This handler is designed to handle network transitions gracefully:
/// 
/// - **WiFi ↔ LTE switches**: When the device switches between WiFi and cellular,
///   the underlying socket will disconnect. The [onDisconnect] handler triggers
///   automatic reconnection with exponential backoff.
/// 
/// - **Connection loss**: If network is temporarily lost, reconnection attempts
///   continue with exponential backoff (1s, 2s, 4s, 8s, 16s) up to 5 attempts.
///   Use [tryReconnect] to reset the counter and try again after network returns.
/// 
/// - **App backgrounding**: When the app resumes from background, call
///   [onAppResumed] to check and restore the connection if needed.
/// 
/// - **Room rejoining**: On reconnection, rooms are automatically rejoined via
///   [_rejoinRooms] to ensure the user continues receiving ride events.
/// 
/// All event handlers are wrapped in try-catch to prevent crashes from malformed
/// payloads. Invalid events are logged and safely ignored.
class TransportWebSocketHandler {
  socket_io.Socket? _socket;
  final _eventController = StreamController<RideEvent>.broadcast();
  final _stateController = StreamController<TransportWebSocketState>.broadcast();
  
  int? _currentUserId;
  String? _currentRideId;
  String? _currentToken;
  
  TransportWebSocketState _state = TransportWebSocketState.disconnected;
  
  // Reconnect configuration
  static const int _maxReconnectAttempts = 5;
  static const List<Duration> _reconnectDelays = [
    Duration(seconds: 1),
    Duration(seconds: 2),
    Duration(seconds: 4),
    Duration(seconds: 8),
    Duration(seconds: 16),
  ];
  
  int _reconnectAttempts = 0;
  Timer? _reconnectTimer;
  bool _isManualDisconnect = false;
  
  Stream<RideEvent> get events => _eventController.stream;
  Stream<TransportWebSocketState> get stateStream => _stateController.stream;
  TransportWebSocketState get state => _state;
  
  bool get isConnected => _socket?.connected ?? false;

  void connect(String token, int userId) {
    _currentUserId = userId;
    _currentToken = token;
    _isManualDisconnect = false;
    
    if (_socket != null && _socket!.connected) return;
    
    _updateState(TransportWebSocketState.connecting);
    
    if (_socket != null) {
      _socket!.dispose();
      _socket = null;
    }

    _socket = socket_io.io(AppEnv.wsUrl, socket_io.OptionBuilder()
      .setTransports(['websocket'])
      .setAuth({'token': 'Bearer $token'})
      .enableAutoConnect()
      .build());

    _socket!.onConnect((_) {
      debugPrint('Transport WebSocket connected');
      _updateState(TransportWebSocketState.connected);
      _reconnectAttempts = 0; // Reset on successful connection
      _rejoinRooms();
    });

    _socket!.onDisconnect((_) {
      debugPrint('Transport WebSocket disconnected');
      _updateState(TransportWebSocketState.disconnected);
      
      if (!_isManualDisconnect) {
        _attemptReconnect();
      }
    });

    _socket!.onConnectError((error) {
      debugPrint('Transport WebSocket connect error: $error');
      if (!_isManualDisconnect) {
        _attemptReconnect();
      }
    });

    _setupEventListeners();
  }
  
  void _updateState(TransportWebSocketState newState) {
    _state = newState;
    _stateController.add(newState);
  }
  
  void _rejoinRooms() {
    if (_socket == null || !_socket!.connected) return;
    
    // Rejoin user room
    if (_currentUserId != null) {
      _socket!.emit('join:user', {'userId': _currentUserId});
      debugPrint('Rejoined user room: $_currentUserId');
    }
    
    // Rejoin current ride room if any
    if (_currentRideId != null) {
      _socket!.emit('join:ride', {'rideId': int.tryParse(_currentRideId!) ?? _currentRideId});
      debugPrint('Rejoined ride room: $_currentRideId');
    }
  }
  
  void _attemptReconnect() {
    if (_reconnectAttempts >= _maxReconnectAttempts) {
      debugPrint('Max reconnect attempts ($_maxReconnectAttempts) reached');
      return;
    }
    
    if (_isManualDisconnect || _currentToken == null || _currentUserId == null) {
      return;
    }
    
    _updateState(TransportWebSocketState.reconnecting);
    
    final delay = _reconnectDelays[_reconnectAttempts];
    _reconnectAttempts++;
    
    debugPrint('Scheduling reconnect attempt $_reconnectAttempts in ${delay.inSeconds}s');
    
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(delay, () {
      if (!_isManualDisconnect && _currentToken != null && _currentUserId != null) {
        debugPrint('Attempting reconnect...');
        _connectInternal(_currentToken!, _currentUserId!);
      }
    });
  }
  
  void _connectInternal(String token, int userId) {
    if (_socket != null) {
      _socket!.dispose();
      _socket = null;
    }
    
    _socket = socket_io.io(AppEnv.wsUrl, socket_io.OptionBuilder()
      .setTransports(['websocket'])
      .setAuth({'token': 'Bearer $token'})
      .enableAutoConnect()
      .build());

    _socket!.onConnect((_) {
      debugPrint('Transport WebSocket reconnected');
      _updateState(TransportWebSocketState.connected);
      _reconnectAttempts = 0;
      _rejoinRooms();
    });

    _socket!.onDisconnect((_) {
      debugPrint('Transport WebSocket disconnected');
      _updateState(TransportWebSocketState.disconnected);
      
      if (!_isManualDisconnect) {
        _attemptReconnect();
      }
    });

    _socket!.onConnectError((error) {
      debugPrint('Transport WebSocket connect error: $error');
      if (!_isManualDisconnect) {
        _attemptReconnect();
      }
    });

    _setupEventListeners();
  }

  void _setupEventListeners() {
    if (_socket == null) return;

    // Helper to safely parse event data and log malformed payloads
    Map<String, dynamic> _safeParseData(dynamic data, String eventName) {
      try {
        if (data == null) {
          debugPrint('[WSHandler] WARNING: Null payload for event $eventName');
          return <String, dynamic>{};
        }
        if (data is! Map<String, dynamic>) {
          debugPrint('[WSHandler] WARNING: Non-map payload for event $eventName: ${data.runtimeType}');
          return <String, dynamic>{};
        }
        return data;
      } catch (e) {
        debugPrint('[WSHandler] ERROR parsing payload for $eventName: $e');
        return <String, dynamic>{};
      }
    }

    // Ride status updates
    _socket!.on('ride:status-updated', (data) {
      try {
        final json = _safeParseData(data, 'ride:status-updated');
        final rideId = (json['rideId'] ?? '').toString();
        if (rideId.isEmpty) {
          debugPrint('[WSHandler] WARNING: Missing rideId in ride:status-updated');
          return;
        }
        final statusStr = json['status'] as String?;
        if (statusStr == null) {
          debugPrint('[WSHandler] WARNING: Missing status in ride:status-updated for ride $rideId');
          return;
        }
        _eventController.add(RideStatusUpdateEvent(rideId, _parseStatus(statusStr)));
      } catch (e) {
        debugPrint('[WSHandler] ERROR in ride:status-updated handler: $e');
      }
    });

    // Driver assigned
    _socket!.on('ride:driver-assigned', (data) {
      try {
        final json = _safeParseData(data, 'ride:driver-assigned');
        final rideId = (json['rideId'] ?? '').toString();
        if (rideId.isEmpty) {
          debugPrint('[WSHandler] WARNING: Missing rideId in ride:driver-assigned');
          return;
        }
        final driverJson = (json['driver'] as Map<String, dynamic>? ?? <String, dynamic>{});
        final vehicleJson = (driverJson['vehicle'] as Map<String, dynamic>? ?? <String, dynamic>{});
        final driverId = (json['driverId'] ?? driverJson['id'] ?? '').toString();
        if (driverId.isEmpty) {
          debugPrint('[WSHandler] WARNING: Missing driver ID in ride:driver-assigned for ride $rideId');
        }
        final driver = Driver(
          id: driverId,
          firstName: (driverJson['firstName'] ?? '').toString(),
          lastName: (driverJson['lastName'] ?? '').toString(),
          phone: (driverJson['phone'] ?? '').toString(),
          photoUrl: driverJson['photoUrl'] as String?,
          rating: (driverJson['rating'] as num?)?.toDouble() ?? 0.0,
          vehicleModel: (vehicleJson['model'] ?? '').toString(),
          plateNumber: (vehicleJson['licensePlate'] ?? '').toString(),
          vehicleColor: (vehicleJson['color'] ?? '').toString(),
        );
        _eventController.add(DriverAssignedEvent(rideId, driver));
      } catch (e) {
        debugPrint('[WSHandler] ERROR in ride:driver-assigned handler: $e');
      }
    });

    // Driver location updates
    _socket!.on('ride:driver-location', (data) {
      try {
        final json = _safeParseData(data, 'ride:driver-location');
        final rideId = (json['rideId'] ?? '').toString();
        if (rideId.isEmpty) {
          debugPrint('[WSHandler] WARNING: Missing rideId in ride:driver-location');
          return;
        }
        final locationJson = json['location'] as Map<String, dynamic>? ?? <String, dynamic>{};
        final lat = (locationJson['lat'] as num?)?.toDouble();
        final lng = (locationJson['lng'] as num?)?.toDouble();
        if (lat == null || lng == null) {
          debugPrint('[WSHandler] WARNING: Missing coordinates in ride:driver-location for ride $rideId');
          return;
        }
        final location = Location(
          latitude: lat,
          longitude: lng,
          heading: (json['bearing'] as num?)?.toDouble(),
        );
        _eventController.add(DriverLocationEvent(rideId, location));
      } catch (e) {
        debugPrint('[WSHandler] ERROR in ride:driver-location handler: $e');
      }
    });

    // Driver navigating to pickup
    _socket!.on('ride:navigating-to-pickup', (data) {
      try {
        final json = _safeParseData(data, 'ride:navigating-to-pickup');
        final rideId = (json['rideId'] ?? '').toString();
        if (rideId.isEmpty) {
          debugPrint('[WSHandler] WARNING: Missing rideId in ride:navigating-to-pickup');
          return;
        }
        _eventController.add(RideStatusUpdateEvent(rideId, RideStatus.driverComing));

        final locationJson = json['location'] as Map<String, dynamic>? ?? <String, dynamic>{};
        if (locationJson.isNotEmpty) {
          final lat = (locationJson['lat'] as num?)?.toDouble();
          final lng = (locationJson['lng'] as num?)?.toDouble();
          if (lat != null && lng != null) {
            final location = Location(latitude: lat, longitude: lng);
            _eventController.add(DriverLocationEvent(rideId, location));
          }
        }
      } catch (e) {
        debugPrint('[WSHandler] ERROR in ride:navigating-to-pickup handler: $e');
      }
    });

    // Driver arrived
    _socket!.on('ride:arrived-at-pickup', (data) {
      try {
        final json = _safeParseData(data, 'ride:arrived-at-pickup');
        final rideId = (json['rideId'] ?? '').toString();
        if (rideId.isEmpty) {
          debugPrint('[WSHandler] WARNING: Missing rideId in ride:arrived-at-pickup');
          return;
        }
        _eventController.add(DriverArrivedEvent(rideId));
      } catch (e) {
        debugPrint('[WSHandler] ERROR in ride:arrived-at-pickup handler: $e');
      }
    });

    // Ride started
    _socket!.on('ride:started', (data) {
      try {
        final json = _safeParseData(data, 'ride:started');
        final rideId = (json['rideId'] ?? '').toString();
        if (rideId.isEmpty) {
          debugPrint('[WSHandler] WARNING: Missing rideId in ride:started');
          return;
        }
        _eventController.add(RideStartedEvent(rideId));
      } catch (e) {
        debugPrint('[WSHandler] ERROR in ride:started handler: $e');
      }
    });

    _socket!.on('ride:arrived-at-destination', (data) {
      try {
        final json = _safeParseData(data, 'ride:arrived-at-destination');
        final rideId = (json['rideId'] ?? '').toString();
        if (rideId.isEmpty) {
          debugPrint('[WSHandler] WARNING: Missing rideId in ride:arrived-at-destination');
          return;
        }
        _eventController.add(RideStatusUpdateEvent(rideId, RideStatus.arrivedDestination));
      } catch (e) {
        debugPrint('[WSHandler] ERROR in ride:arrived-at-destination handler: $e');
      }
    });

    // Ride progress updates (treated as in-transit status updates)
    _socket!.on('ride:progress-update', (data) {
      try {
        final json = _safeParseData(data, 'ride:progress-update');
        final rideId = (json['rideId'] ?? '').toString();
        if (rideId.isEmpty) {
          debugPrint('[WSHandler] WARNING: Missing rideId in ride:progress-update');
          return;
        }
        _eventController.add(RideStatusUpdateEvent(rideId, RideStatus.inTransit));
        final locationJson = json['currentLocation'] as Map<String, dynamic>? ?? <String, dynamic>{};
        final lat = (locationJson['lat'] as num?)?.toDouble();
        final lng = (locationJson['lng'] as num?)?.toDouble();
        if (lat != null && lng != null) {
          final location = Location(
            latitude: lat,
            longitude: lng,
            heading: (json['bearing'] as num?)?.toDouble(),
          );
          _eventController.add(DriverLocationEvent(rideId, location));
        }
      } catch (e) {
        debugPrint('[WSHandler] ERROR in ride:progress-update handler: $e');
      }
    });

    _socket!.on('ride:completed', (data) {
      try {
        final json = _safeParseData(data, 'ride:completed');
        final rideId = (json['rideId'] ?? '').toString();
        if (rideId.isEmpty) {
          debugPrint('[WSHandler] WARNING: Missing rideId in ride:completed');
          return;
        }
        _eventController.add(
          RideCompletedEvent(
            rideId,
            finalFare: (json['finalFare'] as num?)?.toDouble(),
          ),
        );
      } catch (e) {
        debugPrint('[WSHandler] ERROR in ride:completed handler: $e');
      }
    });

    _socket!.on('ride:cancelled', (data) {
      try {
        final json = _safeParseData(data, 'ride:cancelled');
        final rideId = (json['rideId'] ?? '').toString();
        if (rideId.isEmpty) {
          debugPrint('[WSHandler] WARNING: Missing rideId in ride:cancelled');
          return;
        }
        _eventController.add(RideCancelledEvent(rideId));
      } catch (e) {
        debugPrint('[WSHandler] ERROR in ride:cancelled handler: $e');
      }
    });

    _socket!.on('ride:no-drivers-available', (data) {
      try {
        final json = _safeParseData(data, 'ride:no-drivers-available');
        final rideId = (json['rideId'] ?? '').toString();
        if (rideId.isEmpty) {
          debugPrint('[WSHandler] WARNING: Missing rideId in ride:no-drivers-available');
          return;
        }
        _eventController.add(
          NoDriversAvailableEvent(
            rideId,
            message: json['message']?.toString(),
          ),
        );
      } catch (e) {
        debugPrint('[WSHandler] ERROR in ride:no-drivers-available handler: $e');
      }
    });

    // Stop arrived
    _socket!.on('ride:stop-arrived', (data) {
      try {
        final json = _safeParseData(data, 'ride:stop-arrived');
        final rideId = (json['rideId'] ?? '').toString();
        if (rideId.isEmpty) {
          debugPrint('[WSHandler] WARNING: Missing rideId in ride:stop-arrived');
          return;
        }
        final stopIndex = json['stopIndex'];
        if (stopIndex == null || stopIndex is! int) {
          debugPrint('[WSHandler] WARNING: Missing/invalid stopIndex in ride:stop-arrived for ride $rideId');
          return;
        }
        _eventController.add(StopArrivedEvent(rideId, stopIndex));
      } catch (e) {
        debugPrint('[WSHandler] ERROR in ride:stop-arrived handler: $e');
      }
    });

    // Stop departed
    _socket!.on('ride:stop-departed', (data) {
      try {
        final json = _safeParseData(data, 'ride:stop-departed');
        final rideId = (json['rideId'] ?? '').toString();
        if (rideId.isEmpty) {
          debugPrint('[WSHandler] WARNING: Missing rideId in ride:stop-departed');
          return;
        }
        final stopIndex = json['stopIndex'];
        if (stopIndex == null || stopIndex is! int) {
          debugPrint('[WSHandler] WARNING: Missing/invalid stopIndex in ride:stop-departed for ride $rideId');
          return;
        }
        _eventController.add(StopDepartedEvent(rideId, stopIndex));
      } catch (e) {
        debugPrint('[WSHandler] ERROR in ride:stop-departed handler: $e');
      }
    });

    // SOS acknowledged
    _socket!.on('ride:sos-acknowledged', (data) {
      try {
        final json = _safeParseData(data, 'ride:sos-acknowledged');
        final rideId = (json['rideId'] ?? '').toString();
        if (rideId.isEmpty) {
          debugPrint('[WSHandler] WARNING: Missing rideId in ride:sos-acknowledged');
          return;
        }
        _eventController.add(SosAcknowledgedEvent(rideId));
      } catch (e) {
        debugPrint('[WSHandler] ERROR in ride:sos-acknowledged handler: $e');
      }
    });
  }

  void joinRideRoom(String rideId) {
    _currentRideId = rideId;
    _socket?.emit('join:ride', {'rideId': int.tryParse(rideId) ?? rideId});
  }

  void leaveRideRoom(String rideId) {
    if (_currentRideId == rideId) {
      _currentRideId = null;
    }
    // No explicit leave event currently implemented on backend.
    // Room leave occurs on disconnect/reconnect lifecycle.
  }
  
  /// Reset reconnect attempts and try to reconnect if disconnected
  void tryReconnect() {
    if (_isManualDisconnect) return;
    
    _reconnectAttempts = 0;
    
    if (_state == TransportWebSocketState.disconnected && 
        _currentToken != null && 
        _currentUserId != null) {
      _updateState(TransportWebSocketState.reconnecting);
      _connectInternal(_currentToken!, _currentUserId!);
    }
  }
  
  /// Called when app resumes from background
  void onAppResumed() {
    if (_socket == null || !_socket!.connected) {
      if (!_isManualDisconnect && _currentToken != null && _currentUserId != null) {
        debugPrint('App resumed - attempting to restore connection');
        _reconnectAttempts = 0;
        _updateState(TransportWebSocketState.reconnecting);
        _connectInternal(_currentToken!, _currentUserId!);
      }
    }
  }

  void disconnect() {
    _isManualDisconnect = true;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _socket?.disconnect();
    _socket = null;
    _updateState(TransportWebSocketState.disconnected);
  }
  
  /// Fully disconnect and clear all state
  void fullDisconnect() {
    disconnect();
    _currentRideId = null;
    _currentToken = null;
    _currentUserId = null;
    _reconnectAttempts = 0;
  }

  void dispose() {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _socket?.dispose();
    _socket = null;
    _eventController.close();
    _stateController.close();
  }

  RideStatus _parseStatus(String status) {
    switch (status.toUpperCase()) {
      case 'PENDING': return RideStatus.searchingDriver;
      case 'DRIVER_CONFIRMED': return RideStatus.driverComing;
      case 'ACCEPTED': return RideStatus.driverComing;
      case 'ARRIVED': return RideStatus.driverArrived;
      case 'IN_PROGRESS': return RideStatus.inTransit;
      case 'COMPLETED': return RideStatus.arrivedDestination;
      case 'CANCELLED': return RideStatus.cancelled;
      case 'SEARCHINGDRIVER': return RideStatus.searchingDriver;
      case 'DRIVERASSIGNED': return RideStatus.driverAssigned;
      case 'DRIVERCOMING': return RideStatus.driverComing;
      case 'DRIVERARRIVED': return RideStatus.driverArrived;
      case 'TRIPSTARTED': return RideStatus.tripStarted;
      case 'INTRANSIT': return RideStatus.inTransit;
      case 'ATSTOP': return RideStatus.atStop;
      case 'ARRIVEDDESTINATION': return RideStatus.arrivedDestination;
      case 'RATING': return RideStatus.rating;
      default: return RideStatus.idle;
    }
  }
}
