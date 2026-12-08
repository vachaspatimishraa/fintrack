import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fintrack/features/auth/providers/auth_provider.dart';
import 'package:fintrack/features/settings/providers/settings_provider.dart';
import 'package:fintrack/features/settings/domain/entities/settings_entity.dart';
import 'package:fintrack/features/settings/presentation/controllers/settings_controller.dart';
import 'package:fintrack/features/settings/presentation/controllers/backup_controller.dart';
import 'package:fintrack/features/sync/providers/sync_provider.dart';
import 'package:fintrack/features/settings/presentation/screens/backup_history_screen.dart';

import 'package:fintrack/features/settings/presentation/widgets/sync_status_card.dart';

class BackupSettingsScreen extends ConsumerWidget {
  const BackupSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsAsync = ref.watch(settingsProvider);
    final syncState = ref.watch(syncStatusProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Backup & Synchronization'),
      ),
      body: settingsAsync.when(
        data: (settings) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildSectionTitle(context, 'Cloud Synchronization'),
            _buildSyncCard(context, ref, settings, syncState),
            const SizedBox(height: 24),
            _buildSectionTitle(context, 'Backups'),
            _buildBackupCard(context, ref, settings),
            const SizedBox(height: 24),
            _buildSectionTitle(context, 'History & Restore'),
            _buildHistoryCard(context),
            const SizedBox(height: 24),
            _buildSectionTitle(context, 'Data Privacy'),
            _buildDeleteDataCard(context, ref),
            const SizedBox(height: 48),
          ],
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error: $err')),
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.primary,
            ),
      ),
    );
  }

  Widget _buildSyncCard(BuildContext context, WidgetRef ref, SettingsEntity settings, dynamic syncState) {
    return Column(
      children: [
        Card(
          child: SwitchListTile(
            title: const Text('Automatic Cloud Sync'),
            subtitle: const Text('Synchronize financial data with Supabase automatically'),
            secondary: const Icon(Icons.sync),
            value: settings.syncEnabled,
            onChanged: (val) => ref.read(settingsControllerProvider).toggleSync(val),
          ),
        ),
        const SizedBox(height: 8),
        SyncStatusCard(
          isSyncing: syncState.isSyncing,
          lastSyncAt: syncState.lastSyncTime,
          onSyncTap: () => ref.read(backupControllerProvider).triggerCloudSync(),
        ),
      ],
    );
  }

  Widget _buildBackupCard(BuildContext context, WidgetRef ref, dynamic settings) {
    return Card(
      child: Column(
        children: [
          SwitchListTile(
            title: const Text('Automatic Local Backup'),
            subtitle: const Text('Daily backup to local device storage'),
            secondary: const Icon(Icons.backup_outlined),
            value: settings.backupEnabled,
            onChanged: (val) => ref.read(settingsControllerProvider).toggleBackup(val),
          ),
          const Divider(height: 1),
          ListTile(
            title: const Text('Manual Backup'),
            subtitle: const Text('Create a full backup of all data now'),
            trailing: const Icon(Icons.add_to_photos_outlined),
            onTap: () async {
              await ref.read(backupControllerProvider).createManualBackup();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Manual backup created.')));
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryCard(BuildContext context) {
    return Card(
      child: ListTile(
        title: const Text('View Backup History'),
        subtitle: const Text('Restore data from previous local backups'),
        leading: const Icon(Icons.history),
        trailing: const Icon(Icons.chevron_right),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const BackupHistoryScreen()),
          );
        },
      ),
    );
  }

  Widget _buildDeleteDataCard(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Card(
      child: ListTile(
        leading: Icon(Icons.delete_forever_outlined, color: theme.colorScheme.error),
        title: Text(
          'Delete All Financial Data',
          style: TextStyle(
            color: theme.colorScheme.error,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: const Text(
          'Permanently erase local wallets, transactions, budgets, goals, and synced cloud copies.',
        ),
        onTap: () => _confirmDeleteAllData(context, ref),
      ),
    );
  }

  void _confirmDeleteAllData(BuildContext context, WidgetRef ref) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete All Financial Data?'),
        content: const Text(
          'This permanently deletes all wallets, transactions, budgets, goals, and any backed-up cloud records. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () async {
              Navigator.of(dialogContext).pop();
              final userId = ref.read(authProvider).user?.id;
              await ref.read(syncServiceProvider).deleteAllUserData(userId: userId);
              if (userId != null) {
                await ref.read(authProvider.notifier).signOut();
              }
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('All financial data deleted.')),
                );
              }
            },
            child: const Text('Delete Everything'),
          ),
        ],
      ),
    );
  }
}
