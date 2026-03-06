/// Transport Flow Configuration
/// 
/// Defines all steps for the transport ride booking flow.
/// Each step is configured with its snap points, drag behavior,
/// and content builder.
library;

import 'package:flutter/material.dart';

import '../../../../shared/components/multi_step_sheet/models/flow_step.dart';
import '../steps/select_destination_step.dart';
import '../steps/confirm_origin_step.dart';
import '../steps/select_vehicle_step.dart';
import '../steps/payment_methods_step.dart';
import '../steps/payment_detail_step.dart';
import '../steps/searching_driver_step.dart';
import '../steps/driver_matched_step.dart';
import '../steps/trip_active_step.dart';
import '../steps/arrived_destination_step.dart';
import '../steps/rating_step.dart';
import '../steps/add_stops_step.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/transport_provider.dart';
import '../../domain/entities/entities.dart';

/// Step IDs for the transport flow
abstract class TransportStepIds {
  static const String selectDestination = 'select-destination';
  static const String addStops = 'add-stops';
  static const String confirmOrigin = 'confirm-origin';
  static const String selectVehicle = 'select-vehicle';
  static const String paymentMethods = 'payment-methods';
  static const String paymentDetail = 'payment-detail';
  static const String searchingDriver = 'searching-driver';
  static const String driverMatched = 'driver-matched';
  static const String tripActive = 'trip-active';
  static const String arrivedDestination = 'arrived-destination';
  static const String rating = 'rating';
}

/// Configuration for the transport ride booking flow
abstract class TransportFlowConfig {
  /// All steps in the transport flow
  static List<FlowStep> get steps => [
    // Step 1: Select Destination
    FlowStep(
      id: TransportStepIds.selectDestination,
      title: 'Seleccionar Destino',
      isBottomSheet: true,
      snapPoints: const [0.60, 0.85],
      initialSnapIndex: 0,
      isDraggable: true,
      canPanDownToClose: true,
      hasScrollableContent: true,
      canGoBack: false, // First step
      fixedFooter: _buildSelectDestinationFooter,
      builder: (context) => SelectDestinationStep(stepContext: context),
    ),

    // Step 2: Add Stops (optional)
    FlowStep(
      id: TransportStepIds.addStops,
      title: 'Agregar Paradas',
      isBottomSheet: true,
      snapPoints: const [0.40, 0.70],
      initialSnapIndex: 0,
      isDraggable: true,
      canPanDownToClose: true,
      hasScrollableContent: true,
      builder: (context) => AddStopsStep(stepContext: context),
    ),

    // Step 3: Confirm Origin (Overlay mode)
    FlowStep(
      id: TransportStepIds.confirmOrigin,
      title: 'Confirmar Origen',
      isBottomSheet: false, // Overlay mode!
      snapPoints: const [1.0],
      isDraggable: false,
      canPanDownToClose: false,
      builder: (context) => ConfirmOriginStep(stepContext: context),
    ),

    // Step 4: Select Vehicle
    FlowStep(
      id: TransportStepIds.selectVehicle,
      title: 'Seleccionar Vehículo',
      isBottomSheet: true,
      snapPoints: const [0.35, 0.60],
      initialSnapIndex: 1,
      isDraggable: true,
      canPanDownToClose: true,
      hasScrollableContent: true,
      fixedHeader: _buildVehicleTabsHeader,
      fixedFooter: _buildContinueFooter,
      builder: (context) => SelectVehicleStep(stepContext: context),
    ),

    // Step 5: Payment Methods
    FlowStep(
      id: TransportStepIds.paymentMethods,
      title: 'Método de Pago',
      isBottomSheet: true,
      snapPoints: const [0.50, 0.70],
      initialSnapIndex: 0,
      isDraggable: true,
      canPanDownToClose: true,
      hasScrollableContent: true,
      builder: (context) => PaymentMethodsStep(stepContext: context),
    ),

    // Step 6: Payment Detail
    FlowStep(
      id: TransportStepIds.paymentDetail,
      title: 'Detalle de Pago',
      isBottomSheet: true,
      snapPoints: const [0.40, 0.60],
      initialSnapIndex: 0,
      isDraggable: true,
      canPanDownToClose: true,
      hasScrollableContent: false,
      builder: (context) => PaymentDetailStep(stepContext: context),
    ),

    // Step 7: Searching Driver (Fixed, no movement)
    FlowStep(
      id: TransportStepIds.searchingDriver,
      title: 'Buscando Conductor',
      isBottomSheet: true,
      snapPoints: const [0.35], // Single snap point = fixed
      initialSnapIndex: 0,
      isDraggable: false, // Cannot be dragged
      canPanDownToClose: false, // Cannot be dismissed
      hasScrollableContent: false,
      builder: (context) => SearchingDriverStep(stepContext: context),
    ),

    // Step 8: Driver Matched (consolidated: assigned/coming/arrived)
    FlowStep(
      id: TransportStepIds.driverMatched,
      title: 'Conductor Asignado',
      isBottomSheet: true,
      snapPoints: const [0.35, 0.50],
      initialSnapIndex: 0,
      isDraggable: true,
      canPanDownToClose: false, // Cannot be dismissed during active ride
      hasScrollableContent: false,
      builder: (context) => DriverMatchedStep(stepContext: context),
    ),

    // Step 9: Trip Active (consolidated: started/inTransit/atStop)
    FlowStep(
      id: TransportStepIds.tripActive,
      title: 'Viaje Activo',
      isBottomSheet: true,
      snapPoints: const [0.25, 0.40],
      initialSnapIndex: 0,
      isDraggable: true,
      canPanDownToClose: false,
      hasScrollableContent: false,
      builder: (context) => TripActiveStep(stepContext: context),
    ),

    // Step 10: Arrived at Destination
    FlowStep(
      id: TransportStepIds.arrivedDestination,
      title: 'Llegaste',
      isBottomSheet: true,
      snapPoints: const [0.40, 0.55],
      initialSnapIndex: 0,
      isDraggable: true,
      canPanDownToClose: false,
      hasScrollableContent: false,
      builder: (context) => ArrivedDestinationStep(stepContext: context),
    ),

    // Step 11: Rating (Fixed, must complete)
    FlowStep(
      id: TransportStepIds.rating,
      title: 'Calificar',
      isBottomSheet: true,
      snapPoints: const [0.50], // Fixed position
      initialSnapIndex: 0,
      isDraggable: false, // Cannot be moved
      canPanDownToClose: false, // Must rate to close
      canGoBack: false, // Cannot go back
      hasScrollableContent: false,
      builder: (context) => RatingStep(stepContext: context),
    ),
  ];

  /// Build vehicle type tabs header
  static Widget _buildVehicleTabsHeader(StepContext stepContext) {
    return const SelectVehicleHeader();
  }

  /// Build continue button footer for Select Vehicle
  static Widget _buildContinueFooter(StepContext stepContext) {
    return const SelectVehicleFooter();
  }

  /// Build continue button footer for Select Destination
  static Widget _buildSelectDestinationFooter(StepContext stepContext) {
    return const SelectDestinationFooter();
  }
}

/// Vehicle type tabs widget (Cars/Motos)
class SelectVehicleHeader extends ConsumerWidget {
  const SelectVehicleHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final selectedCategory = ref.watch(transportProvider).selectedVehicleCategory;
    
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      color: theme.colorScheme.surface,
      child: Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.outline.withAlpha(20),
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.all(4),
        child: Row(
          children: [
            Expanded(
              child: _TabButton(
                label: 'Carros',
                icon: Icons.directions_car_rounded,
                isSelected: selectedCategory == 'car',
                onTap: () => ref.read(transportProvider.notifier).setSelectedVehicleCategory('car'),
              ),
            ),
            Expanded(
              child: _TabButton(
                label: 'Motos',
                icon: Icons.two_wheeler_rounded,
                isSelected: selectedCategory == 'moto',
                onTap: () => ref.read(transportProvider.notifier).setSelectedVehicleCategory('moto'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Continue button and promo footer for Select Vehicle step
class SelectVehicleFooter extends ConsumerStatefulWidget {
  const SelectVehicleFooter({super.key});

  @override
  ConsumerState<SelectVehicleFooter> createState() => _SelectVehicleFooterState();
}

class _SelectVehicleFooterState extends ConsumerState<SelectVehicleFooter> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final transportState = ref.watch(transportProvider);
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(30),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: transportState.currentRide?.selectedVehicleType != null
              ? () {
                  debugPrint('TransportFlow: Continue button pressed in SelectVehicleFooter');
                  ref.read(transportProvider.notifier).updateStatus(RideStatus.selectingPayment);
                } 
              : null,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              backgroundColor: const Color(0xFFFFD700),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'Continuar',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ),
    );
  }
}


/// Tab button for vehicle type selection
class _TabButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _TabButton({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? theme.colorScheme.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 20,
              color: isSelected
                  ? theme.colorScheme.onPrimary
                  : theme.colorScheme.onSurface,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: isSelected
                    ? theme.colorScheme.onPrimary
                    : theme.colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Continue button footer for Select Destination step
class SelectDestinationFooter extends ConsumerWidget {
  const SelectDestinationFooter({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final transportState = ref.watch(transportProvider);
    
    // Enable button only when destination is set and origin is valid
    final hasDestination = transportState.currentRide?.destination != null;
    final hasOrigin = transportState.currentRide?.origin != null;
    final isEnabled = hasDestination && hasOrigin;
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(30),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: isEnabled
              ? () {
                  debugPrint('TransportFlow: Continue button pressed in SelectDestinationFooter');
                  ref.read(transportProvider.notifier).updateStatus(RideStatus.confirmingOrigin);
                } 
              : null,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              backgroundColor: const Color(0xFFFFD700),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'Continuar',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
