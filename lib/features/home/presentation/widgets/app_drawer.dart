import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../transport/presentation/widgets/saved_addresses_manager.dart';

class AppDrawer extends ConsumerWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final user = authState.user;
    final theme = Theme.of(context);

    // Get dynamic top padding (StatusBar/Notch)
    final topPadding = MediaQuery.of(context).padding.top;

    return Drawer(
      // Remove default padding to allow immersive header
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Custom Immersive Header
          Container(
            padding: EdgeInsets.only(
              top: topPadding + 24, // Dynamic Top + Content Padding
              bottom: 24,
              left: 24,
              right: 24,
            ),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary,
              // Optional: Add a subtle gradient or pattern here for "Premium" look
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  theme.colorScheme.primary,
                  theme.colorScheme.primary.withAlpha(
                    200,
                  ), // Slightly lighter/darker
                ],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 32,
                  backgroundColor: theme.colorScheme.primaryContainer,
                  child: Text(
                    (user?.name ?? 'U').substring(0, 1).toUpperCase(),
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  user?.name ?? 'Usuario',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: theme.colorScheme.onPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  user?.email ?? '',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onPrimary.withAlpha(200),
                  ),
                ),
              ],
            ),
          ),

          // Menu Items (Expanded to take available space)
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero, // Remove default padding
              children: [
                ListTile(
                  leading: const Icon(Icons.history_rounded),
                  title: const Text('Mis Viajes'),
                  onTap: () {
                    Navigator.pop(context);
                    // TODO: Navigate to history
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.place_rounded),
                  title: const Text('Mis Direcciones'),
                  onTap: () {
                    Navigator.pop(context);
                    showSavedAddressesManager(context: context);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.payment_rounded),
                  title: const Text('Pagos'),
                  onTap: () {
                    Navigator.pop(context);
                    // TODO: Navigate to payments
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.card_giftcard_rounded),
                  title: const Text('Promociones'),
                  onTap: () {
                    Navigator.pop(context);
                    // TODO: Navigate to promos
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.settings_rounded),
                  title: const Text('Configuración'),
                  onTap: () {
                    Navigator.pop(context);
                    // TODO: Navigate to settings
                  },
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          // Footer (Logout) - Wrapped in SafeArea for dynamic bottom padding
          SafeArea(
            top: false, // Don't duplicate top padding
            bottom: true, // RESPECT THE BOTTOM SYSTEM INSETS (Gestures/Buttons)
            child: ListTile(
              leading: Icon(
                Icons.logout_rounded,
                color: theme.colorScheme.error,
              ),
              title: Text(
                'Cerrar Sesión',
                style: TextStyle(
                  color: theme.colorScheme.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: () async {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Cerrar Sesión'),
                    content: const Text(
                      '¿Estás seguro de que deseas cerrar sesión?',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Cancelar'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context, true),
                        style: TextButton.styleFrom(
                          foregroundColor: theme.colorScheme.error,
                        ),
                        child: const Text('Cerrar Sesión'),
                      ),
                    ],
                  ),
                );

                if (confirmed == true) {
                  if (context.mounted) Navigator.pop(context); // Close drawer
                  await ref.read(authProvider.notifier).logout();
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}
