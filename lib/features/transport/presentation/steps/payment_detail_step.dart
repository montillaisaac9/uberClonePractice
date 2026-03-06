/// Payment Detail Step
/// 
/// Step showing payment details and triggering ride creation.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/components/multi_step_sheet/models/flow_step.dart';
import '../providers/transport_provider.dart';
import '../config/transport_flow_config.dart';

/// Step for confirming payment and requesting ride
class PaymentDetailStep extends ConsumerStatefulWidget {
  final StepContext stepContext;

  const PaymentDetailStep({
    super.key,
    required this.stepContext,
  });

  @override
  ConsumerState<PaymentDetailStep> createState() => _PaymentDetailStepState();
}

class _PaymentDetailStepState extends ConsumerState<PaymentDetailStep> {
  bool _isProcessing = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final transportState = ref.watch(transportProvider);
    final ride = transportState.currentRide;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Title
          Text(
            'Confirmar viaje',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 24),

          // Fare breakdown
          _FareBreakdown(
            baseFare: ride?.estimatedFare ?? 0,
            discount: ride?.discount ?? 0,
            finalFare: ride?.finalFare ?? 0,
            hasPromo: ride?.appliedPromotion != null,
          ),
          const SizedBox(height: 24),

          // Payment method display
          _PaymentMethodDisplay(
            paymentType: ride?.paymentType ?? 'cash',
          ),
          const Spacer(),

          // Terms note
          Text(
            'Al solicitar el viaje, aceptas nuestros términos y condiciones de servicio.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withAlpha(100),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),

          // Request ride button
          ElevatedButton(
            onPressed: _isProcessing ? null : _requestRide,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              backgroundColor: theme.colorScheme.primary,
            ),
            child: _isProcessing
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.local_taxi_rounded),
                      const SizedBox(width: 8),
                      Text(
                        'Solicitar viaje',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onPrimary,
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _requestRide() async {
    setState(() => _isProcessing = true);

    try {
      await ref.read(transportProvider.notifier).createRide();

      // Navigate explicitly to searching step after request creation.
      // Subsequent realtime events will keep flow in sync.
      if (mounted) {
        widget.stepContext.goToStep(TransportStepIds.searchingDriver);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al solicitar viaje: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() => _isProcessing = false);
    }
  }
}

/// Fare breakdown widget
class _FareBreakdown extends StatelessWidget {
  final double baseFare;
  final double discount;
  final double finalFare;
  final bool hasPromo;

  const _FareBreakdown({
    required this.baseFare,
    required this.discount,
    required this.finalFare,
    this.hasPromo = false,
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
      ),
      child: Column(
        children: [
          // Base fare
          _FareRow(
            label: 'Tarifa base',
            amount: baseFare,
          ),
          if (discount > 0) ...[
            const SizedBox(height: 8),
            _FareRow(
              label: 'Descuento promocional',
              amount: -discount,
              isDiscount: true,
            ),
          ],
          const Divider(height: 24),
          // Total
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total a pagar',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '\$${finalFare.toStringAsFixed(2)}',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.primary,
                ),
              ),
            ],
          ),
          if (hasPromo) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.green.withAlpha(20),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.local_offer_rounded,
                    size: 14,
                    color: Colors.green.shade700,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '¡Promoción aplicada!',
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
    );
  }
}

/// Single fare row
class _FareRow extends StatelessWidget {
  final String label;
  final double amount;
  final bool isDiscount;

  const _FareRow({
    required this.label,
    required this.amount,
    this.isDiscount = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurface.withAlpha(150),
          ),
        ),
        Text(
          '${isDiscount ? '-' : ''}\$${amount.abs().toStringAsFixed(2)}',
          style: TextStyle(
            fontWeight: FontWeight.w500,
            color: isDiscount ? Colors.green : null,
          ),
        ),
      ],
    );
  }
}

/// Payment method display
class _PaymentMethodDisplay extends StatelessWidget {
  final String paymentType;

  const _PaymentMethodDisplay({required this.paymentType});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (icon, label, color) = _getPaymentInfo();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withAlpha(10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withAlpha(30)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withAlpha(20),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Método de pago',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withAlpha(100),
                  ),
                ),
                Text(
                  label,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.check_circle_rounded,
            color: color,
          ),
        ],
      ),
    );
  }

  (IconData, String, Color) _getPaymentInfo() {
    switch (paymentType) {
      case 'wallet':
        return (Icons.account_balance_wallet_rounded, 'Billetera YaVoy', Colors.purple);
      case 'cash':
        return (Icons.payments_rounded, 'Efectivo', Colors.green);
      case 'card':
        return (Icons.credit_card_rounded, 'Tarjeta', Colors.blue);
      case 'mobile_payment':
        return (Icons.smartphone_rounded, 'Pago Móvil', Colors.orange);
      default:
        return (Icons.payment_rounded, 'Pago', Colors.grey);
    }
  }
}
