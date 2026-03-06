import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/components/multi_step_sheet/models/flow_step.dart';
import '../widgets/premium_animations.dart';

/// Step shown while searching for available drivers
class SearchingDriverStep extends ConsumerStatefulWidget {
  final StepContext stepContext;

  const SearchingDriverStep({
    super.key,
    required this.stepContext,
  });

  @override
  ConsumerState<SearchingDriverStep> createState() => _SearchingDriverStepState();
}

class _SearchingDriverStepState extends ConsumerState<SearchingDriverStep> {
  final int _estimatedWaitTime = 3; // minutes
  bool _showCancelOption = false;

  @override
  void initState() {
    super.initState();
    
    // Show cancel option after 5 seconds
    Future.delayed(const Duration(seconds: 5), () {
      if (mounted) {
        setState(() => _showCancelOption = true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Animated radar
          PremiumRadar(
            size: 160,
            color: theme.colorScheme.primary,
            centerChild: Icon(
              Icons.local_taxi_rounded,
              color: theme.colorScheme.onPrimary,
              size: 32,
            ),
          ),
          const SizedBox(height: 40),

          // Status text
          Text(
            'Buscando conductor...',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          
          Text(
            'Tiempo estimado: ~$_estimatedWaitTime min',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withAlpha(150),
            ),
          ),
          const SizedBox(height: 32),

          // Progress indicator with smooth style
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              minHeight: 6,
              backgroundColor: theme.colorScheme.primary.withAlpha(30),
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: 32),

          // Cancel option
          AnimatedOpacity(
            opacity: _showCancelOption ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 300),
            child: TextButton(
              onPressed: _showCancelOption ? _showCancelDialog : null,
              style: TextButton.styleFrom(
                foregroundColor: theme.colorScheme.error,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
              child: const Text(
                'Cancelar búsqueda',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showCancelDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Cancelar búsqueda?'),
        content: const Text(
          'Se cancelará la búsqueda de conductor. '
          'No se realizará ningún cargo.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Continuar buscando'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              widget.stepContext.cancelFlow();
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Cancelar'),
          ),
        ],
      ),
    );
  }
}
