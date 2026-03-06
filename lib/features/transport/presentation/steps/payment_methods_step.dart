/// Payment Methods Step
///
/// Step for selecting payment method in the transport flow.
/// Shows wallet balance, saved cards, and other payment options.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/components/multi_step_sheet/models/flow_step.dart';
import '../providers/transport_provider.dart';
import '../config/transport_flow_config.dart';

/// Step for selecting payment method
class PaymentMethodsStep extends ConsumerStatefulWidget {
  final StepContext stepContext;

  const PaymentMethodsStep({super.key, required this.stepContext});

  @override
  ConsumerState<PaymentMethodsStep> createState() => _PaymentMethodsStepState();
}

class _PaymentMethodsStepState extends ConsumerState<PaymentMethodsStep> {
  int _selectedMethodIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(transportProvider.notifier).loadPaymentMethods();
    });
  }

  IconData _getIconForType(String type) {
    switch (type.toLowerCase()) {
      case 'wallet':
        return Icons.account_balance_wallet_rounded;
      case 'cash':
        return Icons.payments_rounded;
      case 'card':
        return Icons.credit_card_rounded;
      case 'mobile_payment':
        return Icons.smartphone_rounded;
      default:
        return Icons.payment_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final transportState = ref.watch(transportProvider);
    final fare = transportState.currentRide?.finalFare ?? 0;

    final paymentMethods = transportState.paymentMethods;
    final isLoading = transportState.isLoadingPaymentMethods;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Title
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Text(
                'Método de pago',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withAlpha(20),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '\$${fare.toStringAsFixed(2)}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
            ],
          ),
        ),

        if (isLoading && paymentMethods.isEmpty)
          const Padding(
            padding: EdgeInsets.all(32.0),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (paymentMethods.isEmpty)
          Padding(
            padding: const EdgeInsets.all(32.0),
            child: Column(
              children: [
                Icon(
                  Icons.money_off_rounded,
                  size: 48,
                  color: theme.disabledColor,
                ),
                const SizedBox(height: 16),
                const Text('No se encontraron métodos de pago disponibles'),
                TextButton(
                  onPressed: () =>
                      ref.read(transportProvider.notifier).loadPaymentMethods(),
                  child: const Text('Reintentar'),
                ),
              ],
            ),
          )
        else
          // Payment methods list
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: paymentMethods.asMap().entries.map((entry) {
                final index = entry.key;
                final method = entry.value;
                final isSelected = _selectedMethodIndex == index;

                final methodData = _PaymentMethodData(
                  id: method.id,
                  type: method.type.name,
                  name: method.name,
                  icon: _getIconForType(method.type.name),
                  balance: method.balance,
                  subtitle: method.last4 != null
                      ? '**** ${method.last4}'
                      : null,
                );

                // Check wallet balance
                final hasInsufficientBalance =
                    methodData.type == 'wallet' &&
                    methodData.balance != null &&
                    methodData.balance! < fare;

                return _PaymentMethodCard(
                  method: methodData,
                  isSelected: isSelected,
                  hasInsufficientBalance: hasInsufficientBalance,
                  requiredAmount: fare,
                  onTap: hasInsufficientBalance
                      ? null
                      : () => setState(() => _selectedMethodIndex = index),
                );
              }).toList(),
            ),
          ),

        // Add new method button
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextButton.icon(
            onPressed: _addNewMethod,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Agregar método de pago'),
          ),
        ),
        const SizedBox(height: 8),

        // Continue button
        Padding(
          padding: const EdgeInsets.all(16),
          child: ElevatedButton(
            onPressed: paymentMethods.isEmpty ? null : _continue,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              backgroundColor: const Color(0xFFFFD700),
              foregroundColor: Colors.white,
            ),
            child: const Text(
              'Continuar',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ],
    );
  }

  void _continue() {
    final paymentMethods = ref.read(transportProvider).paymentMethods;
    if (paymentMethods.isEmpty) return;

    final method = paymentMethods[_selectedMethodIndex];

    ref
        .read(transportProvider.notifier)
        .setPaymentMethod(method.id, method.type.name);

    widget.stepContext.goToStep(TransportStepIds.paymentDetail);
  }

  void _addNewMethod() {
    // Show add payment method modal
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Agregar método de pago - Próximamente'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

/// Payment method card widget
class _PaymentMethodCard extends StatelessWidget {
  final _PaymentMethodData method;
  final bool isSelected;
  final bool hasInsufficientBalance;
  final double requiredAmount;
  final VoidCallback? onTap;

  const _PaymentMethodCard({
    required this.method,
    required this.isSelected,
    this.hasInsufficientBalance = false,
    this.requiredAmount = 0,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected
              ? theme.colorScheme.primary.withAlpha(10)
              : theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? theme.colorScheme.primary
                : hasInsufficientBalance
                ? theme.colorScheme.error.withAlpha(50)
                : theme.colorScheme.outline.withAlpha(30),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            // Icon
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _getIconBackgroundColor(theme),
                shape: BoxShape.circle,
              ),
              child: Icon(method.icon, size: 24, color: _getIconColor(theme)),
            ),
            const SizedBox(width: 16),

            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    method.name,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: hasInsufficientBalance
                          ? theme.colorScheme.onSurface.withAlpha(100)
                          : null,
                    ),
                  ),
                  if (method.subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      method.subtitle!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withAlpha(100),
                      ),
                    ),
                  ],
                  if (method.balance != null) ...[
                    const SizedBox(height: 4),
                    _buildBalanceDisplay(theme),
                  ],
                ],
              ),
            ),

            // Selection indicator
            if (isSelected)
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.check_rounded,
                  size: 16,
                  color: theme.colorScheme.onPrimary,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Color _getIconBackgroundColor(ThemeData theme) {
    if (hasInsufficientBalance) {
      return theme.colorScheme.error.withAlpha(20);
    }
    switch (method.type) {
      case 'wallet':
        return Colors.purple.withAlpha(20);
      case 'cash':
        return Colors.green.withAlpha(20);
      case 'card':
        return Colors.blue.withAlpha(20);
      default:
        return theme.colorScheme.primary.withAlpha(20);
    }
  }

  Color _getIconColor(ThemeData theme) {
    if (hasInsufficientBalance) {
      return theme.colorScheme.error;
    }
    switch (method.type) {
      case 'wallet':
        return Colors.purple;
      case 'cash':
        return Colors.green;
      case 'card':
        return Colors.blue;
      default:
        return theme.colorScheme.primary;
    }
  }

  Widget _buildBalanceDisplay(ThemeData theme) {
    if (method.balance == null) return const SizedBox();

    if (hasInsufficientBalance) {
      return Row(
        children: [
          Icon(
            Icons.warning_amber_rounded,
            size: 14,
            color: theme.colorScheme.error,
          ),
          const SizedBox(width: 4),
          Text(
            'Saldo: \$${method.balance!.toStringAsFixed(2)}',
            style: TextStyle(
              fontSize: 12,
              color: theme.colorScheme.error,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            '(Necesitas \$${requiredAmount.toStringAsFixed(2)})',
            style: TextStyle(
              fontSize: 12,
              color: theme.colorScheme.onSurface.withAlpha(100),
            ),
          ),
        ],
      );
    }

    return Text(
      'Saldo: \$${method.balance!.toStringAsFixed(2)}',
      style: TextStyle(
        fontSize: 12,
        color: Colors.green.shade700,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

/// Payment method data model
class _PaymentMethodData {
  final String id;
  final String type;
  final String name;
  final IconData icon;
  final String? subtitle;
  final double? balance;

  const _PaymentMethodData({
    required this.id,
    required this.type,
    required this.name,
    required this.icon,
    this.subtitle,
    this.balance,
  });
}
