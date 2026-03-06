import 'package:flutter/material.dart';

/// Primary button for authentication screens.
/// Shows loading state and supports full width.
class AuthButton extends StatelessWidget {
  /// Button text
  final String text;

  /// Loading state text
  final String? loadingText;

  /// Whether the button is in loading state
  final bool isLoading;

  /// Whether the button is enabled
  final bool enabled;

  /// Called when the button is pressed
  final VoidCallback? onPressed;

  /// Button width (null = wrap content)
  final double? width;

  const AuthButton({
    super.key,
    required this.text,
    this.loadingText,
    this.isLoading = false,
    this.enabled = true,
    this.onPressed,
    this.width,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width ?? double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: (enabled && !isLoading) ? onPressed : null,
        child: isLoading
            ? Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Theme.of(context).colorScheme.onPrimary,
                    ),
                  ),
                  if (loadingText != null) ...[
                    const SizedBox(width: 12),
                    Text(loadingText!),
                  ],
                ],
              )
            : Text(text),
      ),
    );
  }
}

/// Secondary/outlined button for authentication screens.
class AuthOutlinedButton extends StatelessWidget {
  /// Button text
  final String text;

  /// Whether the button is enabled
  final bool enabled;

  /// Called when the button is pressed
  final VoidCallback? onPressed;

  /// Button width (null = wrap content)
  final double? width;

  const AuthOutlinedButton({
    super.key,
    required this.text,
    this.enabled = true,
    this.onPressed,
    this.width,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width ?? double.infinity,
      height: 52,
      child: OutlinedButton(
        onPressed: enabled ? onPressed : null,
        child: Text(text),
      ),
    );
  }
}

/// Text link button for authentication screens.
class AuthTextButton extends StatelessWidget {
  /// Button text
  final String text;

  /// Whether the button is enabled
  final bool enabled;

  /// Called when the button is pressed
  final VoidCallback? onPressed;

  const AuthTextButton({
    super.key,
    required this.text,
    this.enabled = true,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: enabled ? onPressed : null,
      child: Text(text),
    );
  }
}
