/// Premium Lottie Animation Widget
/// 
/// A wrapper widget that provides consistent styling and fallback
/// for Lottie animations across the app.
library;

import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

/// Reusable Lottie animation widget with loading and error handling
class PremiumAnimation extends StatelessWidget {
  /// Path to the Lottie JSON file
  final String assetPath;
  
  /// Width of the animation
  final double? width;
  
  /// Height of the animation
  final double? height;
  
  /// Whether the animation should repeat
  final bool repeat;
  
  /// Whether the animation should play in reverse
  final bool reverse;
  
  /// Whether to auto-play the animation
  final bool animate;
  
  /// Fallback widget to show if animation fails to load
  final Widget? fallback;
  
  /// Animation controller for manual control
  final AnimationController? controller;
  
  /// Callback when animation completes (non-repeating animations)
  final VoidCallback? onComplete;

  const PremiumAnimation({
    super.key,
    required this.assetPath,
    this.width,
    this.height,
    this.repeat = true,
    this.reverse = false,
    this.animate = true,
    this.fallback,
    this.controller,
    this.onComplete,
  });

  @override
  Widget build(BuildContext context) {
    return Lottie.asset(
      assetPath,
      width: width,
      height: height,
      repeat: repeat,
      reverse: reverse,
      animate: animate,
      controller: controller,
      onLoaded: (composition) {
        if (controller != null && !repeat) {
          controller!.duration = composition.duration;
          controller!.forward().whenComplete(() {
            onComplete?.call();
          });
        }
      },
      errorBuilder: (context, error, stackTrace) {
        // Return fallback or a placeholder
        return fallback ?? 
            SizedBox(
              width: width ?? 100,
              height: height ?? 100,
              child: const Center(
                child: CircularProgressIndicator(),
              ),
            );
      },
      frameBuilder: (context, child, composition) {
        if (composition == null) {
          // Still loading
          return SizedBox(
            width: width ?? 100,
            height: height ?? 100,
            child: const Center(
              child: CircularProgressIndicator(),
            ),
          );
        }
        return child;
      },
    );
  }
}

/// Extension for commonly used animations
extension PremiumAnimations on PremiumAnimation {
  /// Create a searching driver animation
  static Widget searchingDriver({double size = 150}) {
    return const PremiumAnimation(
      assetPath: 'assets/animations/searching_driver.json',
      width: 150,
      height: 150,
      repeat: true,
    );
  }
  
  /// Create a success animation (single play)
  static Widget success({
    double size = 100,
    VoidCallback? onComplete,
  }) {
    return PremiumAnimation(
      assetPath: 'assets/animations/success.json',
      width: size,
      height: size,
      repeat: false,
      onComplete: onComplete,
    );
  }
  
  /// Create a loading animation
  static Widget loading({double size = 80}) {
    return PremiumAnimation(
      assetPath: 'assets/animations/loading.json',
      width: size,
      height: size,
      repeat: true,
    );
  }
}
