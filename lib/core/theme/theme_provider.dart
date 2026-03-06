import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../storage/hive_service.dart';
import '../providers/core_providers.dart';

/// Key for storing theme preference in Hive
const String _themeStorageKey = 'theme_mode';

/// Provider for theme mode state
final themeModeProvider = StateNotifierProvider<ThemeModeNotifier, ThemeMode>(
  (ref) => ThemeModeNotifier(ref),
);

/// Notifier that manages theme mode state and persistence
class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  final Ref _ref;
  bool _initialized = false;

  ThemeModeNotifier(this._ref) : super(ThemeMode.system) {
    _loadTheme();
  }

  /// Load theme from storage on initialization
  Future<void> _loadTheme() async {
    if (_initialized) return;
    
    try {
      final hiveService = _ref.read(hiveServiceProvider);
      
      // Ensure settings box is open
      await hiveService.openBox<String>(HiveBoxes.settings);
      
      final savedTheme = hiveService.getValue<String>(
        HiveBoxes.settings,
        _themeStorageKey,
      );
      
      if (savedTheme != null) {
        state = ThemeMode.values.firstWhere(
          (mode) => mode.name == savedTheme,
          orElse: () => ThemeMode.system,
        );
      }
      
      _initialized = true;
    } catch (e) {
      // If loading fails, default to system theme
      debugPrint('Error loading theme: $e');
      _initialized = true;
    }
  }

  /// Set the theme mode and persist to storage
  Future<void> setTheme(ThemeMode mode) async {
    if (state == mode) return;
    
    state = mode;
    
    try {
      final hiveService = _ref.read(hiveServiceProvider);
      await hiveService.putValue<String>(
        HiveBoxes.settings,
        _themeStorageKey,
        mode.name,
      );
    } catch (e) {
      debugPrint('Error saving theme: $e');
    }
  }

  /// Toggle between light and dark themes
  /// If currently system, switches to opposite of current brightness
  void toggleTheme() {
    switch (state) {
      case ThemeMode.light:
        setTheme(ThemeMode.dark);
        break;
      case ThemeMode.dark:
        setTheme(ThemeMode.light);
        break;
      case ThemeMode.system:
        // When toggling from system, go to dark
        setTheme(ThemeMode.dark);
        break;
    }
  }

  /// Check if currently using dark mode
  bool get isDarkMode => state == ThemeMode.dark;

  /// Check if using system theme
  bool get isSystemMode => state == ThemeMode.system;
}
