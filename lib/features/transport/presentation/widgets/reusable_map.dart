/// Reusable Map widget for the transport feature.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../domain/entities/location.dart';
import '../utils/map_utils.dart';
import '../providers/map_state_provider.dart';

/// Camera mode for the map
enum MapCameraMode {
  /// Show overview of all markers
  overview,
  
  /// Follow driver coming to pickup
  followDriverToPickup,
  
  /// Follow driver during trip
  followDriverInTrip,
  
  /// User is dragging map (pause follow)
  userControl,
}

/// Reusable map widget with common transport features
class ReusableMap extends ConsumerStatefulWidget {
  /// Initial center location
  final Location? initialCenter;
  
  /// User's current location marker
  final Location? userLocation;
  
  /// Driver's current location (if any)
  final Location? driverLocation;
  
  /// Route polyline points
  final List<Location>? routePolyline;
  
  /// Stop markers to display
  final List<MapMarker>? markers;
  
  /// Current camera mode
  final MapCameraMode cameraMode;
  
  /// Bottom padding to account for bottom sheet
  final double bottomPadding;
  
  /// Callback when map is created
  final void Function(GoogleMapController)? onMapCreated;
  
  /// Callback when camera moves
  final void Function(CameraPosition)? onCameraMove;
  
  /// Callback when camera stops moving
  final void Function()? onCameraIdle;
  
  /// Callback when user starts dragging
  final void Function()? onUserDrag;
  
  /// Whether to show user location
  final bool showUserLocation;
  
  /// Whether to show nearby drivers (idle state)
  final bool showNearbyDrivers;
  
  /// Nearby driver locations with vehicle type
  final List<NearbyDriver>? nearbyDrivers;
  
  /// Whether to publish map state to the provider (for overlay components)
  final bool publishMapState;

  const ReusableMap({
    super.key,
    this.initialCenter,
    this.userLocation,
    this.driverLocation,
    this.routePolyline,
    this.markers,
    this.cameraMode = MapCameraMode.overview,
    this.bottomPadding = 0,
    this.onMapCreated,
    this.onCameraMove,
    this.onCameraIdle,
    this.onUserDrag,
    this.showUserLocation = true,
    this.showNearbyDrivers = false,
    this.nearbyDrivers,
    this.publishMapState = false,
  });

  @override
  ConsumerState<ReusableMap> createState() => _ReusableMapState();
}

class _ReusableMapState extends ConsumerState<ReusableMap> {
  GoogleMapController? _controller;
  bool _isUserDragging = false;
  bool _hasInitialCentered = false;
  CameraPosition? _lastCameraPosition;
  
  // Performance: Cache markers and polylines to avoid rebuilding on every frame
  Set<Marker> _cachedMarkers = {};
  Set<Polyline> _cachedPolylines = {};

  @override
  void initState() {
    super.initState();
    _updateMarkersCache();
    _updatePolylinesCache();
  }

  @override
  void didUpdateWidget(ReusableMap oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Update camera based on mode
    if (widget.cameraMode != oldWidget.cameraMode ||
        widget.driverLocation != oldWidget.driverLocation) {
      _updateCamera();
    }

    // Center on user location when it first becomes available
    if (!_hasInitialCentered && widget.userLocation != null && oldWidget.userLocation == null) {
      _centerOnUser();
    }

    // Move camera when initialCenter changes significantly
    if (widget.initialCenter != null && oldWidget.initialCenter != null &&
        (widget.initialCenter!.latitude != oldWidget.initialCenter!.latitude ||
         widget.initialCenter!.longitude != oldWidget.initialCenter!.longitude)) {
      _centerOnInitialCenter();
    } else if (widget.initialCenter != null && oldWidget.initialCenter == null) {
      _centerOnInitialCenter();
    }
    
    // Check for marker updates
    if (widget.showUserLocation != oldWidget.showUserLocation ||
        widget.userLocation != oldWidget.userLocation ||
        widget.driverLocation != oldWidget.driverLocation ||
        widget.markers != oldWidget.markers ||
        widget.nearbyDrivers != oldWidget.nearbyDrivers ||
        widget.showNearbyDrivers != oldWidget.showNearbyDrivers) {
      _updateMarkersCache();
    }
    
    // Check for polyline updates
    if (widget.routePolyline != oldWidget.routePolyline) {
       _updatePolylinesCache();
       // Fit bounds when polyline is added/updated
       if (widget.routePolyline != null && widget.routePolyline!.isNotEmpty) {
         WidgetsBinding.instance.addPostFrameCallback((_) {
           _showRouteOverview();
         });
       } else if (oldWidget.routePolyline != null && oldWidget.routePolyline!.isNotEmpty && 
                  (widget.routePolyline == null || widget.routePolyline!.isEmpty)) {
         // Route was cleared - ensure map updates
         debugPrint('ReusableMap: Route polyline cleared, updating map');
       }
    }
    
    // Update padding
    if (widget.bottomPadding != oldWidget.bottomPadding) {
      _updatePadding();
    }
  }

  void _updateMarkersCache() {
    setState(() {
      _cachedMarkers = _buildMarkers();
    });
  }

  void _updatePolylinesCache() {
    setState(() {
      _cachedPolylines = _buildPolylines();
    });
  }

  void _updateCamera() {
    if (_controller == null || _isUserDragging) return;

    switch (widget.cameraMode) {
      case MapCameraMode.overview:
        _showOverview();
        break;
      case MapCameraMode.followDriverToPickup:
      case MapCameraMode.followDriverInTrip:
        _followDriver();
        break;
      case MapCameraMode.userControl:
        // Don't move camera
        break;
    }
  }

  /// Center on user's location with smooth animation
  void _centerOnUser() {
    if (_controller == null || widget.userLocation == null) return;

    _hasInitialCentered = true;
    _controller!.animateCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(
          target: LatLng(
            widget.userLocation!.latitude,
            widget.userLocation!.longitude,
          ),
          zoom: 16,
        ),
      ),
    );
  }

  /// Center on initial center location with smooth animation
  /// Adjusts for bottom padding so the marker appears at the correct location
  void _centerOnInitialCenter() {
    if (_controller == null || widget.initialCenter == null) return;

    _hasInitialCentered = true;
    
    // Calculate adjusted center to compensate for bottom padding
    // When there's padding, we need to center the map slightly lower
    // so that the visual center (where marker is) matches the desired location
    final adjustedCenter = _adjustCenterForPadding(
      LatLng(
        widget.initialCenter!.latitude,
        widget.initialCenter!.longitude,
      ),
      16.0,
      widget.bottomPadding,
    );
    
    final newPosition = CameraPosition(
      target: adjustedCenter,
      zoom: 16,
    );
    
    _lastCameraPosition = newPosition; // Update last camera position
    
    _controller!.animateCamera(
      CameraUpdate.newCameraPosition(newPosition),
    );
  }
  
  /// Adjust center to compensate for bottom padding
  /// When centering the map, we need to center it slightly lower
  /// so that the visual center (where marker is) matches the desired location
  LatLng _adjustCenterForPadding(LatLng desiredVisualCenter, double zoom, double bottomPadding) {
    if (bottomPadding <= 0) {
      return desiredVisualCenter; // No padding, no adjustment needed
    }

    // Get screen dimensions
    final screenHeight = MediaQuery.of(context).size.height;
    final visibleHeight = screenHeight - bottomPadding;
    
    // Calculate offset from visual center to map center
    // Visual center is at screenHeight/2, map center should be at visibleHeight/2
    final centerY = screenHeight / 2;
    final visibleCenterY = visibleHeight / 2;
    final offsetFromCenter = centerY - visibleCenterY;
    
    // Convert pixel offset to latitude offset based on zoom level
    final zoomFactor = (zoom.toInt() - 10).clamp(0, 20);
    final metersPerPixel = 111000 / (screenHeight * (1 << zoomFactor));
    final metersPerScreen = metersPerPixel * screenHeight;
    final metersOffset = (offsetFromCenter / screenHeight) * metersPerScreen;
    final latOffset = metersOffset / 111000; // 1 degree ≈ 111km
    
    // To make the visual center match desiredVisualCenter, we need to center
    // the map at a LOWER latitude (subtract offset)
    return LatLng(
      desiredVisualCenter.latitude - latOffset,
      desiredVisualCenter.longitude,
    );
  }

  /// Calculate visual center considering bottom padding
  /// When there's bottom padding, the visual center (where the marker is) 
  /// is offset from the map's geographic center
  LatLng _calculateVisualCenter(LatLng mapCenter, double zoom, double bottomPadding) {
    if (bottomPadding <= 0) {
      return mapCenter; // No padding, center is correct
    }

    // Get screen dimensions
    final screenHeight = MediaQuery.of(context).size.height;
    final visibleHeight = screenHeight - bottomPadding;
    
    // Calculate offset from map center to visual center
    // Visual center is at screenHeight/2, but map center is at visibleHeight/2
    // The visual center is ABOVE the map center when there's bottom padding
    final centerY = screenHeight / 2;
    final visibleCenterY = visibleHeight / 2;
    final offsetFromCenter = centerY - visibleCenterY;
    
    // Convert pixel offset to latitude offset based on zoom level
    // At zoom 16, 1 degree ≈ 111km
    // Formula: metersPerPixel = 111000 / (screenHeight * 2^(zoom - 10))
    final zoomFactor = (zoom.toInt() - 10).clamp(0, 20);
    final metersPerPixel = 111000 / (screenHeight * (1 << zoomFactor));
    final metersPerScreen = metersPerPixel * screenHeight;
    final metersOffset = (offsetFromCenter / screenHeight) * metersPerScreen;
    final latOffset = metersOffset / 111000; // 1 degree ≈ 111km
    
    // Visual center is ABOVE map center, so we SUBTRACT the offset
    // (higher latitude = more north = visually higher on screen)
    return LatLng(
      mapCenter.latitude - latOffset,
      mapCenter.longitude,
    );
  }

  void _showOverview() {
    if (_controller == null) return;
    
    final bounds = _calculateBounds();
    if (bounds != null) {
      // Padding removido - usar padding mínimo
      final padding = EdgeInsets.only(
        top: 120,
        bottom: 0, // Padding removido
        left: 60,
        right: 60,
      );
      
      _controller!.animateCamera(
        CameraUpdate.newLatLngBounds(
          bounds,
          padding.top.clamp(40, 200),
        ),
      );
    }
  }
  
  /// Show route overview with proper bounds that account for bottom sheet
  void _showRouteOverview() {
    if (_controller == null) return;
    
    final bounds = _calculateRouteBounds();
    if (bounds != null) {
      // Padding removido - usar padding mínimo
      final padding = 0.0; // Padding removido
      
      _controller!.animateCamera(
        CameraUpdate.newLatLngBounds(bounds, padding),
      );
    }
  }

  void _followDriver() {
    if (_controller == null || widget.driverLocation == null) return;
    
    _controller!.animateCamera(
      CameraUpdate.newLatLng(
        LatLng(
          widget.driverLocation!.latitude,
          widget.driverLocation!.longitude,
        ),
      ),
    );
  }
  
  /// Calculate bounds specifically for the route (polyline + origin/destination)
  LatLngBounds? _calculateRouteBounds() {
    final points = <LatLng>[];
    
    // Include route polyline points
    if (widget.routePolyline != null && widget.routePolyline!.isNotEmpty) {
      for (final point in widget.routePolyline!) {
        points.add(LatLng(point.latitude, point.longitude));
      }
    }
    
    // Include markers (origin, destination, stops)
    if (widget.markers != null) {
      for (final marker in widget.markers!) {
        points.add(LatLng(marker.location.latitude, marker.location.longitude));
      }
    }
    
    if (points.isEmpty) return null;
    if (points.length == 1) {
      final point = points.first;
      return LatLngBounds(
        southwest: LatLng(point.latitude - 0.01, point.longitude - 0.01),
        northeast: LatLng(point.latitude + 0.01, point.longitude + 0.01),
      );
    }
    
    double minLat = points.first.latitude;
    double maxLat = points.first.latitude;
    double minLng = points.first.longitude;
    double maxLng = points.first.longitude;
    
    for (final point in points) {
      if (point.latitude < minLat) minLat = point.latitude;
      if (point.latitude > maxLat) maxLat = point.latitude;
      if (point.longitude < minLng) minLng = point.longitude;
      if (point.longitude > maxLng) maxLng = point.longitude;
    }
    
    // Padding removido - no ajustar bounds por bottom sheet
    // final latDiff = maxLat - minLat;
    // final bottomPadding = latDiff * (widget.bottomPadding / 400); // Proportional to sheet height
    
    return LatLngBounds(
      southwest: LatLng(minLat, minLng), // Padding removido
      northeast: LatLng(maxLat, maxLng),
    );
  }

  LatLngBounds? _calculateBounds() {
    final points = <LatLng>[];
    
    // Include route polyline points for accurate bounds
    if (widget.routePolyline != null && widget.routePolyline!.isNotEmpty) {
      for (final point in widget.routePolyline!) {
        points.add(LatLng(point.latitude, point.longitude));
      }
    }
    
    if (widget.userLocation != null) {
      points.add(LatLng(
        widget.userLocation!.latitude,
        widget.userLocation!.longitude,
      ));
    }
    
    if (widget.driverLocation != null) {
      points.add(LatLng(
        widget.driverLocation!.latitude,
        widget.driverLocation!.longitude,
      ));
    }
    
    if (widget.markers != null) {
      for (final marker in widget.markers!) {
        points.add(LatLng(marker.location.latitude, marker.location.longitude));
      }
    }
    
    if (points.isEmpty) return null;
    if (points.length == 1) {
      // Single point - create small bounds around it
      final point = points.first;
      return LatLngBounds(
        southwest: LatLng(point.latitude - 0.01, point.longitude - 0.01),
        northeast: LatLng(point.latitude + 0.01, point.longitude + 0.01),
      );
    }
    
    double minLat = points.first.latitude;
    double maxLat = points.first.latitude;
    double minLng = points.first.longitude;
    double maxLng = points.first.longitude;
    
    for (final point in points) {
      if (point.latitude < minLat) minLat = point.latitude;
      if (point.latitude > maxLat) maxLat = point.latitude;
      if (point.longitude < minLng) minLng = point.longitude;
      if (point.longitude > maxLng) maxLng = point.longitude;
    }
    
    return LatLngBounds(
      southwest: LatLng(minLat, minLng),
      northeast: LatLng(maxLat, maxLng),
    );
  }

  void _updatePadding() {
    // Padding is handled via the GoogleMap widget's padding property
    // which triggers a rebuild when bottomPadding changes
  }

  Set<Marker> _buildMarkers() {
    final markers = <Marker>{};
    
    // User location marker - distinctive blue dot
    if (widget.showUserLocation && widget.userLocation != null) {
      markers.add(Marker(
        markerId: const MarkerId('user'),
        position: LatLng(
          widget.userLocation!.latitude,
          widget.userLocation!.longitude,
        ),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
        anchor: const Offset(0.5, 0.5),
        zIndexInt: 10, // Above other markers
      ));
    }
    
    // Driver location marker (assigned driver)
    if (widget.driverLocation != null) {
      markers.add(Marker(
        markerId: const MarkerId('driver'),
        position: LatLng(
          widget.driverLocation!.latitude,
          widget.driverLocation!.longitude,
        ),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
        rotation: widget.driverLocation!.heading ?? 0,
        anchor: const Offset(0.5, 0.5),
        zIndexInt: 9,
      ));
    }
    
    // Custom markers (origin, destination, stops)
    if (widget.markers != null) {
      for (final marker in widget.markers!) {
        markers.add(Marker(
          markerId: MarkerId(marker.id),
          position: LatLng(marker.location.latitude, marker.location.longitude),
          icon: _getMarkerIcon(marker.type),
          infoWindow: marker.label != null 
              ? InfoWindow(title: marker.label)
              : InfoWindow.noText,
          zIndexInt: 8,
        ));
      }
    }
    
    // Nearby drivers with different icons for car vs moto
    if (widget.showNearbyDrivers && widget.nearbyDrivers != null) {
      for (int i = 0; i < widget.nearbyDrivers!.length; i++) {
        final driver = widget.nearbyDrivers![i];
        markers.add(Marker(
          markerId: MarkerId('nearby_driver_$i'),
          position: LatLng(driver.location.latitude, driver.location.longitude),
          icon: driver.isCar 
              ? BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen)
              : BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueViolet),
          rotation: driver.heading,
          alpha: 0.85,
          anchor: const Offset(0.5, 0.5),
          zIndexInt: 1,
        ));
      }
    }
    
    return markers;
  }

  BitmapDescriptor _getMarkerIcon(MarkerType type) {
    switch (type) {
      case MarkerType.pickup:
        return BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen);
      case MarkerType.destination:
        return BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed);
      case MarkerType.stop:
        return BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange);
      case MarkerType.driver:
        return BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueViolet);
    }
  }

  Set<Polyline> _buildPolylines() {
    if (widget.routePolyline == null || widget.routePolyline!.isEmpty) {
      return {};
    }
    
    return {
      Polyline(
        polylineId: const PolylineId('route'),
        points: widget.routePolyline!
            .map((l) => LatLng(l.latitude, l.longitude))
            .toList(),
        color: Colors.blue,
        width: 5,
        jointType: JointType.round,
        startCap: Cap.roundCap,
        endCap: Cap.roundCap,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final initialPosition = widget.initialCenter ?? 
        widget.userLocation ?? 
        const Location(latitude: 10.4806, longitude: -66.9036); // Caracas default
    
    final initialCameraPosition = CameraPosition(
      target: LatLng(initialPosition.latitude, initialPosition.longitude),
      zoom: 15,
    );
    
    // Initialize last camera position with initial position
    if (_lastCameraPosition == null) {
      _lastCameraPosition = initialCameraPosition;
    }
    
    return GoogleMap(
      initialCameraPosition: initialCameraPosition,
      onMapCreated: (controller) {
        _controller = controller;
        _updatePadding();
        widget.onMapCreated?.call(controller);
        
        // Center on initialCenter if provided (for confirm-origin step)
        if (widget.initialCenter != null && !_hasInitialCentered) {
          Future.delayed(const Duration(milliseconds: 500), () {
            _centerOnInitialCenter();
          });
        }
        // Center on user after map is created if we have location
        else if (widget.userLocation != null && !_hasInitialCentered) {
          Future.delayed(const Duration(milliseconds: 500), () {
            _centerOnUser();
          });
        }
      },
      onCameraMove: (position) {
        _lastCameraPosition = position; // Store the last camera position
        widget.onCameraMove?.call(position);
        // Publish to provider for overlay components - use visual center when publishing
        if (widget.publishMapState) {
          final visualCenter = _calculateVisualCenter(
            position.target,
            position.zoom,
            widget.bottomPadding,
          );
          ref.read(mapInteractionProvider.notifier).onCameraMove(
            visualCenter.latitude,
            visualCenter.longitude,
            position.zoom,
          );
        }
      },
      onCameraMoveStarted: () {
        _isUserDragging = true;
        widget.onUserDrag?.call();
        // Publish to provider for overlay components
        if (widget.publishMapState) {
          ref.read(mapInteractionProvider.notifier).onMapMoveStart();
        }
      },
      onCameraIdle: () {
        _isUserDragging = false;
        widget.onCameraIdle?.call();
        // Publish to provider for overlay components - calculate visual center
        // considering bottom padding to match the centered marker position
        if (widget.publishMapState && _lastCameraPosition != null && _controller != null) {
          // Calculate the visual center considering bottom padding
          // The marker is centered visually on screen, but the map center is offset by padding
          final visualCenter = _calculateVisualCenter(
            _lastCameraPosition!.target,
            _lastCameraPosition!.zoom,
            widget.bottomPadding,
          );
          
          ref.read(mapInteractionProvider.notifier).onMapIdle(
            visualCenter.latitude,
            visualCenter.longitude,
          );
        }
      },
      markers: _cachedMarkers,
      polylines: _cachedPolylines,
      myLocationEnabled: false,
      myLocationButtonEnabled: false,
      zoomControlsEnabled: false,
      mapToolbarEnabled: false,
      compassEnabled: false,
      // padding: EdgeInsets.only(bottom: widget.bottomPadding), // Padding removido
    );
  }
}

/// Custom map marker data
class MapMarker {
  final String id;
  final Location location;
  final MarkerType type;
  final String? label;

  const MapMarker({
    required this.id,
    required this.location,
    required this.type,
    this.label,
  });
}

/// Types of markers
enum MarkerType {
  pickup,
  destination,
  stop,
  driver,
}
