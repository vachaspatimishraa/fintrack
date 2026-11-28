import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fintrack/features/settings/providers/about_provider.dart';
import 'package:fintrack/core/utils/translations.dart';
import 'package:fintrack/features/settings/presentation/controllers/developer_controller.dart';
import 'package:fintrack/features/settings/providers/settings_provider.dart';

class AboutScreen extends ConsumerStatefulWidget {
  const AboutScreen({super.key});

  @override
  ConsumerState<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends ConsumerState<AboutScreen> {
  int _tapCount = 0;

  void _handleTap() {
    final settingsAsync = ref.read(settingsProvider);
    settingsAsync.whenData((settings) {
      if (settings.developerModeEnabled) return;

      setState(() => _tapCount++);
      if (_tapCount >= 7) {
        ref.read(developerControllerProvider).enableDevMode();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Developer Mode Enabled!')),
        );
        setState(() => _tapCount = 0);
      } else if (_tapCount > 3) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('You are ${7 - _tapCount} steps away from being a developer.')),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final appInfoAsync = ref.watch(appInformationProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(context.translate('about_fintrack')),
      ),
      body: appInfoAsync.when(
        data: (info) => ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
            const SizedBox(height: 24),
            Center(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Image.asset(
                  'assets/images/logo.png',
                  height: 88,
                  width: 88,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: Text(
                info.appName,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ),
            const SizedBox(height: 4),
            Center(
              child: Text(
                context.translate('personal_finance_manager'),
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'by Elvyntra',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
            ),
            const SizedBox(height: 28),
            GestureDetector(
              onTap: _handleTap,
              child: _buildVersionCard(context, info),
            ),
            const SizedBox(height: 16),
            _buildDeveloperCard(context),
            const SizedBox(height: 16),
            _buildLegalCard(context, ref),
            const SizedBox(height: 40),
            Center(
              child: Text(
                '© 2026 Elvyntra',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
            ),
          ],
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error: $err')),
      ),
    );
  }

  Widget _buildVersionCard(BuildContext context, dynamic info) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            _buildInfoRow(context.translate('version'), info.version),
            const Divider(height: 24),
            _buildInfoRow('Build', info.buildNumber),
          ],
        ),
      ),
    );
  }

  Widget _buildDeveloperCard(BuildContext context) {
    return Card(
      child: Column(
        children: [
          const ListTile(
            leading: Icon(Icons.apartment_outlined),
            title: Text('Developed by'),
            subtitle: Text('Elvyntra'),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.language),
            title: const Text('Github'),
            subtitle: const Text('github.com/vachaspatimshraa'),
            trailing: const Icon(Icons.copy_outlined, size: 18),
            onTap: () => _copyValue(
              context,
              'https://github.com/vachaspatimshraa',
              'GitHub URL copied',
            ),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.email_outlined),
            title: const Text('Support'),
            subtitle: const Text('vachaspatimishra@outlook.in'),
            trailing: const Icon(Icons.copy_outlined, size: 18),
            onTap: () => _copyValue(
              context,
              'vachaspatimishra@outlook.in',
              'Support email copied',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLegalCard(BuildContext context, WidgetRef ref) {
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: const Text('Privacy Policy'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              final policy = await ref.read(privacyPolicyProvider.future);
              if (context.mounted) {
                _showLegalDialog(context, 'Privacy Policy', policy);
              }
            },
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.description_outlined),
            title: const Text('Terms of Service'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              final terms = await ref.read(termsOfServiceProvider.future);
              if (context.mounted) {
                _showLegalDialog(context, 'Terms of Service', terms);
              }
            },
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.new_releases_outlined),
            title: const Text('Release Notes'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              final notes = await ref.read(releaseNotesProvider.future);
              if (context.mounted) {
                final formatted = notes
                    .map(
                      (n) =>
                          'v${n['version'] ?? ''} (${n['date'] ?? ''})\n${n['notes'] ?? ''}',
                    )
                    .join('\n\n');
                _showLegalDialog(context, 'Release Notes', formatted);
              }
            },
          ),
        ],
      ),
    );
  }

  Future<void> _copyValue(
    BuildContext context,
    String value,
    String message,
  ) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  void _showLegalDialog(BuildContext context, String title, String content) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: Text(content)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: Colors.grey)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
      ],
    );
  }
}
