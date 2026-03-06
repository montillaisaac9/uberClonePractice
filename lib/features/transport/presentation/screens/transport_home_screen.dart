/// Transport Home Screen - Main entry point for transport feature.
///
/// This screen displays a map as background with a multi-step bottom sheet
/// that guides the user through the ride booking flow.
library;

import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../../shared/components/multi_step_sheet/multi_step_sheet.dart';
import '../../../../shared/providers/permissions_provider.dart';
import '../../../../shared/services/permissions_service.dart';
import '../providers/transport_provider.dart';
import '../providers/location_provider.dart';
import '../providers/map_state_provider.dart';
import '../widgets/reusable_map.dart';
import '../widgets/transport_top_bar.dart';
import '../utils/map_utils.dart';
import '../../domain/entities/location.dart' as entities;
import '../../domain/entities/ride.dart';
import '../config/transport_flow_config.dart';
import '../../../../core/providers/connectivity_provider.dart';
import 'package:yavoy_rides/features/home/presentation/widgets/app_drawer.dart';
import 'package:yavoy_rides/features/auth/presentation/providers/auth_provider.dart';

/// Main transport home screen with map and bottom sheet flow
class TransportHomeScreen extends ConsumerStatefulWidget {
  const TransportHomeScreen({super.key});

  @override
  ConsumerState<TransportHomeScreen> createState() =>
      _TransportHomeScreenState();
}

class _TransportHomeScreenState extends ConsumerState<TransportHomeScreen>
    with WidgetsBindingObserver {
  // ignore: unused_field
  GoogleMapController? _mapController;
  late FlowStepController _flowController;

  // Performance: Use ValueNotifier for granular updates instead of setState
  final ValueNotifier<double> _sheetHeightNotifier = ValueNotifier(0.3);

  bool _showPermissionOverlay = false;

  // Performance: ThrottleSheet height updates with proper debouncing
  DateTime _lastSheetUpdate = DateTime.now();
  static const _sheetUpdateThrottle = Duration(milliseconds: 16); // ~60fps max

  // Performance: Cache markers to avoid rebuilding on every frame
  List<MapMarker> _cachedMarkers = [];
  TransportState? _lastTransportState;

  // Bootstrap state - shows loading until location is ready
  bool _isBootstrapping = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // Defer modifications until after the first build
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _initializeFlow();
        _bootstrapApp();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sheetHeightNotifier.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      debugPrint('[TransportHome] Resumed, re-checking permissions');
      _checkLocationPermission();
    }
  }

  void _initializeFlow() {
    final transportNotifier = ref.read(transportProvider.notifier);

    _flowController = FlowStepController(
      steps: TransportFlowConfig.steps,
      onComplete: (data) => _handleFlowComplete(data),
      onCancel: () => _handleFlowCancel(),
    );

    // FIX: Listen for visual step changes to sync internal state
    // When the user goes "Back" to the first step, we must reset the RideStatus
    // otherwise the "Continue" button will be ignored (no status change detected).
    _flowController.addListener((flowState) {
      if (flowState.currentStepId == TransportStepIds.selectDestination) {
        final currentStatus = ref.read(transportProvider).status;
        // Only force update if we are stuck in a future state
        if (currentStatus != RideStatus.selectingDestination &&
            currentStatus != RideStatus.idle &&
            currentStatus != RideStatus.cancelled &&
            currentStatus != RideStatus.completed) {
          debugPrint(
            'TransportFlow: Syncing status mismatch. Visual: SelectDestination, Logic: $currentStatus -> Resetting to selectingDestination',
          );
          ref
              .read(transportProvider.notifier)
              .updateStatus(RideStatus.selectingDestination);
        }
      }
    });

    // Start a new ride flow ONLY if there isn't one (rehydrated)
    final transportState = ref.read(transportProvider);
    if (transportState.currentRide == null) {
      transportNotifier.startNewRide();
    } else {
      // If we have a rehydrated ride, sync the flow controller to the correct step
      final stepId = _mapStatusToStepId(transportState.status);
      if (stepId != null) {
        _flowController.goToStep(stepId);
      }
    }

    // Don't load drivers yet - wait for bootstrap to complete
  }

  /// Bootstrap the app - get location and initial data
  Future<void> _bootstrapApp() async {
    debugPrint('[Bootstrap] Starting app bootstrap...');

    // First check permissions
    await _checkLocationPermission();

    // Load vehicle types from backend
    final transportNotifier = ref.read(transportProvider.notifier);
    await transportNotifier.loadVehicleTypes();

    // Load saved addresses from backend
    await transportNotifier.loadSavedAddresses();

    // Try to get user's actual location
    final locationNotifier = ref.read(locationProvider.notifier);
    final location = await locationNotifier.getCurrentLocation();

    if (location != null) {
      debugPrint(
        '[Bootstrap] Got user location: ${location.latitude}, ${location.longitude}',
      );
      // Now generate nearby drivers around actual location
      _loadNearbyDrivers();
    } else {
      debugPrint('[Bootstrap] Could not get location, using default');
      // Still generate drivers even with default location
      _loadNearbyDrivers();
    }

    // Bootstrap complete
    if (mounted) {
      setState(() => _isBootstrapping = false);
    }
    debugPrint('[Bootstrap] Bootstrap complete');
  }

  // Local state for nearby drivers (with vehicle type info)
  List<NearbyDriver> _nearbyDrivers = [];

  void _loadNearbyDrivers() {
    // Get user's current location
    final locationState = ref.read(locationProvider);
    final userLocation = locationState.currentLocation;

    // Generate drivers around user location or default location
    final centerLocation =
        userLocation ??
        const entities.Location(latitude: 10.4806, longitude: -66.9036);

    final drivers = generateNearbyDrivers(
      center: centerLocation,
      count: 15,
      radiusKm: 2.5,
      carRatio: 0.65, // 65% cars, 35% motos
    );

    setState(() {
      _nearbyDrivers = drivers;
    });
  }

  Future<void> _checkLocationPermission() async {
    final permissionsNotifier = ref.read(permissionsProvider.notifier);
    await permissionsNotifier.checkAllPermissions();

    final permissionsState = ref.read(permissionsProvider);
    if (!permissionsState.isLocationGranted) {
      if (mounted) {
        setState(() => _showPermissionOverlay = true);
      }
    } else {
      if (mounted) {
        setState(() => _showPermissionOverlay = false);
      }
    }
  }

  void _handleFlowComplete(Map<String, dynamic> data) {
    // Flow completed (ride finished and rated)
    debugPrint('Transport flow completed: $data');
    _flowController.reset();
    ref.read(transportProvider.notifier).reset();
  }

  void _handleFlowCancel() {
    debugPrint('Transport flow cancelled');
    _flowController.reset();
    final state = ref.read(transportProvider);
    if (state.currentRide?.id != null) {
      ref.read(transportProvider.notifier).cancelCurrentRide();
    } else {
      ref.read(transportProvider.notifier).cancelRide();
    }
  }

  void _onSheetHeightChanged(double height) {
    // Performance: Throttle updates to max 60fps
    final now = DateTime.now();
    if (now.difference(_lastSheetUpdate) < _sheetUpdateThrottle) {
      return;
    }
    _lastSheetUpdate = now;

    // Only update ValueNotifier if value actually changed significantly (>1%)
    // This prevents unnecessary rebuilds for tiny fluctuations
    if ((_sheetHeightNotifier.value - height).abs() > 0.01) {
      _sheetHeightNotifier.value = height;
    }
  }

  void _onMapCreated(GoogleMapController controller) {
    _mapController = controller;
  }

  void _recenterMap() {
    final state = ref.read(transportProvider);
    if (state.currentRide == null) return;

    // Trigger the ReusableMap to update its camera based on current mode
    setState(() => _isUserMovingMap = false);
  }

  /// Center map on origin location with close zoom for confirm-origin step
  void _centerMapOnOrigin(entities.Location origin) {
    if (_mapController == null || !mounted) return;

    _mapController!.animateCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(
          target: LatLng(origin.latitude, origin.longitude),
          zoom: 17.0, // Close zoom to see street names
        ),
      ),
    );

    // Update map state provider with initial center
    ref.read(mapInteractionProvider.notifier).setInitialCenter(origin);
  }

  bool _isUserMovingMap = false;

  @override
  Widget build(BuildContext context) {
    final transportState = ref.watch(transportProvider);
    final locationState = ref.watch(locationProvider);
    final currentStep = _flowController.currentStep;

    // Get screen height for padding calculation
    final screenHeight = MediaQuery.of(context).size.height;

    // Listen for status changes to sync flow steps
    ref.listen(transportProvider, (previous, next) {
      if (previous?.status != next.status) {
        final stepId = _mapStatusToStepId(next.status);
        if (stepId != null) {
          _flowController.goToStep(stepId);
        }

        // When entering confirm-origin step, center map on origin location
        if (next.status == RideStatus.confirmingOrigin &&
            next.currentRide?.origin != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _centerMapOnOrigin(next.currentRide!.origin!);
          });
        }
      }
    });

    return Scaffold(
      drawer: const AppDrawer(),
      body: Stack(
        children: [
          // Map as background with ValueListenableBuilder for performance
          MultiStepBottomSheet(
            currentStep: currentStep,
            stepContext: _flowController.createContext(
              snapTo: (point) {
                // Handle snap changes
                _onSheetHeightChanged(point);
              },
            ),
            onSnapChanged: _onSheetHeightChanged,
            // Performance: Use ValueListenableBuilder so only the map rebuilds on sheet height change
            backgroundContent: ValueListenableBuilder<double>(
              valueListenable: _sheetHeightNotifier,
              builder: (context, sheetHeight, child) {
                final bottomPadding = 0.0; // Padding removido
                // Enable map state publishing when in confirm-origin step or picking location to save
                final isConfirmingOrigin =
                    transportState.status == RideStatus.confirmingOrigin ||
                    transportState.isPickingLocationToSave;
                // When confirming origin, center on the origin location (or current location if origin not set)
                final centerLocation = isConfirmingOrigin
                    ? (transportState.currentRide?.origin ??
                          locationState.currentLocation)
                    : locationState.currentLocation;
                return RepaintBoundary(
                  child: ReusableMap(
                    initialCenter: centerLocation,
                    userLocation: locationState.currentLocation,
                    driverLocation: transportState.currentRide?.driverLocation,
                    routePolyline: transportState.currentRide?.routePolyline,
                    markers: _getCachedMarkers(transportState),
                    cameraMode: _isUserMovingMap
                        ? MapCameraMode.userControl
                        : (isConfirmingOrigin
                              ? MapCameraMode.userControl
                              : _getCameraMode(transportState)),
                    bottomPadding: bottomPadding,
                    onMapCreated: _onMapCreated,
                    onUserDrag: () => setState(() => _isUserMovingMap = true),
                    showUserLocation:
                        !isConfirmingOrigin, // Hide user marker when confirming origin (center pin is shown instead)
                    showNearbyDrivers:
                        transportState.status == RideStatus.idle ||
                        transportState.status ==
                            RideStatus.selectingDestination,
                    nearbyDrivers: _nearbyDrivers,
                    publishMapState:
                        isConfirmingOrigin, // Publish map state for overlay components
                  ),
                );
              },
            ),
          ),

          // Network banner
          _buildOfflineBanner(),

          // Top bar with greeting and menu - Hide when confirming origin, selecting vehicle, or picking location to save
          if (transportState.status != RideStatus.confirmingOrigin &&
              transportState.status != RideStatus.selectingVehicle &&
              !transportState.isPickingLocationToSave)
            SafeArea(
              child: Builder(
                builder: (context) => TransportTopBar(
                  userName: ref.watch(authProvider).user?.name ?? 'Usuario',
                  onMenuPressed: () => _showMenu(context),
                  isGlassStyle: true,
                ),
              ),
            ),

          // Back button overlay when selecting vehicle
          if (transportState.status == RideStatus.selectingVehicle)
            Positioned(
              top: MediaQuery.of(context).padding.top + 12,
              left: 16,
              child: _BackButtonOverlay(
                onBack: () {
                  // Clear route and destination (this also resets status to selectingDestination)
                  ref
                      .read(transportProvider.notifier)
                      .clearRouteAndDestination();
                  // The listener will automatically sync the flow step
                },
              ),
            ),

          // Recenter Button - also uses ValueListenableBuilder for the position
          if (_isUserMovingMap && transportState.currentRide != null)
            ValueListenableBuilder<double>(
              valueListenable: _sheetHeightNotifier,
              builder: (context, sheetHeight, child) {
                final bottomPadding = screenHeight * sheetHeight + 16;
                return Positioned(
                  right: 16,
                  bottom: bottomPadding + 80,
                  child: FloatingActionButton.small(
                    onPressed: _recenterMap,
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.blue,
                    child: const Icon(Icons.my_location),
                  ),
                );
              },
            ),

          // Location permission overlay
          if (_showPermissionOverlay)
            _LocationPermissionOverlay(
              onEnablePressed: () => _requestLocationPermission(),
              onSettingsPressed: () => _openAppSettings(),
              onExitPressed: () => _exitApp(),
            ),

          // Global loading spinner
          if (_isBootstrapping ||
              transportState.isLoadingRoute ||
              transportState.isCreatingRide)
            _LoadingOverlay(
              message: _isBootstrapping
                  ? 'Iniciando...'
                  : transportState.isLoadingRoute
                  ? 'Calculando ruta...'
                  : 'Creando viaje...',
            ),

          // Debug Cancel Button - Persistent 'X' as requested
          if (transportState.currentRide != null &&
              transportState.status != RideStatus.idle &&
              transportState.status != RideStatus.completed &&
              transportState.status != RideStatus.cancelled)
            ValueListenableBuilder<double>(
              valueListenable: _sheetHeightNotifier,
              builder: (context, sheetHeight, child) {
                // Determine position relative to the sheet top
                // sheetHeight is the factor (0.0 to 1.0) of screen height
                final sheetTop = screenHeight * (1 - sheetHeight);

                return Positioned(
                  top: sheetTop - 60, // Positioned above the sheet handle
                  right: 16,
                  child: _DebugCancelButton(
                    onCancel: () {
                      debugPrint('DEBUG: Manual cancel from debug "X" button');
                      final state = ref.read(transportProvider);
                      if (state.currentRide?.id != null) {
                        debugPrint(
                          'DEBUG: Cancelling ride ${state.currentRide?.id} on backend',
                        );
                        ref
                            .read(transportProvider.notifier)
                            .cancelCurrentRide();
                        _flowController.reset();
                      } else {
                        debugPrint('DEBUG: resetting local flow');
                        ref.read(transportProvider.notifier).reset();
                        _flowController.reset();
                      }
                    },
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  String? _mapStatusToStepId(RideStatus status) {
    switch (status) {
      case RideStatus.selectingDestination:
        return TransportStepIds.selectDestination;
      case RideStatus.confirmingOrigin:
        return TransportStepIds.confirmOrigin;
      case RideStatus.selectingVehicle:
        return TransportStepIds.selectVehicle;
      case RideStatus.selectingPayment:
        return TransportStepIds.paymentMethods;
      case RideStatus.searchingDriver:
        return TransportStepIds.searchingDriver;
      case RideStatus.driverAssigned:
      case RideStatus.driverComing:
      case RideStatus.driverArrived:
        return TransportStepIds.driverMatched;
      case RideStatus.tripStarted:
      case RideStatus.inTransit:
      case RideStatus.atStop:
        return TransportStepIds.tripActive;
      case RideStatus.arrivedDestination:
        return TransportStepIds.arrivedDestination;
      case RideStatus.rating:
        return TransportStepIds.rating;
      case RideStatus.idle:
      case RideStatus.completed:
      case RideStatus.cancelled:
        return TransportStepIds.selectDestination; // Reset to start
    }
  }

  List<MapMarker> _buildMarkers(TransportState state) {
    final markers = <MapMarker>[];
    final ride = state.currentRide;

    if (ride == null) return markers;

    // Origin marker
    if (ride.origin != null) {
      markers.add(
        MapMarker(
          id: 'origin',
          location: ride.origin!,
          type: MarkerType.pickup,
          label: 'Origen',
        ),
      );
    }

    // Destination marker
    if (ride.destination != null) {
      markers.add(
        MapMarker(
          id: 'destination',
          location: ride.destination!,
          type: MarkerType.destination,
          label: 'Destino',
        ),
      );
    }

    // Intermediate stops
    for (int i = 0; i < ride.intermediateStops.length; i++) {
      final stop = ride.intermediateStops[i];
      markers.add(
        MapMarker(
          id: 'stop_$i',
          location: entities.Location(
            latitude: stop.location.latitude,
            longitude: stop.location.longitude,
            address: stop.address,
          ),
          type: MarkerType.stop,
          label: 'Parada ${i + 1}',
        ),
      );
    }

    return markers;
  }

  /// Performance: Only rebuild markers when critical transport state changes
  List<MapMarker> _getCachedMarkers(TransportState state) {
    // Check specifically for changes that effect map markers
    final ride = state.currentRide;
    final lastRide = _lastTransportState?.currentRide;

    final shouldRebuild =
        _lastTransportState == null ||
        // Status changes often change markers (e.g. driver coming)
        ride?.status != lastRide?.status ||
        // Location changes
        ride?.origin != lastRide?.origin ||
        ride?.destination != lastRide?.destination ||
        // Drivers moving
        ride?.driverLocation != lastRide?.driverLocation ||
        state.nearbyDrivers != _lastTransportState?.nearbyDrivers ||
        // Stops added/removed
        ride?.stops.length != lastRide?.stops.length;

    if (shouldRebuild) {
      _lastTransportState = state;
      _cachedMarkers = _buildMarkers(state);
    }
    return _cachedMarkers;
  }

  MapCameraMode _getCameraMode(TransportState state) {
    final status = state.status;

    if (status == RideStatus.driverComing) {
      return MapCameraMode.followDriverToPickup;
    }

    if (status == RideStatus.inTransit || status == RideStatus.tripStarted) {
      return MapCameraMode.followDriverInTrip;
    }

    return MapCameraMode.overview;
  }

  void _showMenu(BuildContext context) {
    // Show drawer or menu bottom sheet
    Scaffold.of(context).openDrawer();
  }

  Future<void> _requestLocationPermission() async {
    debugPrint('[TransportHome] Requesting location permission...');
    final status = await ref
        .read(permissionsProvider.notifier)
        .requestLocationPermission();
    debugPrint('[TransportHome] Permission result: $status');
    if (status == AppPermissionStatus.granted) {
      debugPrint('[TransportHome] Permission granted, hiding overlay');
      setState(() => _showPermissionOverlay = false);
    } else {
      debugPrint('[TransportHome] Permission NOT granted, overlay stays');
    }
  }

  Future<void> _openAppSettings() async {
    await ref.read(permissionsProvider.notifier).openSettings();
  }

  void _exitApp() {
    SystemNavigator.pop();
  }

  Widget _buildOfflineBanner() {
    final connectivity = ref.watch(connectivityProvider);
    final isOnline =
        connectivity.value != ConnectivityStatus.none &&
        connectivity.value != null;

    if (isOnline) return const SizedBox.shrink();

    return Positioned(
      top: MediaQuery.of(context).padding.top + 80,
      left: 16,
      right: 16,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.red.withAlpha(230),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(50),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: const Row(
          children: [
            Icon(Icons.wifi_off, color: Colors.white, size: 20),
            SizedBox(width: 12),
            Text(
              'Sin conexión a internet',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Overlay shown when location permission is denied
class _LocationPermissionOverlay extends StatelessWidget {
  final VoidCallback onEnablePressed;
  final VoidCallback onSettingsPressed;
  final VoidCallback onExitPressed;

  const _LocationPermissionOverlay({
    required this.onEnablePressed,
    required this.onSettingsPressed,
    required this.onExitPressed,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      color: Colors.black87,
      child: Center(
        child: Container(
          margin: const EdgeInsets.all(32),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Location icon
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.colorScheme.error.withAlpha(20),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.location_off_rounded,
                  size: 48,
                  color: theme.colorScheme.error,
                ),
              ),
              const SizedBox(height: 24),

              // Title
              Text(
                'Ubicación necesaria',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),

              // Description
              Text(
                'Para ofrecerte un servicio seguro y preciso, YaVoy necesita acceso a tu ubicación.\n\nSin este permiso, la aplicación no puede funcionar y deberá cerrarse.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withAlpha(180),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),

              // Enable button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: onEnablePressed,
                  child: const Text('Permitir ubicación'),
                ),
              ),
              const SizedBox(height: 12),

              // Settings button
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: onSettingsPressed,
                  child: const Text('Abrir Ajustes'),
                ),
              ),

              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 16),

              // Exit button
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: onExitPressed,
                  style: TextButton.styleFrom(
                    foregroundColor: theme.colorScheme.error,
                  ),
                  child: const Text('Salir de la aplicación'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Full screen loading overlay with glass effect
class _LoadingOverlay extends StatelessWidget {
  final String message;

  const _LoadingOverlay({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black.withAlpha(80),
      child: BackdropFilter(
        filter: ColorFilter.mode(Colors.black.withAlpha(20), BlendMode.darken),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 32),
              margin: const EdgeInsets.symmetric(horizontal: 40),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface.withAlpha(220),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withAlpha(40),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
                border: Border.all(color: Colors.white.withAlpha(40), width: 1),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(
                    width: 40,
                    height: 40,
                    child: CircularProgressIndicator(strokeWidth: 3),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    message,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Por favor espera un momento',
                    style: TextStyle(
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withAlpha(120),
                      fontSize: 13,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Back button overlay widget - positioned over the map
class _BackButtonOverlay extends StatelessWidget {
  final VoidCallback onBack;

  const _BackButtonOverlay({required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      elevation: 3,
      shadowColor: Colors.black.withAlpha(40),
      child: InkWell(
        onTap: onBack,
        customBorder: const CircleBorder(),
        child: Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          child: const Icon(Icons.arrow_back, color: Colors.black87, size: 22),
        ),
      ),
    );
  }
}

/// Debug floating cancel button
class _DebugCancelButton extends StatelessWidget {
  final VoidCallback onCancel;

  const _DebugCancelButton({required this.onCancel});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.red.shade600,
      elevation: 8,
      shadowColor: Colors.black.withAlpha(80),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: () {
          // Show a quick snackbar just to confirm it's working
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Cancelando viaje (DEBUG)...'),
              duration: Duration(seconds: 1),
            ),
          );
          onCancel();
        },
        customBorder: const CircleBorder(),
        child: Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withAlpha(100), width: 2),
          ),
          child: const Icon(Icons.close_rounded, color: Colors.white, size: 26),
        ),
      ),
    );
  }
}
