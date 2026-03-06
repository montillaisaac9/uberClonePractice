/// Select Vehicle Step
/// 
/// Step for selecting vehicle type and tier in the transport flow.
/// Shows available vehicle options with pricing in a vertical list.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../../../shared/components/multi_step_sheet/models/flow_step.dart';
import '../providers/transport_provider.dart';
import '../../domain/entities/vehicle_type.dart';

/// Step for selecting vehicle type and tier
class SelectVehicleStep extends ConsumerStatefulWidget {
  final StepContext stepContext;

  const SelectVehicleStep({
    super.key,
    required this.stepContext,
  });

  @override
  ConsumerState<SelectVehicleStep> createState() => _SelectVehicleStepState();
}

class _SelectVehicleStepState extends ConsumerState<SelectVehicleStep> {
  int _selectedVehicleIndex = 0;
  bool _hasAttemptedLoad = false; // Prevent infinite loop

  @override
  void initState() {
    super.initState();
    _autoSelectFirstVehicle();
  }

  void _autoSelectFirstVehicle() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final state = ref.read(transportProvider);
      final filteredVehicles = state.vehicleTypes.where(
        (v) => v.category == state.selectedVehicleCategory
      ).toList();
      
      if (filteredVehicles.isNotEmpty) {
        setState(() => _selectedVehicleIndex = 0);
        ref.read(transportProvider.notifier).setVehicleType(filteredVehicles[0]);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final transportState = ref.watch(transportProvider);
    
    // Try to load vehicle types if empty and not loading (only once)
    if (transportState.vehicleTypes.isEmpty && 
        !transportState.isLoadingVehicleTypes && 
        !_hasAttemptedLoad) {
      _hasAttemptedLoad = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          debugPrint('[SelectVehicleStep] Vehicle types empty, attempting to load...');
          ref.read(transportProvider.notifier).loadVehicleTypes();
        }
      });
    }
    
    // Reset flag if vehicle types are loaded successfully or if there's an error
    // This allows retry from the error UI
    if (transportState.vehicleTypes.isNotEmpty || 
        (transportState.error != null && !transportState.isLoadingVehicleTypes)) {
      _hasAttemptedLoad = false;
    }
    
    // Listen for category changes to reset selection
    ref.listen(transportProvider.select((s) => s.selectedVehicleCategory), (prev, next) {
      if (prev != next) {
        _autoSelectFirstVehicle();
      }
    });

    // Filter by selected category - NO usar mocks, solo datos del backend
    final vehicleTypes = transportState.vehicleTypes.where(
      (v) => v.category == transportState.selectedVehicleCategory
    ).toList();

    if (transportState.isLoadingVehicleTypes) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Cargando vehículos disponibles...'),
            ],
          ),
        ),
      );
    }

    // Show error if there's an error loading vehicle types
    if (transportState.error != null && transportState.vehicleTypes.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, size: 48, color: Theme.of(context).colorScheme.error),
              const SizedBox(height: 16),
              Text(
                'Error al cargar vehículos',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                transportState.error!,
                style: Theme.of(context).textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () {
                  _hasAttemptedLoad = false; // Reset flag to allow retry
                  ref.read(transportProvider.notifier).loadVehicleTypes();
                },
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }

    if (vehicleTypes.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.directions_car_outlined, size: 48, color: Theme.of(context).colorScheme.onSurface.withAlpha(100)),
              const SizedBox(height: 16),
              Text(
                'No hay vehículos disponibles en esta categoría',
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              if (transportState.vehicleTypes.isEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  'Asegúrate de tener conexión a internet',
                  style: Theme.of(context).textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () {
                    _hasAttemptedLoad = false; // Reset flag to allow reload
                    ref.read(transportProvider.notifier).loadVehicleTypes();
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text('Recargar'),
                ),
              ],
            ],
          ),
        ),
      );
    }

    // Ensure selection is within bounds
    if (_selectedVehicleIndex >= vehicleTypes.length) {
      _selectedVehicleIndex = 0;
    }

    return ListView.builder(
      shrinkWrap: true,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      physics: const ClampingScrollPhysics(),
      itemCount: vehicleTypes.length,
      itemBuilder: (context, index) {
        final vehicle = vehicleTypes[index];
        return _VehicleOptionCard(
          vehicle: vehicle,
          isSelected: _selectedVehicleIndex == index,
          onTap: () {
            setState(() => _selectedVehicleIndex = index);
            ref.read(transportProvider.notifier).setVehicleType(vehicle);
          },
        );
      },
    );
  }
}

/// Vehicle option card - vertical list item
class _VehicleOptionCard extends ConsumerWidget {
  final VehicleType vehicle;
  final bool isSelected;
  final VoidCallback onTap;

  const _VehicleOptionCard({
    required this.vehicle,
    required this.isSelected,
    required this.onTap,
  });

  /// Build vehicle icon - shows image if available, otherwise generic icon
  /// No loader shown if image is already cached or if no image URL
  Widget _buildVehicleIcon(VehicleType vehicle, ThemeData theme) {
    // If no image URL, show generic icon immediately (no loader)
    if (vehicle.iconUrl == null || vehicle.iconUrl!.isEmpty) {
      return Icon(
        vehicle.category == 'car'
            ? Icons.directions_car_rounded
            : Icons.two_wheeler_rounded,
        size: 28,
        color: theme.colorScheme.primary,
      );
    }

    // Show cached image with minimal placeholder (only if not cached)
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: CachedNetworkImage(
        imageUrl: vehicle.iconUrl!,
        width: 50,
        height: 50,
        fit: BoxFit.cover,
        // Use fadeInDuration: 0 to prevent flicker when cached
        fadeInDuration: const Duration(milliseconds: 0),
        // Minimal placeholder - only shows if image is not in cache
        placeholder: (context, url) => Icon(
          vehicle.category == 'car'
              ? Icons.directions_car_rounded
              : Icons.two_wheeler_rounded,
          size: 28,
          color: theme.colorScheme.primary,
        ),
        // Show generic icon if image fails to load
        errorWidget: (context, url, error) => Icon(
          vehicle.category == 'car'
              ? Icons.directions_car_rounded
              : Icons.two_wheeler_rounded,
          size: 28,
          color: theme.colorScheme.primary,
        ),
        // Cache configuration
        memCacheWidth: 100, // Optimize memory usage
        memCacheHeight: 100,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final transportState = ref.watch(transportProvider);
    
    // Calculate total fare based on route distance
    double totalFare = vehicle.basePrice; // Default to base price
    final distanceKm = transportState.currentRide?.distanceKm;
    final durationMinutes = transportState.currentRide?.durationMinutes;
    
    if (distanceKm != null && durationMinutes != null) {
      // Calculate total fare: base + distance + time
      totalFare = vehicle.calculateFare(distanceKm, durationMinutes);
    } else if (distanceKm != null) {
      // Fallback: calculate using only distance (like yavoyapp's calculateTierFare)
      totalFare = vehicle.basePrice + (distanceKm * vehicle.pricePerKm);
      // Ensure minimum fare
      if (totalFare < vehicle.basePrice) {
        totalFare = vehicle.basePrice;
      }
    }

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected
              ? theme.colorScheme.primary.withAlpha(15)
              : theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? theme.colorScheme.primary
                : theme.colorScheme.outline.withAlpha(30),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            // Vehicle icon - Show tier image if available, otherwise show generic icon
            // Using CachedNetworkImage to prevent reloading when switching categories
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withAlpha(20),
                borderRadius: BorderRadius.circular(10),
              ),
              child: _buildVehicleIcon(vehicle, theme),
            ),
            const SizedBox(width: 12),

            // Vehicle info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          vehicle.name,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (vehicle.tier == 'premium') ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.amber.withAlpha(30),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            'Premium',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w600,
                              color: Colors.amber.shade700,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${vehicle.capacity} pasajeros • ${vehicle.eta} min',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withAlpha(150),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),

            // Price - Show total calculated fare
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '\$${totalFare.toStringAsFixed(2)}',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (distanceKm != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Base: \$${vehicle.basePrice.toStringAsFixed(2)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withAlpha(120),
                      fontSize: 10,
                    ),
                  ),
                ],
              ],
            ),

            // Selection indicator
            if (isSelected) ...[
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.check_rounded,
                  size: 14,
                  color: theme.colorScheme.onPrimary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// Mock vehicle types removed - now using only backend data
// If vehicle types are not available, the UI will show an error message
// and allow the user to retry loading from the backend
