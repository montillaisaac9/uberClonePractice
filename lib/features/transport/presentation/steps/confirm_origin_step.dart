/// Confirm Origin Step (Overlay Mode)
/// 
/// Overlay step that allows users to fine-tune their pickup location
/// using a centered pin on the map with reverse geocoding.
library;

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/components/multi_step_sheet/models/flow_step.dart';
import '../providers/transport_provider.dart';
import '../providers/location_provider.dart';
import '../providers/map_state_provider.dart';
import '../widgets/place_search_sheet.dart';
import '../widgets/save_address_sheet.dart';
import '../../domain/entities/location.dart';
import '../config/transport_flow_config.dart';

/// Overlay step for confirming/adjusting origin location
class ConfirmOriginStep extends ConsumerStatefulWidget {
  final StepContext stepContext;
  
  /// Whether this is being used to save a new address
  final bool isSaveAddressMode;

  const ConfirmOriginStep({
    super.key,
    required this.stepContext,
    this.isSaveAddressMode = false,
  });

  @override
  ConsumerState<ConfirmOriginStep> createState() => _ConfirmOriginStepState();
}

class _ConfirmOriginStepState extends ConsumerState<ConfirmOriginStep>
    with SingleTickerProviderStateMixin {
  late AnimationController _pinAnimationController;
  late Animation<double> _pinBounceAnimation;
  
  bool _isLoading = false;
  String _currentAddress = 'Cargando dirección...';
  double? _currentLat;
  double? _currentLng;
  Timer? _debounceTimer;
  bool _lastIsMoving = false;
  bool _showTooltip = true; // Tooltip "Mueve el mapa..."
  bool _hasInitializedMapState = false;

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _loadInitialAddress();
  }

  void _setupAnimations() {
    _pinAnimationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    
    _pinBounceAnimation = Tween<double>(begin: 0, end: -10).animate(
      CurvedAnimation(
        parent: _pinAnimationController,
        curve: Curves.easeInOut,
      ),
    );
  }

  void _loadInitialAddress() {
    // First try to get from existing origin in ride
    final ride = ref.read(transportProvider).currentRide;
    if (ride?.origin != null) {
      _currentLat = ride!.origin!.latitude;
      _currentLng = ride.origin!.longitude;
      _currentAddress = ride.origin!.address ?? 'Cargando dirección...';
      if (ride.origin!.address == null) {
        _reverseGeocode(ride.origin!.latitude, ride.origin!.longitude);
      }
      return;
    }

    // Fall back to current location
    final location = ref.read(locationProvider).currentLocation;
    if (location != null) {
      _currentLat = location.latitude;
      _currentLng = location.longitude;
      _reverseGeocode(location.latitude, location.longitude);
    }
  }

  @override
  void dispose() {
    _pinAnimationController.dispose();
    _debounceTimer?.cancel();
    super.dispose();
  }

  /// Handle map state changes from provider
  void _handleMapStateChange(MapInteractionState? prev, MapInteractionState next) {
    // Handle map movement animation
    if (next.isMoving != _lastIsMoving) {
      _lastIsMoving = next.isMoving;
      if (next.isMoving) {
        _pinAnimationController.forward();
      } else {
        _pinAnimationController.reverse();
      }
    }
    
    // Handle map idle - reverse geocode new center
    if (!next.isMoving && next.center != null) {
      final newLat = next.center!.latitude;
      final newLng = next.center!.longitude;
      
      // Only update if position changed significantly
      if (_currentLat == null || _currentLng == null ||
          (newLat - _currentLat!).abs() > 0.0001 ||
          (newLng - _currentLng!).abs() > 0.0001) {
        _currentLat = newLat;
        _currentLng = newLng;
        
        // Debounce reverse geocoding
        _debounceTimer?.cancel();
        _debounceTimer = Timer(const Duration(milliseconds: 300), () {
          _reverseGeocode(newLat, newLng);
        });
      }
    }
  }

  Future<void> _reverseGeocode(double latitude, double longitude) async {
    setState(() => _isLoading = true);
    
    try {
      final placesService = ref.read(googlePlacesServiceProvider);
      final address = await placesService.reverseGeocode(latitude, longitude);
      
      if (mounted) {
        setState(() {
          _currentAddress = address ?? 'No se pudo obtener la dirección';
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _currentAddress = 'No se pudo obtener la dirección';
          _isLoading = false;
        });
      }
    }
  }

  void _confirmLocation() async {
    if (_currentLat == null || _currentLng == null) return;
    
    // Prevent multiple simultaneous calls
    if (_isLoading) return;
    
    final location = Location(
      latitude: _currentLat!,
      longitude: _currentLng!,
      address: _currentAddress,
    );
    
    final isPickingToSave = ref.read(transportProvider).isPickingLocationToSave;

    if (widget.isSaveAddressMode || isPickingToSave) {
      // Show save address dialog
      _showSaveAddressSheet(location);
    } else {
      setState(() => _isLoading = true);
      
      // Update origin in state
      ref.read(transportProvider.notifier).setOrigin(location);
      
      // Calculate route and advance to select vehicle step
      // The calculateRoute method will automatically update status to selectingVehicle
      try {
        await ref.read(transportProvider.notifier).calculateRoute();
        
        // Check if there was an error in the state
        final transportState = ref.read(transportProvider);
        if (transportState.error != null && mounted) {
          // Show error snackbar if route calculation fails
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                transportState.error!.contains('502') 
                  ? 'Error del servidor. Por favor, intenta de nuevo en unos momentos.'
                  : 'Error al calcular la ruta. Intenta de nuevo.',
              ),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 5),
              action: SnackBarAction(
                label: 'Reintentar',
                textColor: Colors.white,
                onPressed: () {
                  ref.read(transportProvider.notifier).clearError();
                  _confirmLocation();
                },
              ),
            ),
          );
        }
      } catch (e) {
        // Show error snackbar if route calculation fails
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                e.toString().contains('502') 
                  ? 'Error del servidor. Por favor, intenta de nuevo en unos momentos.'
                  : 'Error al calcular la ruta. Intenta de nuevo.',
              ),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 5),
              action: SnackBarAction(
                label: 'Reintentar',
                textColor: Colors.white,
                onPressed: () {
                  ref.read(transportProvider.notifier).clearError();
                  _confirmLocation();
                },
              ),
            ),
          );
        }
      } finally {
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
    }
  }

  Future<void> _showSaveAddressSheet(Location location) async {
    final result = await showSaveAddressSheet(
      context: context,
      location: location,
      address: _currentAddress,
    );

    if (result != null && mounted) {
      // Address was saved, go back
      // Clear flow flag
      ref.read(transportProvider.notifier).setPickingLocationToSave(false);
      widget.stepContext.goBack();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final screenSize = MediaQuery.of(context).size;
    final topPadding = MediaQuery.of(context).padding.top;
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    
    // Initialize map state after first build (safe to modify providers here)
    if (!_hasInitializedMapState) {
      _hasInitializedMapState = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          final ride = ref.read(transportProvider).currentRide;
          if (ride != null && ride.origin != null) {
            ref.read(mapInteractionProvider.notifier).setInitialCenter(ride.origin!);
          } else {
            final location = ref.read(locationProvider).currentLocation;
            if (location != null) {
              ref.read(mapInteractionProvider.notifier).setInitialCenter(location);
            }
          }
        }
      });
    }
    
    // Listen to map state changes
    final mapState = ref.watch(mapInteractionProvider);
    ref.listen(mapInteractionProvider, _handleMapStateChange);
    
    // Colors - Amarillo/Verde como en la imagen
    const pinColor = Color(0xFFFFD700); // Teal/Verde agua
    const buttonColor = Color(0xFFFFD700); // Mismo color para el botón

    return Stack(
      children: [
        // Back button
        Positioned(
          top: topPadding + 12,
          left: 16,
          child: _BackButton(onPressed: () {
            // Clear flag in case we were in save mode
            ref.read(transportProvider.notifier).setPickingLocationToSave(false);
            // Explicitly go to "Home" (Select Destination)
            widget.stepContext.goToStep(TransportStepIds.selectDestination);
          }),
        ),

        // Top card with title and address
        Positioned(
          top: topPadding + 12,
          left: 60,
          right: 16,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(25),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Confirma el lugar de origen',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 8),
                // Divider
                Container(
                  height: 1,
                  color: Colors.grey.shade200,
                ),
                const SizedBox(height: 12),
                // "Desde" label
                Text(
                  'Desde',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade500,
                  ),
                ),
                const SizedBox(height: 4),
                // Address row with icon
                Row(
                  children: [
                    Icon(
                      Icons.location_on,
                      color: pinColor,
                      size: 24,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _isLoading
                          ? Row(
                              children: [
                                SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: pinColor,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Obteniendo dirección...',
                                  style: TextStyle(
                                    color: Colors.grey.shade500,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            )
                          : Text(
                              _currentAddress,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                                color: Colors.black87,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        // Tooltip "Mueve el mapa para indicar el lugar exacto"
        if (_showTooltip)
          Positioned(
            top: topPadding + 145,
            left: 32,
            right: 32,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFF2D3748), // Dark gray/blue
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withAlpha(40),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Mueve el mapa para indicar el lugar exacto',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => setState(() => _showTooltip = false),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.white.withAlpha(30),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.close,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

        // Center pin with animation - centered exactly in the middle of the screen
        Positioned.fill(
          child: Center(
            child: AnimatedBuilder(
              animation: _pinBounceAnimation,
              builder: (context, child) {
                return Transform.translate(
                  offset: Offset(0, _pinBounceAnimation.value),
                  child: child,
                );
              },
              child: _CenterPin(isMoving: mapState.isMoving, pinColor: pinColor),
            ),
          ),
        ),

        // "¡Estás aquí!" bubble below pin
        Positioned(
          left: 0,
          right: 0,
          top: (screenSize.height * 0.5) + 35,
          child: Center(
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 200),
              opacity: mapState.isMoving ? 0 : 1,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFF2D3748),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha(40),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Text(
                  '¡Estás aquí!',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ),

        // Bottom confirm button
        Positioned(
          left: 24,
          right: 24,
          bottom: bottomPadding + 24,
          child: Consumer(
            builder: (context, ref, _) {
              final isLoadingRoute = ref.watch(transportProvider.select((s) => s.isLoadingRoute));
              final isButtonLoading = _isLoading || isLoadingRoute;
              
              return ElevatedButton(
                onPressed: isButtonLoading ? null : _confirmLocation,
                style: ElevatedButton.styleFrom(
                  backgroundColor: buttonColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                  elevation: 4,
                  shadowColor: buttonColor.withAlpha(100),
                ),
                child: isButtonLoading
                    ? SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Text(
                        'Sí, estoy aquí',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Center pin widget with shadow - Style matching the reference image
class _CenterPin extends StatelessWidget {
  final bool isMoving;
  final Color pinColor;

  const _CenterPin({
    required this.isMoving,
    required this.pinColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Pin marker - simple drop shape like Google Maps
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: pinColor,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: [
              BoxShadow(
                color: pinColor.withAlpha(100),
                blurRadius: 8,
                spreadRadius: 1,
              ),
              BoxShadow(
                color: Colors.black.withAlpha(30),
                blurRadius: 6,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: const Center(
            child: Icon(
              Icons.circle,
              color: Colors.white,
              size: 10,
            ),
          ),
        ),
        // Pin stem/pointer
        CustomPaint(
          size: const Size(16, 12),
          painter: _PinPointerPainter(color: pinColor),
        ),
        // Shadow ellipse on the ground
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: isMoving ? 16 : 10,
          height: isMoving ? 8 : 5,
          margin: const EdgeInsets.only(top: 2),
          decoration: BoxDecoration(
            color: Colors.black.withAlpha(isMoving ? 40 : 80),
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ],
    );
  }
}

/// Custom painter for the pin pointer/stem
class _PinPointerPainter extends CustomPainter {
  final Color color;

  _PinPointerPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = Path()
      ..moveTo(size.width / 2 - 6, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width / 2 + 6, 0)
      ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Back button widget - circular white button with arrow
class _BackButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _BackButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      elevation: 2,
      shadowColor: Colors.black.withAlpha(40),
      child: InkWell(
        onTap: onPressed,
        customBorder: const CircleBorder(),
        child: Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          child: const Icon(
            Icons.arrow_back,
            color: Colors.black87,
            size: 22,
          ),
        ),
      ),
    );
  }
}
