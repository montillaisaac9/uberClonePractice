import 'package:flutter/material.dart';

/// Full-screen loading overlay widget.
/// Use this to block user interaction during async operations.
class LoadingOverlay extends StatelessWidget {
  /// Whether the overlay is visible
  final bool isLoading;

  /// Child widget to overlay
  final Widget child;

  /// Loading message to display
  final String? message;

  /// Background color opacity
  final double opacity;

  const LoadingOverlay({
    super.key,
    required this.isLoading,
    required this.child,
    this.message,
    this.opacity = 0.5,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        child,
        if (isLoading)
          Container(
            color: Colors.black.withAlpha((opacity * 255).round()),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(
                    color: Colors.white,
                  ),
                  if (message != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      message!,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}
