import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:fintrack/core/constants/routes.dart';
import 'package:fintrack/features/auth/presentation/controllers/auth_controller.dart';
import 'package:fintrack/features/sync/providers/sync_provider.dart';
import 'package:fintrack/core/utils/translations.dart';

class AppNavigationDrawer extends ConsumerWidget {
  const AppNavigationDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final authController = ref.read(authControllerProvider);
    
    return Drawer(
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topRight: Radius.circular(16),
          bottomRight: Radius.circular(16),
        ),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // User section
            _buildUserSection(context, ref, authState, authController),
            const Divider(height: 1),
            // Menu items
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                children: [
                  _buildMenuItem(
                    context: context,
                    icon: Icon(Icons.receipt_long_outlined, color: Theme.of(context).colorScheme.primary),
                    label: context.translate('transactions'),
                    route: AppRoutes.transactions,
                  ),
                  const SizedBox(height: 6),
                  _buildMenuItem(
                    context: context,
                    icon: Icon(Icons.account_balance_wallet_outlined, color: Theme.of(context).colorScheme.primary),
                    label: context.translate('accounts'),
                    route: AppRoutes.accounts,
                  ),
                  const SizedBox(height: 6),
                  _buildMenuItem(
                    context: context,
                    icon: Icon(Icons.analytics_outlined, color: Theme.of(context).colorScheme.primary),
                    label: 'Analytics',
                    route: AppRoutes.analytics,
                  ),
                  const SizedBox(height: 6),
                  _buildMenuItem(
                    context: context,
                    icon: Icon(Icons.pie_chart_outline, color: Theme.of(context).colorScheme.primary),
                    label: 'Budgets',
                    route: AppRoutes.budgets,
                  ),
                  const SizedBox(height: 6),
                  _buildMenuItem(
                    context: context,
                    icon: Icon(Icons.flag_outlined, color: Theme.of(context).colorScheme.primary),
                    label: 'Goals',
                    route: AppRoutes.goals,
                  ),
                  const SizedBox(height: 6),
                  _buildMenuItem(
                    context: context,
                    icon: Icon(Icons.folder_copy_outlined, color: Theme.of(context).colorScheme.primary),
                    label: 'Export History',
                    route: AppRoutes.reports,
                  ),
                  const Divider(height: 24),
                  _buildMenuItem(
                    context: context,
                    icon: Icon(Icons.settings_outlined, color: Theme.of(context).colorScheme.primary),
                    label: context.translate('settings'),
                    route: AppRoutes.settings,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUserSection(BuildContext context, WidgetRef ref, AuthState authState, AuthController authController) {
    final isLoading = authState.status == AuthStatus.loading;
    final isGuest = authState.status == AuthStatus.guest || authState.status == AuthStatus.unauthenticated || authState.status == AuthStatus.error;
    final theme = Theme.of(context);

    if (isGuest) {
      return InkWell(
        onTap: isLoading ? null : () => authController.loginWithGoogle(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
                radius: 24,
                child: const Icon(Icons.person_outline, size: 28, color: Colors.grey),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.translate('guest_user'),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (isLoading)
                          const SizedBox(
                            width: 12,
                            height: 12,
                            child: CircularProgressIndicator(strokeWidth: 1.5),
                          )
                        else
                          Flexible(
                            child: Text(
                              context.translate('sign_in_with_google'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    } else {
      // Authenticated user
      final user = authState.user;
      final email = user?.email ?? '';
      final name = user?.userMetadata?['display_name'] ?? user?.userMetadata?['full_name'] ?? user?.userMetadata?['name'] ?? 'User';
      final avatarUrl = user?.userMetadata?['avatar_url'] ?? user?.userMetadata?['picture'];

      final syncState = ref.watch(syncStatusProvider);

      final String syncStatusText =
          syncState.isSyncing ? 'Syncing...' : 'Cloud Backup Active';
      final Color syncColor = syncState.isSyncing ? Colors.amber : Colors.green;

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundImage: avatarUrl != null ? NetworkImage(avatarUrl) : null,
                  backgroundColor: theme.colorScheme.primaryContainer,
                  radius: 24,
                  child: avatarUrl == null
                      ? const Icon(Icons.person, size: 28, color: Colors.white)
                      : null,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        email,
                        style: TextStyle(
                          fontSize: 11,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: syncColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  syncStatusText,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.secondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => _showDrawerLogoutConfirmation(context, ref),
                style: FilledButton.styleFrom(
                  backgroundColor: theme.colorScheme.errorContainer,
                  foregroundColor: theme.colorScheme.onErrorContainer,
                  minimumSize: const Size(0, 40),
                ),
                icon: const Icon(Icons.logout, size: 18),
                label: const Text('Logout'),
              ),
            ),
          ],
        ),
      );
    }
  }

  void _showDrawerLogoutConfirmation(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Logout?'),
          content: const Text(
            'Your local data will remain on this device. Cloud synchronization will stop.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error,
                foregroundColor: Theme.of(context).colorScheme.onError,
              ),
              onPressed: () async {
                Navigator.pop(context); // close dialog
                Navigator.pop(context); // close drawer
                await ref.read(authProvider.notifier).signOut();
              },
              child: const Text('Logout'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildMenuItem({
    required BuildContext context,
    required Widget icon,
    required String label,
    required String route,
  }) {
    return ListTile(
      leading: icon,
      title: Text(
        label,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),
      onTap: () {
        Navigator.pop(context);
        context.push(route);
      },
    );
  }
}
