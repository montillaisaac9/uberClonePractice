/// Trip Active Step (Consolidated)
///
/// Consolidated step that handles multiple trip states:
/// - started: Trip just started
/// - inTransit: Currently traveling
/// - atStop: Stopped at intermediate waypoint (multi-stop)
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/components/multi_step_sheet/models/flow_step.dart';
import '../providers/transport_provider.dart';
import '../../domain/entities/ride.dart';

/// Consolidated step for active trip states
class TripActiveStep extends ConsumerStatefulWidget {
  final StepContext stepContext;

  const TripActiveStep({super.key, required this.stepContext});

  @override
  ConsumerState<TripActiveStep> createState() => _TripActiveStepState();
}

class _TripActiveStepState extends ConsumerState<TripActiveStep> {
  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final transportState = ref.watch(transportProvider);
    final status = transportState.status;
    final ride = transportState.currentRide;

    return Stack(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // Status header
              _TripStatusHeader(status: status),
              const SizedBox(height: 16),

              // Progress section
              _TripProgress(
                remainingDistance: ride?.distanceKm ?? 5.2,
                remainingTime: ride?.durationMinutes ?? 15,
                progress: _getProgress(status),
              ),
              const SizedBox(height: 16),

              // Status-specific content
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: _buildStatusContent(status, ride),
                ),
              ),
            ],
          ),
        ),

        // SOS Button (always visible)
        Positioned(
          right: 16,
          bottom: 80,
          child: _SosButton(onPressed: _showSosDialog),
        ),
      ],
    );
  }

  Widget _buildStatusContent(RideStatus status, Ride? ride) {
    switch (status) {
      case RideStatus.tripStarted:
        return _TripStartedContent();
      case RideStatus.inTransit:
        return _InTransitContent(
          destination: ride?.destination?.address ?? 'Destino',
        );
      case RideStatus.atStop:
        return _AtStopContent(
          stopIndex: ride?.currentStopIndex ?? 1,
          stopAddress: ride?.currentStop?.address ?? 'Parada',
        );
      default:
        return const SizedBox();
    }
  }

  double _getProgress(RideStatus status) {
    switch (status) {
      case RideStatus.tripStarted:
        return 0.1;
      case RideStatus.inTransit:
        return 0.5;
      case RideStatus.atStop:
        return 0.7;
      default:
        return 0.0;
    }
  }

  void _showSosDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.emergency_rounded, color: Colors.red, size: 48),
        title: const Text('¿Estás en peligro?'),
        content: const Text(
          'Al confirmar, enviaremos una alerta de emergencia con tu ubicación actual. '
          'Nuestro equipo de seguridad se pondrá en contacto contigo.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _triggerSos();
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Enviar SOS'),
          ),
        ],
      ),
    );
  }

  void _triggerSos() {
    // TODO: Implement SOS trigger via API
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Row(
          children: [
            Icon(Icons.check_circle_rounded, color: Colors.white),
            SizedBox(width: 8),
            Expanded(child: Text('Alerta enviada. Ayuda en camino.')),
          ],
        ),
        backgroundColor: Colors.red,
        duration: Duration(seconds: 5),
      ),
    );
  }
}

/// Trip status header
class _TripStatusHeader extends StatelessWidget {
  final RideStatus status;

  const _TripStatusHeader({required this.status});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (title, subtitle) = _getHeaderText();

    return Column(
      children: [
        Text(
          title,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurface.withAlpha(150),
          ),
        ),
      ],
    );
  }

  (String, String) _getHeaderText() {
    switch (status) {
      case RideStatus.tripStarted:
        return ('¡Viaje iniciado!', 'Disfruta tu viaje');
      case RideStatus.inTransit:
        return ('En camino', 'Llegando a tu destino');
      case RideStatus.atStop:
        return ('En parada', 'Esperando...');
      default:
        return ('', '');
    }
  }
}

/// Trip progress display
class _TripProgress extends StatelessWidget {
  final double remainingDistance;
  final int remainingTime;
  final double progress;

  const _TripProgress({
    required this.remainingDistance,
    required this.remainingTime,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withAlpha(10),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: theme.colorScheme.primary.withAlpha(30),
              color: theme.colorScheme.primary,
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 16),

          // Stats row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _ProgressStat(
                icon: Icons.straighten_rounded,
                value: '${remainingDistance.toStringAsFixed(1)} km',
                label: 'Distancia',
              ),
              Container(
                width: 1,
                height: 40,
                color: theme.colorScheme.outline.withAlpha(50),
              ),
              _ProgressStat(
                icon: Icons.access_time_rounded,
                value: '$remainingTime min',
                label: 'Tiempo restante',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Single progress stat
class _ProgressStat extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _ProgressStat({
    required this.icon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      children: [
        Row(
          children: [
            Icon(icon, size: 18, color: theme.colorScheme.primary),
            const SizedBox(width: 4),
            Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: theme.colorScheme.onSurface.withAlpha(100),
          ),
        ),
      ],
    );
  }
}

/// Trip started content
class _TripStartedContent extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.green.withAlpha(20),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.directions_car_rounded,
              size: 48,
              color: Colors.green,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Tu viaje ha comenzado',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Siéntate y relájate',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withAlpha(150),
            ),
          ),
        ],
      ),
    );
  }
}

/// In transit content
class _InTransitContent extends StatelessWidget {
  final String destination;

  const _InTransitContent({required this.destination});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: theme.colorScheme.outline.withAlpha(30)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.red.withAlpha(20),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.location_on_rounded, color: Colors.red),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Destino',
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.colorScheme.onSurface.withAlpha(100),
                      ),
                    ),
                    Text(
                      destination,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// At stop content (for multi-stop rides)
class _AtStopContent extends StatelessWidget {
  final int stopIndex;
  final String stopAddress;

  const _AtStopContent({required this.stopIndex, required this.stopAddress});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.orange.withAlpha(20),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.orange.withAlpha(50)),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.orange,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    '$stopIndex',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'En parada',
                      style: TextStyle(
                        color: Colors.orange,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      stopAddress,
                      style: theme.textTheme.bodyMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              // Wait timer
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.orange,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.timer_rounded, size: 16, color: Colors.white),
                    SizedBox(width: 4),
                    Text(
                      '2:30',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// SOS floating button
class _SosButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _SosButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton(
      onPressed: onPressed,
      backgroundColor: Colors.red,
      heroTag: 'sos_button',
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.emergency_rounded, color: Colors.white),
          Text(
            'SOS',
            style: TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
