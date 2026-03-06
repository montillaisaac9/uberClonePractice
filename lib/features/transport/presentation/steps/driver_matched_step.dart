import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/components/multi_step_sheet/models/flow_step.dart';
import '../providers/transport_provider.dart';
import '../../domain/entities/ride.dart';
import '../../domain/entities/driver.dart';
import '../widgets/premium_animations.dart';

/// Consolidated step for driver matched states
class DriverMatchedStep extends ConsumerStatefulWidget {
  final StepContext stepContext;

  const DriverMatchedStep({
    super.key,
    required this.stepContext,
  });

  @override
  ConsumerState<DriverMatchedStep> createState() => _DriverMatchedStepState();
}

class _DriverMatchedStepState extends ConsumerState<DriverMatchedStep> {
  @override
  Widget build(BuildContext context) {
    final transportState = ref.watch(transportProvider);
    final status = transportState.status;
    final driver = transportState.currentRide?.driver;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Dynamic header based on status
          _StatusHeader(status: status),
          const SizedBox(height: 24),

          // Driver info card
          _DriverInfoCard(
            driver: driver ?? _mockDriver,
            eta: _getEta(status),
          ),
          const SizedBox(height: 24),

          // Status-specific content
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 500),
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: animation.drive(
                    Tween(begin: const Offset(0, 0.1), end: Offset.zero)
                        .chain(CurveTween(curve: Curves.easeOutCubic)),
                  ),
                  child: child,
                ),
              ),
              child: _buildStatusContent(status),
            ),
          ),

          // Action buttons
          _ActionButtons(
            status: status,
            onCall: _callDriver,
            onMessage: _messageDriver,
            onCancel: _showCancelDialog,
          ),
        ],
      ),
    );
  }

  Widget _buildStatusContent(RideStatus status) {
    switch (status) {
      case RideStatus.driverAssigned:
        return _AssignedContent(key: const ValueKey('assigned'));
      case RideStatus.driverComing:
        return _ComingContent(key: const ValueKey('coming'));
      case RideStatus.driverArrived:
        return _ArrivedContent(key: const ValueKey('arrived'));
      default:
        return const SizedBox();
    }
  }

  int _getEta(RideStatus status) {
    switch (status) {
      case RideStatus.driverAssigned:
        return 5;
      case RideStatus.driverComing:
        return 3;
      case RideStatus.driverArrived:
        return 0;
      default:
        return 0;
    }
  }

  void _callDriver() {
    // TODO: Implement call driver
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Llamando al conductor...')),
    );
  }

  void _messageDriver() {
    // TODO: Implement message driver
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Abriendo chat...')),
    );
  }

  void _showCancelDialog() {
    final status = ref.read(transportProvider).status;
    final canRefund = status == RideStatus.driverAssigned;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Cancelar viaje?'),
        content: Text(
          canRefund
              ? 'El viaje será cancelado sin cargo.'
              : 'Si cancelas ahora, se aplicará un cargo por cancelación.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Mantener viaje'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              widget.stepContext.cancelFlow();
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Cancelar viaje'),
          ),
        ],
      ),
    );
  }
}

/// Dynamic status header
class _StatusHeader extends StatelessWidget {
  final RideStatus status;

  const _StatusHeader({required this.status});

  @override
  Widget build(BuildContext context) {
    final (title, icon, color) = _getHeaderInfo();

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: Container(
        key: ValueKey(status),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: color.withAlpha(20),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  (String, IconData, Color) _getHeaderInfo() {
    switch (status) {
      case RideStatus.driverAssigned:
        return ('¡Conductor asignado!', Icons.person_pin_circle_rounded, Colors.green);
      case RideStatus.driverComing:
        return ('En camino...', Icons.directions_car_rounded, Colors.blue);
      case RideStatus.driverArrived:
        return ('¡Tu conductor llegó!', Icons.check_circle_rounded, Colors.green);
      default:
        return ('', Icons.car_rental, Colors.grey);
    }
  }
}

/// Driver info card
class _DriverInfoCard extends StatelessWidget {
  final Driver driver;
  final int eta;

  const _DriverInfoCard({
    required this.driver,
    required this.eta,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.outline.withAlpha(30)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(10),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Driver photo/avatar
          Stack(
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: theme.colorScheme.primary.withAlpha(20),
                child: driver.photoUrl != null
                    ? ClipOval(
                        child: Image.network(
                          driver.photoUrl!,
                          width: 60,
                          height: 60,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Icon(
                            Icons.person_rounded,
                            size: 32,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      )
                    : Icon(
                        Icons.person_rounded,
                        size: 32,
                        color: theme.colorScheme.primary,
                      ),
              ),
              // Rating badge
              Positioned(
                bottom: -4,
                right: -4,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: theme.colorScheme.outline.withAlpha(30)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.star_rounded, size: 12, color: Colors.amber),
                      const SizedBox(width: 2),
                      Text(
                        driver.rating.toStringAsFixed(1),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 16),

          // Driver info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  driver.name,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${driver.vehicleModel} • ${driver.plateNumber}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withAlpha(150),
                  ),
                ),
                if (eta > 0) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Llega en $eta min',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Vehicle icon
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withAlpha(20),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.directions_car_rounded,
              color: theme.colorScheme.primary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Content for assigned state
class _AssignedContent extends StatelessWidget {
  const _AssignedContent({super.key});
  
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withAlpha(10),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            Icons.info_outline_rounded,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Tu conductor está preparándose para ir a recogerte.',
              style: TextStyle(
                color: theme.colorScheme.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Content for coming state
class _ComingContent extends StatelessWidget {
  const _ComingContent({super.key});
  
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      children: [
        // Progress bar
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: 0.6,
            backgroundColor: theme.colorScheme.primary.withAlpha(30),
            color: theme.colorScheme.primary,
            minHeight: 8,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Tu conductor viene en camino',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurface.withAlpha(150),
          ),
        ),
      ],
    );
  }
}

/// Content for arrived state
class _ArrivedContent extends StatelessWidget {
  const _ArrivedContent({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        PremiumPulse(
          size: 80,
          color: Colors.green,
          child: const Icon(
            Icons.check_rounded,
            color: Colors.white,
            size: 40,
          ),
        ),
        const SizedBox(height: 24),
        const Text(
          '¡Tu conductor ha llegado!',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.green,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'El conductor te espera en el punto de encuentro.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            color: Colors.green.shade700,
          ),
        ),
      ],
    );
  }
}

/// Action buttons row
class _ActionButtons extends StatelessWidget {
  final RideStatus status;
  final VoidCallback onCall;
  final VoidCallback onMessage;
  final VoidCallback onCancel;

  const _ActionButtons({
    required this.status,
    required this.onCall,
    required this.onMessage,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        // Call button
        Expanded(
          child: OutlinedButton.icon(
            onPressed: onCall,
            icon: const Icon(Icons.call_rounded),
            label: const Text('Llamar'),
          ),
        ),
        const SizedBox(width: 12),
        // Message button
        Expanded(
          child: OutlinedButton.icon(
            onPressed: onMessage,
            icon: const Icon(Icons.chat_rounded),
            label: const Text('Mensaje'),
          ),
        ),
        const SizedBox(width: 12),
        // Cancel button
        IconButton(
          onPressed: onCancel,
          icon: Icon(
            Icons.close_rounded,
            color: theme.colorScheme.error,
          ),
          style: IconButton.styleFrom(
            backgroundColor: theme.colorScheme.error.withAlpha(20),
          ),
        ),
      ],
    );
  }
}

/// Mock driver for testing
const _mockDriver = Driver.simple(
  id: '1',
  name: 'Carlos Martínez',
  rating: 4.8,
  vehicleModel: 'Toyota Corolla',
  plateNumber: 'ABC-123',
  vehicleColor: 'Blanco',
);
