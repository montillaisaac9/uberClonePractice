import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Stepper indicator for profile wizard.
/// Shows progress through the wizard steps.
class WizardStepIndicator extends StatelessWidget {
  /// Current step (0-indexed)
  final int currentStep;
  
  /// Total number of steps
  final int totalSteps;
  
  /// Step titles
  final List<String> stepTitles;

  const WizardStepIndicator({
    super.key,
    required this.currentStep,
    required this.totalSteps,
    required this.stepTitles,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeColor = isDark ? AppColors.darkPrimary : AppColors.lightPrimary;
    final inactiveColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final completedColor = isDark ? AppColors.darkSuccess : AppColors.lightSuccess;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Progress bar
        Row(
          children: List.generate(totalSteps * 2 - 1, (index) {
            if (index.isOdd) {
              // Line between dots
              final stepBefore = index ~/ 2;
              return Expanded(
                child: Container(
                  height: 2,
                  color: stepBefore < currentStep ? completedColor : inactiveColor,
                ),
              );
            } else {
              // Dot
              final step = index ~/ 2;
              final isCompleted = step < currentStep;
              final isCurrent = step == currentStep;
              
              return Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isCompleted 
                      ? completedColor 
                      : (isCurrent ? activeColor : inactiveColor),
                ),
                child: Center(
                  child: isCompleted
                      ? Icon(
                          Icons.check,
                          size: 16,
                          color: isDark ? AppColors.darkBackground : Colors.white,
                        )
                      : Text(
                          '${step + 1}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: isCurrent
                                ? (isDark ? AppColors.darkPrimaryForeground : AppColors.lightPrimaryForeground)
                                : (isDark ? AppColors.darkMuted : AppColors.lightMuted),
                          ),
                        ),
                ),
              );
            }
          }),
        ),
        
        const SizedBox(height: 12),
        
        // Step labels
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(totalSteps, (step) {
            final isCompleted = step < currentStep;
            final isCurrent = step == currentStep;
            
            return SizedBox(
              width: 70,
              child: Text(
                stepTitles[step],
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: isCurrent ? FontWeight.w600 : FontWeight.normal,
                  color: isCompleted || isCurrent
                      ? (isDark ? AppColors.darkForeground : AppColors.lightForeground)
                      : (isDark ? AppColors.darkMuted : AppColors.lightMuted),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}
