/// Permissions Gate Widget
/// 
/// A wrapper widget that checks if critical permissions are granted
/// before showing its child. If not, redirects to the permissions screen.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/permissions_provider.dart';

/// Widget that gates access to protected content based on permissions
class PermissionsGate extends ConsumerStatefulWidget {
  final Widget child;

  const PermissionsGate({
    super.key,
    required this.child,
  });

  @override
  ConsumerState<PermissionsGate> createState() => _PermissionsGateState();
}

class _PermissionsGateState extends ConsumerState<PermissionsGate> {
  bool _hasChecked = false;

  @override
  void initState() {
    super.initState();
    _checkPermissions();
  }

  Future<void> _checkPermissions() async {
    await ref.read(permissionsProvider.notifier).checkAllPermissions();
    setState(() => _hasChecked = true);
  }

  @override
  Widget build(BuildContext context) {
    final permissionsState = ref.watch(permissionsProvider);

    // Show loading while checking
    if (!_hasChecked || permissionsState.isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    // If critical permissions not granted, redirect
    if (!permissionsState.allCriticalPermissionsGranted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          context.go('/permissions');
        }
      });
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    // Permissions granted, show child
    return widget.child;
  }
}
