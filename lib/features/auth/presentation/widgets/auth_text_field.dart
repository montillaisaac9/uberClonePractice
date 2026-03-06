import 'package:flutter/material.dart';

/// Custom text field for authentication screens.
/// Provides consistent styling and common configurations.
class AuthTextField extends StatefulWidget {
  /// Controller for the text field
  final TextEditingController? controller;

  /// Label text shown above the field
  final String label;

  /// Hint text shown inside the field
  final String? hint;

  /// Prefix icon
  final IconData? prefixIcon;

  /// Whether this is a password field
  final bool isPassword;

  /// Keyboard type
  final TextInputType keyboardType;

  /// Text input action
  final TextInputAction textInputAction;

  /// Validation error message
  final String? errorText;

  /// Called when the field value changes
  final ValueChanged<String>? onChanged;

  /// Called when the field is submitted
  final VoidCallback? onSubmitted;

  /// Focus node for this field
  final FocusNode? focusNode;

  /// Whether the field is enabled
  final bool enabled;

  /// Whether to auto-focus this field
  final bool autofocus;

  /// Auto-correct
  final bool autocorrect;

  /// Enable suggestions
  final bool enableSuggestions;

  const AuthTextField({
    super.key,
    this.controller,
    required this.label,
    this.hint,
    this.prefixIcon,
    this.isPassword = false,
    this.keyboardType = TextInputType.text,
    this.textInputAction = TextInputAction.next,
    this.errorText,
    this.onChanged,
    this.onSubmitted,
    this.focusNode,
    this.enabled = true,
    this.autofocus = false,
    this.autocorrect = true,
    this.enableSuggestions = true,
  });

  @override
  State<AuthTextField> createState() => _AuthTextFieldState();
}

class _AuthTextFieldState extends State<AuthTextField> {
  bool _obscureText = true;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Label
        Text(
          widget.label,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
              ),
        ),
        const SizedBox(height: 8),
        
        // Text field
        TextField(
          controller: widget.controller,
          focusNode: widget.focusNode,
          obscureText: widget.isPassword && _obscureText,
          keyboardType: widget.keyboardType,
          textInputAction: widget.textInputAction,
          enabled: widget.enabled,
          autofocus: widget.autofocus,
          autocorrect: widget.autocorrect,
          enableSuggestions: widget.enableSuggestions,
          onChanged: widget.onChanged,
          onSubmitted: (_) => widget.onSubmitted?.call(),
          decoration: InputDecoration(
            hintText: widget.hint,
            prefixIcon: widget.prefixIcon != null
                ? Icon(widget.prefixIcon)
                : null,
            suffixIcon: widget.isPassword
                ? IconButton(
                    icon: Icon(
                      _obscureText ? Icons.visibility_off : Icons.visibility,
                    ),
                    onPressed: () {
                      setState(() {
                        _obscureText = !_obscureText;
                      });
                    },
                  )
                : null,
            errorText: widget.errorText,
          ),
        ),
      ],
    );
  }
}
