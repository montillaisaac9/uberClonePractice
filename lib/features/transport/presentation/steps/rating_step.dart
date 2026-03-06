/// Rating Step
/// 
/// Step for rating the driver after completing a ride.
/// User must rate or skip to complete the flow.
/// Cannot be dismissed by swiping down.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/components/multi_step_sheet/models/flow_step.dart';
import '../providers/transport_provider.dart';
import '../../domain/entities/driver.dart';

/// Step for rating the driver
class RatingStep extends ConsumerStatefulWidget {
  final StepContext stepContext;

  const RatingStep({
    super.key,
    required this.stepContext,
  });

  @override
  ConsumerState<RatingStep> createState() => _RatingStepState();
}

class _RatingStepState extends ConsumerState<RatingStep> {
  int _selectedRating = 0;
  final _commentController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final transportState = ref.watch(transportProvider);
    final driver = transportState.currentRide?.driver;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Driver info
          _DriverRatingCard(driver: driver ?? _mockDriver),
          const SizedBox(height: 24),

          // Question
          Text(
            '¿Cómo estuvo tu viaje?',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),

          // Star rating
          _StarRating(
            rating: _selectedRating,
            onRatingChanged: (rating) => setState(() => _selectedRating = rating),
          ),
          const SizedBox(height: 8),
          
          // Rating label
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Text(
              _getRatingLabel(),
              key: ValueKey(_selectedRating),
              style: TextStyle(
                color: _getRatingColor(),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Comment field (appears when rating is selected)
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            child: _selectedRating > 0
                ? TextField(
                    controller: _commentController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: 'Cuéntanos más sobre tu experiencia (opcional)',
                      filled: true,
                      fillColor: theme.colorScheme.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: theme.colorScheme.outline.withAlpha(30),
                        ),
                      ),
                    ),
                  )
                : const SizedBox(),
          ),
          const SizedBox(height: 32),

          // Submit button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _selectedRating > 0 && !_isSubmitting
                  ? _submitRating
                  : null,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: _isSubmitting
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Enviar calificación'),
            ),
          ),
          const SizedBox(height: 12),

          // Skip button
          TextButton(
            onPressed: _isSubmitting ? null : _skipRating,
            child: Text(
              'Omitir',
              style: TextStyle(
                color: theme.colorScheme.onSurface.withAlpha(100),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getRatingLabel() {
    switch (_selectedRating) {
      case 1:
        return 'Muy malo';
      case 2:
        return 'Malo';
      case 3:
        return 'Regular';
      case 4:
        return 'Bueno';
      case 5:
        return '¡Excelente!';
      default:
        return 'Toca las estrellas para calificar';
    }
  }

  Color _getRatingColor() {
    switch (_selectedRating) {
      case 1:
        return Colors.red;
      case 2:
        return Colors.orange;
      case 3:
        return Colors.amber;
      case 4:
        return Colors.lightGreen;
      case 5:
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  Future<void> _submitRating() async {
    setState(() => _isSubmitting = true);

    try {
      // TODO: Implement actual API call
      await Future.delayed(const Duration(seconds: 1));
      
      // Complete the flow
      if (mounted) {
        ref.read(transportProvider.notifier).completeRide();
        widget.stepContext.completeFlow();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al enviar calificación: $e')),
        );
      }
    } finally {
      setState(() => _isSubmitting = false);
    }
  }

  Future<void> _skipRating() async {
    setState(() => _isSubmitting = true);

    try {
      // Submit with skipped=true
      // TODO: Implement actual API call
      await Future.delayed(const Duration(milliseconds: 500));
      
      ref.read(transportProvider.notifier).completeRide();
      widget.stepContext.completeFlow();
    } finally {
      setState(() => _isSubmitting = false);
    }
  }
}

/// Driver card for rating
class _DriverRatingCard extends StatelessWidget {
  final Driver driver;

  const _DriverRatingCard({required this.driver});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Driver avatar
        CircleAvatar(
          radius: 32,
          backgroundColor: theme.colorScheme.primary.withAlpha(20),
          child: driver.photoUrl != null
              ? ClipOval(
                  child: Image.network(
                    driver.photoUrl!,
                    width: 64,
                    height: 64,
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
        const SizedBox(width: 16),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              driver.name,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            Row(
              children: [
                const Icon(Icons.star_rounded, size: 14, color: Colors.amber),
                const SizedBox(width: 4),
                Text(
                  driver.rating.toStringAsFixed(1),
                  style: TextStyle(
                    fontSize: 12,
                    color: theme.colorScheme.onSurface.withAlpha(150),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  driver.vehicleModel,
                  style: TextStyle(
                    fontSize: 12,
                    color: theme.colorScheme.onSurface.withAlpha(150),
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

/// Star rating widget
class _StarRating extends StatelessWidget {
  final int rating;
  final void Function(int) onRatingChanged;

  const _StarRating({
    required this.rating,
    required this.onRatingChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(5, (index) {
        final starIndex = index + 1;
        final isSelected = starIndex <= rating;

        return GestureDetector(
          onTap: () => onRatingChanged(starIndex),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: AnimatedScale(
              scale: isSelected ? 1.1 : 1.0,
              duration: const Duration(milliseconds: 150),
              child: Icon(
                isSelected ? Icons.star_rounded : Icons.star_outline_rounded,
                size: 48,
                color: isSelected ? Colors.amber : Colors.grey.shade400,
              ),
            ),
          ),
        );
      }),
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
