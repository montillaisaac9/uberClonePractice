import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Logo widget displaying the Ya Voy brand.
/// Uses a placeholder text for now.
class LogoWidget extends StatelessWidget {
  /// Size of the logo
  final double size;

  /// Whether to show subtitle
  final bool showSubtitle;

  const LogoWidget({
    super.key,
    this.size = 120,
    this.showSubtitle = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? AppColors.darkForeground : AppColors.lightForeground;
    final subtitleColor = isDark ? AppColors.darkMuted : AppColors.lightMuted;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Logo placeholder - stylized text
        Container(
          width: size,
          height: size * 0.6,
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkCard : AppColors.lightCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
              width: 2,
            ),
          ),
          child: Center(
            child: Text(
              'Ya Voy',
              style: TextStyle(
                fontSize: size * 0.25,
                fontWeight: FontWeight.bold,
                color: textColor,
                letterSpacing: 1.5,
              ),
            ),
          ),
        ),
        if (showSubtitle) ...[
          const SizedBox(height: 12),
          Text(
            'Tu transporte, tu forma',
            style: TextStyle(
              fontSize: 14,
              color: subtitleColor,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );
  }
}
