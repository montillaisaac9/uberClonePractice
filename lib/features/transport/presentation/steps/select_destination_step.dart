/// Select Destination Step - Redesigned
/// 
/// First step in the transport flow where users select their
/// destination and origin locations with multi-stop support.
/// 
/// UX Features:
/// - Timeline-style location inputs (vertical line connecting stops)
/// - Google Places autocomplete for address search
/// - Add/remove intermediate stops
/// - Saved addresses with categories
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/components/multi_step_sheet/models/flow_step.dart';
import '../providers/location_provider.dart';
import '../providers/transport_provider.dart';
import '../providers/repository_provider.dart';
import '../../domain/entities/location.dart';
import '../../domain/entities/stop_point.dart';
import '../../domain/repositories/transport_repository.dart';
import '../config/transport_flow_config.dart';
import '../widgets/place_search_sheet.dart';

/// Step for selecting destination and origin with multi-stop support
class SelectDestinationStep extends ConsumerStatefulWidget {
  final StepContext stepContext;

  const SelectDestinationStep({
    super.key,
    required this.stepContext,
  });

  @override
  ConsumerState<SelectDestinationStep> createState() => _SelectDestinationStepState();
}

class _SelectDestinationStepState extends ConsumerState<SelectDestinationStep> {
  // Local state for locations (synced with provider)
  String _originText = 'Tu ubicación actual';
  String? _destinationText;
  List<_IntermediateStop> _intermediateStops = [];
  
  static const int _maxIntermediateStops = 3;

  @override
  void initState() {
    super.initState();
    _syncFromProvider();
    
    // Auto-set origin to current location if missing
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ride = ref.read(transportProvider).currentRide;
      if (ride?.origin == null) {
        _setOriginToCurrentLocation();
      }
    });
  }
  
  Future<void> _setOriginToCurrentLocation() async {
    // Force fetch location if missing
    if (ref.read(locationProvider).currentLocation == null) { // Fix: Fetch if null
      await ref.read(locationProvider.notifier).getCurrentLocation();
    }

    final locationState = ref.read(locationProvider);
    final loc = locationState.currentLocation;
    
    if (loc != null) {
      Location originLoc = loc;
      // If address is missing, try to reverse geocode
      if (loc.address == null) {
        try {
          final repo = ref.read(transportRepositoryProvider);
          final address = await repo.reverseGeocode(loc);
          originLoc = Location(
             latitude: loc.latitude,
             longitude: loc.longitude,
             address: address,
          );
        } catch (e) {
          debugPrint('Error reverse geocoding: $e');
        }
      }
      if (mounted) {
        ref.read(transportProvider.notifier).setOrigin(originLoc);
      }
    }
  }

  void _syncFromProvider() {
    debugPrint('DEBUG: _syncFromProvider called');
    final ride = ref.read(transportProvider).currentRide;
    if (ride != null) {
      debugPrint('DEBUG: ride origin address: ${ride.origin?.address}');
      if (ride.origin?.address != null) {
        _originText = ride.origin!.address!;
      }
      // Update or clear destination
      if (ride.destination != null) {
        _destinationText = ride.destination!.address;
      } else {
        _destinationText = null; // Clear destination field
      }
      // Update or clear intermediate stops
      if (ride.intermediateStops.isNotEmpty) {
        _intermediateStops = ride.intermediateStops
            .map((stop) => _IntermediateStop(
                  address: stop.address,
                  location: stop.location,
                ))
            .toList();
      } else {
        _intermediateStops = []; // Clear intermediate stops
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Listen for GPS updates to auto-set origin if missing
    ref.listen(locationProvider, (prev, next) async {
      final loc = next.currentLocation;
      final ride = ref.read(transportProvider).currentRide;
      
      // If we got a location, origin is unset (or generic), update it
      if (loc != null && (ride?.origin == null || ride?.origin?.address == null)) {
         Location originLoc = loc;
         if (loc.address == null) {
            try {
               final repo = ref.read(transportRepositoryProvider);
               final address = await repo.reverseGeocode(loc);
               originLoc = Location(
                 latitude: loc.latitude,
                 longitude: loc.longitude,
                 address: address,
               );
            } catch (_) {}
         }
         ref.read(transportProvider.notifier).setOrigin(originLoc);
      }
    });

    // Listen for origin changes to autofill address
    ref.listen(transportProvider.select((s) => s.currentRide?.origin), (prev, next) {
      if (next?.address != null && 
          (prev?.address == null || _originText == 'Tu ubicación actual')) {
        setState(() {
          _originText = next!.address!;
        });
      }
    });

    // Listen for destination changes to sync field
    ref.listen(transportProvider.select((s) => s.currentRide?.destination), (prev, next) {
      debugPrint('SelectDestinationStep: Destination changed. prev: ${prev?.address}, next: ${next?.address}');
      setState(() {
        if (next != null) {
          _destinationText = next.address;
        } else {
          _destinationText = null; // Clear destination field when destination is cleared
          debugPrint('SelectDestinationStep: Destination field cleared');
        }
      });
    });

    final theme = Theme.of(context);
    final transportState = ref.watch(transportProvider);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min, // Prevents overflow at lower snap points
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Title
          Text(
            '¿A dónde vas?',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),

          // Timeline Location Card
          _TimelineLocationCard(
            originText: _originText,
            destinationText: _destinationText,
            intermediateStops: _intermediateStops,
            onOriginTap: () => _searchLocation(isOrigin: true),
            onOriginClear: _clearOrigin,
            onOriginConfirm: _openConfirmOrigin,
            onDestinationTap: () => _searchLocation(isOrigin: false),
            onDestinationClear: _destinationText != null ? _clearDestination : null,
            onAddStop: _canAddStop ? _addIntermediateStop : null,
            onStopTap: (index) => _editIntermediateStop(index),
            onStopClear: (index) => _removeIntermediateStop(index),
          ),
          const SizedBox(height: 24),

          // Saved addresses section
          // Saved addresses section
          Text(
            'Mis direcciones guardadas',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 14),
          // Saved addresses grid with loading state
          if (transportState.isLoadingSavedAddresses && transportState.savedAddresses.isEmpty)
            _SavedAddressesShimmer()
          else
            _SavedAddressesGrid(
              addresses: transportState.savedAddresses,
              onAddressSelected: (address) => _selectSavedAddress(address),
              onAddNew: _openAddSavedAddress,
            ),
          const SizedBox(height: 24),

          // Recent searches
          if (transportState.searchResults.isNotEmpty) ...[
            Text(
              'Búsquedas recientes',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            ...transportState.searchResults.take(3).map((place) {
              return _RecentSearchTile(
                place: place,
                onTap: () => _selectRecentPlace(place),
              );
            }),
          ],

          // Bottom padding to account for fixed footer
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  bool get _canAddStop => _intermediateStops.length < _maxIntermediateStops;

  Future<void> _searchLocation({required bool isOrigin, int? stopIndex}) async {
    final result = await showPlaceSearchSheet(
      context: context,
      title: isOrigin ? 'Punto de partida' : 
             (stopIndex != null ? 'Parada ${stopIndex + 1}' : 'Destino'),
      hint: 'Buscar dirección...',
    );

    if (result != null && mounted) {
      setState(() {
        if (isOrigin) {
          _originText = result.address;
          ref.read(transportProvider.notifier).setOrigin(result.location);
        } else if (stopIndex != null) {
          _intermediateStops[stopIndex] = _IntermediateStop(
            address: result.address,
            location: result.location,
          );
          _syncStopsToProvider();
        } else {
          _destinationText = result.address;
          ref.read(transportProvider.notifier).setDestination(result.location);
        }
      });
    }
  }

  void _clearOrigin() {
    setState(() {
      _originText = 'Tu ubicación actual';
    });
    // Reset to user's current location
    ref.read(transportProvider.notifier).useCurrentLocationAsOrigin();
  }

  void _clearDestination() {
    setState(() {
      _destinationText = null;
    });
    ref.read(transportProvider.notifier).clearDestination();
  }

  void _openConfirmOrigin() {
    widget.stepContext.goToStep(TransportStepIds.confirmOrigin);
  }

  void _addIntermediateStop() {
    if (!_canAddStop) return;
    
    setState(() {
      _intermediateStops.add(const _IntermediateStop());
    });
    
    // Open search for the new stop
    _editIntermediateStop(_intermediateStops.length - 1);
  }

  void _editIntermediateStop(int index) async {
    final result = await showPlaceSearchSheet(
      context: context,
      title: 'Parada ${index + 1}',
      hint: 'Buscar dirección...',
    );

    if (result != null && mounted) {
      setState(() {
        _intermediateStops[index] = _IntermediateStop(
          address: result.address,
          location: result.location,
        );
      });
      _syncStopsToProvider();
    }
  }

  void _removeIntermediateStop(int index) {
    setState(() {
      _intermediateStops.removeAt(index);
    });
    _syncStopsToProvider();
  }

  void _syncStopsToProvider() {
    final stops = _intermediateStops
        .where((s) => s.location != null)
        .map((s) => StopPoint(
              order: _intermediateStops.indexOf(s) + 1,
              location: s.location!,
              address: s.address ?? '',
              type: StopType.intermediate,
            ))
        .toList();
    
    ref.read(transportProvider.notifier).setIntermediateStops(stops);
  }

  void _selectSavedAddress(SavedAddress address) {
    // Validate location coordinates
    if (address.location.latitude == 0 && address.location.longitude == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error: La dirección guardada no tiene coordenadas válidas'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _destinationText = address.address;
    });

    debugPrint('Selecting saved address: ${address.name} (${address.location.latitude}, ${address.location.longitude})');
    
    // Create a new location with the address string explicitly set
    final locationWithAddress = Location(
      latitude: address.location.latitude,
      longitude: address.location.longitude,
      address: address.address,
    );
    
    // Set destination in provider
    ref.read(transportProvider.notifier).setDestination(locationWithAddress);
    
    // If we have an origin, we could trigger a preliminary route calculation or map update
    // But adhering to the manual flow (which works), we just ensure data is correct.
    
    // Force map to acknowledge the new destination by centering strictly if needed
    // However, the main map listener in TransportHomeScreen should handle markers.
  }

  void _selectRecentPlace(PlaceResult place) {
    // For now, show search with the place name pre-filled
    // In future, could store coordinates with recent searches
    _searchLocation(isOrigin: false);
  }

  void _openAddSavedAddress() {
    // Set flag to indicate we're picking a location to save
    ref.read(transportProvider.notifier).setPickingLocationToSave(true);
    widget.stepContext.goToStep(TransportStepIds.confirmOrigin);
  }
}

/// Local model for intermediate stops
class _IntermediateStop {
  final String? address;
  final Location? location;

  const _IntermediateStop({this.address, this.location});
}

/// Timeline-style location input card
class _TimelineLocationCard extends StatelessWidget {
  final String originText;
  final String? destinationText;
  final List<_IntermediateStop> intermediateStops;
  final VoidCallback onOriginTap;
  final VoidCallback onOriginClear;
  final VoidCallback onOriginConfirm;
  final VoidCallback onDestinationTap;
  final VoidCallback? onDestinationClear;
  final VoidCallback? onAddStop;
  final void Function(int) onStopTap;
  final void Function(int) onStopClear;

  const _TimelineLocationCard({
    required this.originText,
    this.destinationText,
    required this.intermediateStops,
    required this.onOriginTap,
    required this.onOriginClear,
    required this.onOriginConfirm,
    required this.onDestinationTap,
    this.onDestinationClear,
    this.onAddStop,
    required this.onStopTap,
    required this.onStopClear,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.outline.withAlpha(50)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(10),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Origin row
          _TimelineRow(
            type: _TimelineType.origin,
            text: originText,
            hint: 'Tu ubicación actual',
            onTap: onOriginTap,
            onClear: onOriginClear,
            trailing: IconButton(
              icon: const Icon(Icons.my_location_rounded, size: 20),
              onPressed: onOriginConfirm,
              tooltip: 'Confirmar en el mapa',
            ),
            showBottomLine: true,
          ),
          
          // Intermediate stops
          ...intermediateStops.asMap().entries.map((entry) {
            final index = entry.key;
            final stop = entry.value;
            return _TimelineRow(
              type: _TimelineType.intermediate,
              text: stop.address,
              hint: 'Ingresa parada ${index + 1}',
              onTap: () => onStopTap(index),
              onClear: () => onStopClear(index),
              showBottomLine: true,
            );
          }),
          
          // Destination row
          _TimelineRow(
            type: _TimelineType.destination,
            text: destinationText,
            hint: 'Ingresa dirección destino',
            onTap: onDestinationTap,
            onClear: onDestinationClear,
            trailing: onAddStop != null
                ? IconButton(
                    icon: Icon(
                      Icons.add_circle_rounded,
                      color: theme.colorScheme.primary,
                      size: 24,
                    ),
                    onPressed: onAddStop,
                    tooltip: 'Agregar parada',
                  )
                : null,
            showBottomLine: false,
          ),
        ],
      ),
    );
  }
}

enum _TimelineType { origin, intermediate, destination }

class _TimelineRow extends StatelessWidget {
  final _TimelineType type;
  final String? text;
  final String hint;
  final VoidCallback onTap;
  final VoidCallback? onClear;
  final Widget? trailing;
  final bool showBottomLine;

  const _TimelineRow({
    required this.type,
    this.text,
    required this.hint,
    required this.onTap,
    this.onClear,
    this.trailing,
    required this.showBottomLine,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasText = text != null && text!.isNotEmpty;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        child: Row(
          children: [
            // Timeline indicator
            SizedBox(
              width: 32,
              child: Column(
                children: [
                  _buildDot(theme),
                  if (showBottomLine)
                    Container(
                      width: 2,
                      height: 24,
                      color: theme.colorScheme.outline.withAlpha(80),
                    ),
                ],
              ),
            ),
            
            // Text content
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _getLabel(),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurface.withAlpha(100),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      hasText ? text! : hint,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: hasText
                            ? theme.colorScheme.onSurface
                            : theme.colorScheme.onSurface.withAlpha(100),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
            
            // Clear button
            if (hasText && onClear != null)
              IconButton(
                icon: Icon(
                  Icons.close_rounded,
                  size: 20,
                  color: theme.colorScheme.onSurface.withAlpha(150),
                ),
                onPressed: onClear,
              ),
            
            // Trailing widget
            if (trailing != null && (!hasText || onClear == null)) trailing!,
          ],
        ),
      ),
    );
  }

  Widget _buildDot(ThemeData theme) {
    switch (type) {
      case _TimelineType.origin:
        return Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: theme.colorScheme.primary,
            shape: BoxShape.circle,
          ),
        );
      case _TimelineType.intermediate:
        return Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: Colors.transparent,
            shape: BoxShape.circle,
            border: Border.all(
              color: theme.colorScheme.primary,
              width: 2,
            ),
          ),
        );
      case _TimelineType.destination:
        return Icon(
          Icons.location_on_rounded,
          size: 20,
          color: Colors.red.shade400,
        );
    }
  }

  String _getLabel() {
    switch (type) {
      case _TimelineType.origin:
        return 'Desde';
      case _TimelineType.intermediate:
        return 'Parada';
      case _TimelineType.destination:
        return 'Hasta';
    }
  }
}

/// Grid of saved addresses with add button
class _SavedAddressesGrid extends StatelessWidget {
  final List<SavedAddress> addresses;
  final void Function(SavedAddress) onAddressSelected;
  final VoidCallback onAddNew;

  const _SavedAddressesGrid({
    required this.addresses,
    required this.onAddressSelected,
    required this.onAddNew,
  });

  @override
  Widget build(BuildContext context) {
    // Max 7 addresses + 1 add button = 8 items max
    // Sort logic could go here if needed, e.g. Home first, then Work, then others
    final displayAddresses = addresses.take(7).toList();
    final itemCount = displayAddresses.length + 1;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisSpacing: 16,
        crossAxisSpacing: 4, // Tight spacing
        childAspectRatio: 0.70, // Height > Width for Icon + Text
      ),
      itemCount: itemCount,
      itemBuilder: (context, index) {
        if (index == 0) {
          return _AddAddressItem(onTap: onAddNew);
        }
        
        final address = displayAddresses[index - 1];
        return _SavedAddressItem(
          address: address,
          onTap: () => onAddressSelected(address),
        );
      },
    );
  }
}

class _AddAddressItem extends StatelessWidget {
  final VoidCallback onTap;

  const _AddAddressItem({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: onTap,
          child: Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: const Color(0xFFFFD700), // Yellow color matching design
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(20),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const Icon(
              Icons.add_rounded,
              color: Colors.white,
              size: 32,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Añadir',
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
            fontSize: 12,
          ),
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

class _SavedAddressItem extends StatelessWidget {
  final SavedAddress address;
  final VoidCallback onTap;

  const _SavedAddressItem({
    required this.address,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: onTap,
          child: Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: const Color(0xFFF5F5F5), // Light gray background
              shape: BoxShape.circle,
            ),
            padding: const EdgeInsets.all(12),
            child: Icon(
              address.type.icon,
              color: Colors.black87,
              size: 24,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          address.name,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
            fontSize: 12,
          ),
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

/// Recent search tile
class _RecentSearchTile extends StatelessWidget {
  final PlaceResult place;
  final VoidCallback onTap;

  const _RecentSearchTile({
    required this.place,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListTile(
      onTap: onTap,
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: theme.colorScheme.outline.withAlpha(20),
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.history_rounded,
          size: 20,
          color: theme.colorScheme.onSurface.withAlpha(150),
        ),
      ),
      title: Text(
        place.primaryText,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        place.secondaryText,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: theme.colorScheme.onSurface.withAlpha(100),
        ),
      ),
      contentPadding: EdgeInsets.zero,
    );
  }
}

/// Shimmer loading placeholder for saved addresses
class _SavedAddressesShimmer extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Row(
      children: [
        _ShimmerCard(theme: theme),
        const SizedBox(width: 12),
        _ShimmerCard(theme: theme),
        const SizedBox(width: 12),
        _ShimmerCard(theme: theme, isSmall: true),
      ],
    );
  }
}

class _ShimmerCard extends StatefulWidget {
  final ThemeData theme;
  final bool isSmall;

  const _ShimmerCard({
    required this.theme,
    this.isSmall = false,
  });

  @override
  State<_ShimmerCard> createState() => _ShimmerCardState();
}

class _ShimmerCardState extends State<_ShimmerCard> 
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat();
    _animation = Tween<double>(begin: 0.3, end: 0.6).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Container(
          width: widget.isSmall ? 50 : 100,
          height: widget.isSmall ? 70 : 90,
          padding: widget.isSmall ? null : const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: widget.theme.colorScheme.outline.withAlpha(
              (_animation.value * 100).toInt(),
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: widget.isSmall
              ? null
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: widget.theme.colorScheme.outline.withAlpha(60),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: 60,
                      height: 12,
                      decoration: BoxDecoration(
                        color: widget.theme.colorScheme.outline.withAlpha(60),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ],
                ),
        );
      },
    );
  }
}

extension on SavedAddressType {
  IconData get icon {
    switch (this) {
      case SavedAddressType.home: return Icons.home_rounded;
      case SavedAddressType.work: return Icons.work_rounded;
      case SavedAddressType.school: return Icons.school_rounded;
      case SavedAddressType.university: return Icons.school_outlined;
      case SavedAddressType.gym: return Icons.fitness_center_rounded;
      case SavedAddressType.club: return Icons.nightlife_rounded;
      case SavedAddressType.supermarket: return Icons.shopping_cart_rounded;
      case SavedAddressType.vet: return Icons.pets_rounded;
      case SavedAddressType.park: return Icons.park_rounded;
      case SavedAddressType.restaurant: return Icons.restaurant_rounded;
      case SavedAddressType.pharmacy: return Icons.local_pharmacy_rounded;
      case SavedAddressType.hospital: return Icons.local_hospital_rounded;
      case SavedAddressType.other: return Icons.place_rounded;
    }
  }
}
