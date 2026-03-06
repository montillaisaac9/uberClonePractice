/// Critical Permissions Screen
/// 
/// This screen appears after authentication and before accessing
/// the main app features. It requests critical permissions (Location)
/// and important permissions (Notifications).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/permissions_provider.dart';
import '../services/permissions_service.dart';

/// Screen for requesting critical app permissions
class CriticalPermissionsScreen extends ConsumerStatefulWidget {
  const CriticalPermissionsScreen({super.key});

  @override
  ConsumerState<CriticalPermissionsScreen> createState() =>
      _CriticalPermissionsScreenState();
}

class _CriticalPermissionsScreenState
    extends ConsumerState<CriticalPermissionsScreen> with WidgetsBindingObserver {
  int _currentStep = 0;
  bool _locationDenied = false;
  bool _notificationsSkipped = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkInitialPermissions();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    debugPrint('[PermissionsScreen] Lifecycle state changed: $state');
    // Re-check permissions when returning from settings
    if (state == AppLifecycleState.resumed) {
      debugPrint('[PermissionsScreen] Resumed, refreshing permissions...');
      ref.read(permissionsProvider.notifier).refreshPermissions();
    }
  }

  Future<void> _checkInitialPermissions() async {
    debugPrint('[PermissionsScreen] Checking initial permissions...');
    await ref.read(permissionsProvider.notifier).checkAllPermissions();
    debugPrint('[PermissionsScreen] Initial check complete');
    _evaluateAndNavigate();
  }

  void _evaluateAndNavigate() {
    final state = ref.read(permissionsProvider);
    debugPrint('[PermissionsScreen] Evaluating navigation. '
        'All critical granted: ${state.allCriticalPermissionsGranted}');
    if (state.allCriticalPermissionsGranted) {
      debugPrint('[PermissionsScreen] Redirecting to /home');
      // All critical permissions granted, proceed to home
      if (mounted) {
        context.go('/home');
      }
    }
  }

  Future<void> _requestLocationPermission() async {
    final status = await ref
        .read(permissionsProvider.notifier)
        .requestLocationPermission();

    if (status == AppPermissionStatus.granted) {
      // Move to next step (notifications)
      setState(() {
        _currentStep = 1;
        _locationDenied = false;
      });
    } else if (status == AppPermissionStatus.permanentlyDenied) {
      setState(() => _locationDenied = true);
    } else {
      setState(() => _locationDenied = true);
    }
  }

  Future<void> _requestNotificationsPermission() async {
    final status = await ref
        .read(permissionsProvider.notifier)
        .requestNotificationsPermission();

    if (status == AppPermissionStatus.granted || _notificationsSkipped) {
      _proceedToHome();
    }
  }

  void _skipNotifications() {
    setState(() => _notificationsSkipped = true);
    _proceedToHome();
  }

  void _proceedToHome() {
    if (mounted) {
      context.go('/home');
    }
  }

  Future<void> _openSettings() async {
    await ref.read(permissionsProvider.notifier).openSettings();
  }

  @override
  Widget build(BuildContext context) {
    final permissionsState = ref.watch(permissionsProvider);
    final theme = Theme.of(context);

    // Show loading while checking permissions
    if (permissionsState.isLoading || !permissionsState.hasChecked) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text(
                'Verificando permisos...',
                style: theme.textTheme.bodyLarge,
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: _currentStep == 0
              ? _buildLocationStep(theme)
              : _buildNotificationsStep(theme),
        ),
      ),
    );
  }

  Widget _buildLocationStep(ThemeData theme) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Spacer(),
        
        // Icon
        Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withAlpha(25),
            shape: BoxShape.circle,
          ),
          child: Icon(
            _locationDenied ? Icons.warning_amber_rounded : Icons.location_on,
            size: 60,
            color: _locationDenied
                ? theme.colorScheme.error
                : theme.colorScheme.primary,
          ),
        ),
        
        const SizedBox(height: 32),
        
        // Title
        Text(
          _locationDenied
              ? 'Ubicación no permitida'
              : 'Necesitamos tu ubicación',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
          textAlign: TextAlign.center,
        ),
        
        const SizedBox(height: 16),
        
        // Description
        Text(
          _locationDenied
              ? 'Sin acceso a tu ubicación, no podemos conectarte con conductores ni mostrarte el mapa.\n\nPor favor, habilítala en los ajustes de tu dispositivo.'
              : 'Para conectarte con conductores cercanos y mostrarte el mapa en tiempo real.\n\nEsta app no puede funcionar sin acceso a tu ubicación.',
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.textTheme.bodySmall?.color,
          ),
          textAlign: TextAlign.center,
        ),
        
        const Spacer(),
        
        // Action buttons
        if (_locationDenied) ...[
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _openSettings,
              child: const Text('IR A AJUSTES'),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: _requestLocationPermission,
              child: const Text('REINTENTAR'),
            ),
          ),
        ] else
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _requestLocationPermission,
              child: const Text('PERMITIR UBICACIÓN'),
            ),
          ),
        
        const SizedBox(height: 32),
      ],
    );
  }

  Widget _buildNotificationsStep(ThemeData theme) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Spacer(),
        
        // Icon
        Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withAlpha(25),
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.notifications_active,
            size: 60,
            color: theme.colorScheme.primary,
          ),
        ),
        
        const SizedBox(height: 32),
        
        // Title
        Text(
          'Activa las notificaciones',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
          textAlign: TextAlign.center,
        ),
        
        const SizedBox(height: 16),
        
        // Description with bullet points
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Te avisaremos cuando:',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.textTheme.bodySmall?.color,
              ),
            ),
            const SizedBox(height: 12),
            _buildBulletPoint('Tu conductor esté por llegar', theme),
            _buildBulletPoint('Haya promociones especiales', theme),
            _buildBulletPoint('Tu viaje haya finalizado', theme),
          ],
        ),
        
        const Spacer(),
        
        // Action buttons
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _requestNotificationsPermission,
            child: const Text('ACTIVAR NOTIFICACIONES'),
          ),
        ),
        
        const SizedBox(height: 12),
        
        SizedBox(
          width: double.infinity,
          child: TextButton(
            onPressed: _skipNotifications,
            child: const Text('AHORA NO'),
          ),
        ),
        
        const SizedBox(height: 8),
        
        Text(
          '(No recibirás alertas del viaje)',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.error.withAlpha(180),
          ),
        ),
        
        const SizedBox(height: 32),
      ],
    );
  }

  Widget _buildBulletPoint(String text, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.only(left: 16, bottom: 8),
      child: Row(
        children: [
          Icon(
            Icons.check_circle,
            size: 20,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}
