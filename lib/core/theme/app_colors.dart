import 'package:flutter/material.dart';

/// Color palette for Ya Voy Rides app.
/// Uses a neutral grayscale theme for both light and dark modes.
abstract class AppColors {
  // ============================================
  // LIGHT THEME - White with Grays
  // ============================================
  
  /// Pure white background
  static const Color lightBackground = Color(0xFFFFFFFF);
  
  /// Near black text/foreground
  static const Color lightForeground = Color(0xFF171717);
  
  /// Light gray card background
  static const Color lightCard = Color(0xFFF5F5F5);
  
  /// Card text color
  static const Color lightCardForeground = Color(0xFF171717);
  
  /// Dark gray primary (buttons, key actions)
  static const Color lightPrimary = Color(0xFF262626);
  
  /// White text on primary
  static const Color lightPrimaryForeground = Color(0xFFFFFFFF);
  
  /// Light gray secondary
  static const Color lightSecondary = Color(0xFFF5F5F5);
  
  /// Secondary text color
  static const Color lightSecondaryForeground = Color(0xFF171717);
  
  /// Muted text color
  static const Color lightMuted = Color(0xFFA3A3A3);
  
  /// Muted foreground
  static const Color lightMutedForeground = Color(0xFF737373);
  
  /// Border color
  static const Color lightBorder = Color(0xFFE5E5E5);
  
  /// Input background
  static const Color lightInput = Color(0xFFF5F5F5);
  
  /// Input border
  static const Color lightInputBorder = Color(0xFFD4D4D4);
  
  /// Error/destructive color
  static const Color lightDestructive = Color(0xFFEF4444);
  
  /// Success color
  static const Color lightSuccess = Color(0xFF22C55E);
  
  // ============================================
  // DARK THEME - Black with Grays
  // ============================================
  
  /// Near black background
  static const Color darkBackground = Color(0xFF0A0A0A);
  
  /// Near white text/foreground
  static const Color darkForeground = Color(0xFFFAFAFA);
  
  /// Dark gray card background
  static const Color darkCard = Color(0xFF171717);
  
  /// Card text color
  static const Color darkCardForeground = Color(0xFFFAFAFA);
  
  /// Light gray primary (buttons, key actions)
  static const Color darkPrimary = Color(0xFFF5F5F5);
  
  /// Dark text on primary
  static const Color darkPrimaryForeground = Color(0xFF0A0A0A);
  
  /// Dark secondary
  static const Color darkSecondary = Color(0xFF262626);
  
  /// Secondary text color
  static const Color darkSecondaryForeground = Color(0xFFFAFAFA);
  
  /// Muted text color
  static const Color darkMuted = Color(0xFF737373);
  
  /// Muted foreground
  static const Color darkMutedForeground = Color(0xFFA3A3A3);
  
  /// Border color
  static const Color darkBorder = Color(0xFF404040);
  
  /// Input background
  static const Color darkInput = Color(0xFF171717);
  
  /// Input border
  static const Color darkInputBorder = Color(0xFF525252);
  
  /// Error/destructive color (lighter for dark mode)
  static const Color darkDestructive = Color(0xFFF87171);
  
  /// Success color
  static const Color darkSuccess = Color(0xFF4ADE80);
}
