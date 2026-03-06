/// Transport Top Bar widget with glassmorphism effect.
/// 
/// Shows user greeting and hamburger menu button with a
/// frosted glass appearance that overlays the map.
library;

import 'dart:ui';
import 'package:flutter/material.dart';

/// Top bar widget for the transport home screen
class TransportTopBar extends StatelessWidget {
  /// User's name for greeting
  final String userName;
  
  /// Callback when menu button is pressed
  final VoidCallback? onMenuPressed;
  
  /// Whether to use glassmorphism style
  final bool isGlassStyle;
  
  /// Optional trailing widget
  final Widget? trailing;

  const TransportTopBar({
    super.key,
    required this.userName,
    this.onMenuPressed,
    this.isGlassStyle = true,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    
    if (isGlassStyle) {
      return _GlassTopBar(
        userName: userName,
        onMenuPressed: onMenuPressed,
        trailing: trailing,
        isDark: isDark,
      );
    }
    
    return _SolidTopBar(
      userName: userName,
      onMenuPressed: onMenuPressed,
      trailing: trailing,
      theme: theme,
    );
  }
}

/// Glassmorphism styled top bar
class _GlassTopBar extends StatelessWidget {
  final String userName;
  final VoidCallback? onMenuPressed;
  final Widget? trailing;
  final bool isDark;

  const _GlassTopBar({
    required this.userName,
    this.onMenuPressed,
    this.trailing,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          // Menu button with glass effect
          _GlassButton(
            onPressed: onMenuPressed,
            isDark: isDark,
            child: const Icon(Icons.menu_rounded, size: 24),
          ),
          
          const SizedBox(width: 12),
          
          // Greeting with glass effect
          Expanded(
            child: _GlassContainer(
              isDark: isDark,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.waving_hand_rounded,
                    size: 20,
                    color: Colors.amber.shade600,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Hola, $userName',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          const SizedBox(width: 12),
          
          // Trailing widget or notification button
          if (trailing != null)
            trailing!
          else
            _GlassButton(
              onPressed: () => _showNotifications(context),
              isDark: isDark,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  const Icon(Icons.notifications_rounded, size: 24),
                  // Notification badge
                  Positioned(
                    right: -4,
                    top: -4,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isDark ? Colors.black : Colors.white,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  void _showNotifications(BuildContext context) {
    // Show notifications bottom sheet or navigate to notifications screen
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Notificaciones - Próximamente'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

/// Solid styled top bar (fallback)
class _SolidTopBar extends StatelessWidget {
  final String userName;
  final VoidCallback? onMenuPressed;
  final Widget? trailing;
  final ThemeData theme;

  const _SolidTopBar({
    required this.userName,
    this.onMenuPressed,
    this.trailing,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(20),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: onMenuPressed,
            icon: const Icon(Icons.menu_rounded),
          ),
          Expanded(
            child: Text(
              'Hola, $userName',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Glass effect container widget
class _GlassContainer extends StatelessWidget {
  final Widget child;
  final bool isDark;
  final EdgeInsets padding;

  const _GlassContainer({
    required this.child,
    required this.isDark,
    this.padding = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: isDark
                ? Colors.white.withAlpha(25)
                : Colors.black.withAlpha(20),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark
                  ? Colors.white.withAlpha(30)
                  : Colors.white.withAlpha(60),
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Glass effect button widget
class _GlassButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final Widget child;
  final bool isDark;

  const _GlassButton({
    this.onPressed,
    required this.child,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Material(
          color: isDark
              ? Colors.white.withAlpha(25)
              : Colors.black.withAlpha(20),
          child: InkWell(
            onTap: onPressed,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                border: Border.all(
                  color: isDark
                      ? Colors.white.withAlpha(30)
                      : Colors.white.withAlpha(60),
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: IconTheme(
                data: IconThemeData(
                  color: isDark ? Colors.white : Colors.black87,
                ),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
