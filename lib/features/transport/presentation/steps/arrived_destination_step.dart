/// Arrived Destination Step
/// 
/// Step shown when the ride has reached the destination.
/// Shows final fare breakdown and prepares for rating.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/components/multi_step_sheet/models/flow_step.dart';
import '../providers/transport_provider.dart';
import '../widgets/premium_animations.dart';
import '../config/transport_flow_config.dart';

/// Step shown when arriving at destination
class ArrivedDestinationStep extends ConsumerWidget {
  final StepContext stepContext;

  const ArrivedDestinationStep({
    super.key,
    required this.stepContext,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final transportState = ref.watch(transportProvider);
    final ride = transportState.currentRide;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Success animation/icon
          PremiumPulse(
            size: 100,
            color: Colors.green,
            child: const Icon(
              Icons.check_circle_rounded,
              size: 64,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 24),

          // Success message
          Text(
            '¡Llegaste a tu destino!',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Gracias por viajar con YaVoy',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withAlpha(150),
            ),
          ),
          const SizedBox(height: 32),

          // Final fare display
          Container(
            padding: const EdgeInsets.all(20),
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
            child: Column(
              children: [
                Text(
                  'Total pagado',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withAlpha(150),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '\$${(ride?.finalFare ?? 0).toStringAsFixed(2)}',
                  style: theme.textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
                if (ride?.discount != null && ride!.discount! > 0) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.green.withAlpha(20),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.local_offer_rounded, size: 14, color: Colors.green),
                        const SizedBox(width: 4),
                        Text(
                          'Ahorraste \$${ride.discount!.toStringAsFixed(2)}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.green.shade700,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Trip summary
          _TripSummary(
            distance: ride?.distanceKm ?? 0,
            duration: ride?.durationMinutes ?? 0,
            paymentType: ride?.paymentType ?? 'cash',
          ),
          const SizedBox(height: 32),

          // Continue to rating button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => stepContext.goToStep(TransportStepIds.rating),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: const Text('Calificar viaje'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Trip summary widget
class _TripSummary extends StatelessWidget {
  final double distance;
  final int duration;
  final String paymentType;

  const _TripSummary({
    required this.distance,
    required this.duration,
    required this.paymentType,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _SummaryItem(
          icon: Icons.route_rounded,
          value: '${distance.toStringAsFixed(1)} km',
          label: 'Distancia',
        ),
        Container(
          width: 1,
          height: 40,
          color: theme.colorScheme.outline.withAlpha(30),
        ),
        _SummaryItem(
          icon: Icons.timer_rounded,
          value: '$duration min',
          label: 'Duración',
        ),
        Container(
          width: 1,
          height: 40,
          color: theme.colorScheme.outline.withAlpha(30),
        ),
        _SummaryItem(
          icon: _getPaymentIcon(),
          value: _getPaymentLabel(),
          label: 'Pago',
        ),
      ],
    );
  }

  IconData _getPaymentIcon() {
    switch (paymentType) {
      case 'wallet':
        return Icons.account_balance_wallet_rounded;
      case 'cash':
        return Icons.payments_rounded;
      case 'card':
        return Icons.credit_card_rounded;
      default:
        return Icons.payment_rounded;
    }
  }

  String _getPaymentLabel() {
    switch (paymentType) {
      case 'wallet':
        return 'Billetera';
      case 'cash':
        return 'Efectivo';
      case 'card':
        return 'Tarjeta';
      default:
        return 'Pago';
    }
  }
}

/// Summary item widget
class _SummaryItem extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _SummaryItem({
    required this.icon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      children: [
        Icon(
          icon,
          size: 24,
          color: theme.colorScheme.primary.withAlpha(180),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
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
