import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fintrack/core/constants/colors.dart';
import 'package:fintrack/core/services/biometric_service.dart';
import 'package:fintrack/core/services/screenshot_protection_service.dart';
import 'package:fintrack/core/utils/translations.dart';
import 'package:fintrack/features/auth/presentation/controllers/auth_controller.dart';
import 'package:fintrack/features/settings/domain/entities/settings_entity.dart';
import 'package:fintrack/features/settings/presentation/controllers/settings_controller.dart';
import 'package:fintrack/features/settings/presentation/widgets/forgot_pin_sheet.dart';
import 'package:fintrack/features/settings/presentation/widgets/pin_pad_widget.dart';
import 'package:fintrack/features/settings/providers/security_provider.dart';
import 'package:fintrack/features/settings/providers/settings_provider.dart';

class SecuritySettingsScreen extends ConsumerStatefulWidget {
  const SecuritySettingsScreen({super.key});

  @override
  ConsumerState<SecuritySettingsScreen> createState() =>
      _SecuritySettingsScreenState();
}

class _SecuritySettingsScreenState
    extends ConsumerState<SecuritySettingsScreen> {
  bool _biometricsAvailable = false;
  bool _hasRecoveryCode = false;
  String? _securityQuestion;

  @override
  void initState() {
    super.initState();
    _loadSecurityMeta();
  }

  Future<void> _loadSecurityMeta() async {
    final bioAvailable = await BiometricService().isBiometricAvailable();
    final ctrl = ref.read(settingsControllerProvider);
    final hasCode = await ctrl.hasRecoveryKey();
    final question = await ctrl.getSecurityQuestion();
    if (!mounted) return;
    setState(() {
      _biometricsAvailable = bioAvailable;
      _hasRecoveryCode = hasCode;
      _securityQuestion = question;
    });
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(settingsProvider);
    final authState = ref.watch(authProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(context.translate('security')),
      ),
      body: settingsAsync.when(
        data: (settings) => ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
            _buildStatusBanner(settings),
            const SizedBox(height: 20),
            _buildSectionHeader(context.translate('app_lock').toUpperCase()),
            _buildAppLockCard(settings),
            if (settings.appLockEnabled) ...[
              const SizedBox(height: 20),
              _buildSectionHeader('AUTHENTICATION METHODS'),
              _buildAuthMethodsCard(settings),
            ],
            if (settings.appLockEnabled || settings.hasPin) ...[
              const SizedBox(height: 20),
              _buildSectionHeader('BACKUP PLAN & RECOVERY'),
              _buildBackupPlanCard(settings, authState),
            ],
            const SizedBox(height: 20),
            _buildSectionHeader('PRIVACY & SCREEN PROTECTION'),
            _buildPrivacyCard(settings),
            const SizedBox(height: 48),
          ],
        ),
        loading: () => const Center(child: CircularProgressIndicator.adaptive()),
        error: (err, _) =>
            Center(child: Text('${context.translate('error')}: $err')),
      ),
    );
  }

  Widget _buildStatusBanner(SettingsEntity settings) {
    final theme = Theme.of(context);
    final isProtected = settings.appLockEnabled;
    final accent = isProtected ? AppColors.primary : AppColors.amber;

    final String statusSubtitle;
    if (!isProtected) {
      statusSubtitle = 'Turn on one lock mode to protect your financial data';
    } else if (settings.hasPin) {
      statusSubtitle = 'App Lock (4-digit PIN) is active';
    } else {
      statusSubtitle = 'Screen Lock (Device Biometric / Password) is active';
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accent.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isProtected ? Icons.verified_user_rounded : Icons.shield_outlined,
              color: accent,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isProtected ? 'App Lock Active' : 'App Lock Disabled',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  statusSubtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 10),
      child: Text(
        title,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
              letterSpacing: 1.1,
            ),
      ),
    );
  }

  String _currentLockMode(SettingsEntity settings) {
    if (!settings.appLockEnabled) return 'off';
    return settings.hasPin ? 'app_pin' : 'screen_lock';
  }

  Widget _buildAppLockCard(SettingsEntity settings) {
    final theme = Theme.of(context);
    final mode = _currentLockMode(settings);
    return Card(
      child: Column(
        children: [
          RadioListTile<String>(
            value: 'off',
            groupValue: mode,
            activeColor: AppColors.primary,
            title: const Text('Off', style: TextStyle(fontWeight: FontWeight.w600)),
            subtitle: const Text('No lock required when opening FinTrack'),
            secondary: _leadingIcon(Icons.lock_open_rounded, AppColors.slate),
            onChanged: (_) => _disableAppLock(settings),
          ),
          const Divider(height: 1),
          RadioListTile<String>(
            value: 'app_pin',
            groupValue: mode,
            activeColor: AppColors.primary,
            title: const Text('App Lock (4-Digit PIN)', style: TextStyle(fontWeight: FontWeight.w600)),
            subtitle: const Text('Use only a dedicated FinTrack PIN'),
            secondary: _leadingIcon(Icons.pin_rounded, AppColors.primary),
            onChanged: (_) => _selectAppPinLock(settings),
          ),
          const Divider(height: 1),
          RadioListTile<String>(
            value: 'screen_lock',
            groupValue: mode,
            activeColor: AppColors.primary,
            title: const Text('Screen Lock (Biometric / Password)', style: TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(
              _biometricsAvailable
                  ? 'Use only your phone lock (biometric with cancel → password fallback)'
                  : 'Use your device PIN, pattern, or password',
            ),
            secondary: _leadingIcon(Icons.fingerprint_rounded, AppColors.sky),
            onChanged: (_) => _selectScreenLock(settings),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeInOut,
            child: settings.appLockEnabled
                ? Column(
                    children: [
                      const Divider(height: 1),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.translate('lock_timeout'),
                              style: theme.textTheme.labelLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _buildTimeoutChip('immediately', context.translate('require_auth_immediately'), settings.sessionTimeout),
                                _buildTimeoutChip('1_min', context.translate('require_auth_1_min'), settings.sessionTimeout),
                                _buildTimeoutChip('5_min', context.translate('require_auth_5_min'), settings.sessionTimeout),
                                _buildTimeoutChip('15_min', context.translate('require_auth_15_min'), settings.sessionTimeout),
                                _buildTimeoutChip('30_min', '30 minutes', settings.sessionTimeout),
                                _buildTimeoutChip('never', 'Never', settings.sessionTimeout),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  Widget _buildAuthMethodsCard(SettingsEntity settings) {
    if (!settings.hasPin) {
      return Card(
        child: ListTile(
          leading: _leadingIcon(Icons.fingerprint_rounded, AppColors.sky),
          title: const Text('Screen Lock Active', style: TextStyle(fontWeight: FontWeight.w600)),
          subtitle: const Text('Cancel biometric anytime to unlock with your phone PIN or password.'),
        ),
      );
    }
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: _leadingIcon(Icons.pin_rounded, AppColors.primary),
            title: const Text('Change App PIN', style: TextStyle(fontWeight: FontWeight.w600)),
            subtitle: const Text('Only App PIN is active (Screen Lock is off)'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => _handleSetOrChangePin(settings),
          ),
        ],
      ),
    );
  }

  Widget _buildBackupPlanCard(SettingsEntity settings, AuthState authState) {
    final isGoogleSignedIn = authState.status == AuthStatus.authenticated;
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: _leadingIcon(Icons.key_rounded, AppColors.amber),
            title: const Text(
              'Recovery Code',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              _hasRecoveryCode
                  ? 'Backup code active • Tap to regenerate'
                  : 'Generate a one-time backup code for Forgot PIN',
            ),
            trailing: _statusPill(
              _hasRecoveryCode ? 'Configured' : 'Recommended',
              _hasRecoveryCode ? AppColors.emerald : AppColors.amber,
            ),
            onTap: _generateRecoveryCode,
          ),
          const Divider(height: 1),
          ListTile(
            leading: _leadingIcon(Icons.quiz_outlined, AppColors.sky),
            title: const Text(
              'Security Question',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              _securityQuestion ?? 'Set a personal question to reset PIN offline',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: _statusPill(
              _securityQuestion != null ? 'Configured' : 'Set Up',
              _securityQuestion != null ? AppColors.emerald : AppColors.slate,
            ),
            onTap: _setupSecurityQuestion,
          ),
          if (isGoogleSignedIn) ...[
            const Divider(height: 1),
            ListTile(
              leading: _leadingIcon(Icons.verified_user_outlined, AppColors.emerald),
              title: const Text(
                'Google Account Recovery',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(authState.user?.email ?? 'Linked account'),
              trailing: _statusPill('Active', AppColors.emerald),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPrivacyCard(SettingsEntity settings) {
    return Card(
      child: Column(
        children: [
          SwitchListTile.adaptive(
            secondary: _leadingIcon(Icons.screenshot_monitor_outlined, AppColors.sky),
            title: const Text(
              'Screenshot Protection',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: const Text('Block screenshots and app-switcher previews'),
            value: settings.screenshotProtectionEnabled,
            onChanged: (val) async {
              await ref
                  .read(settingsControllerProvider)
                  .toggleScreenshotProtection(val);
              await ScreenshotProtectionService.setEnabled(val);
            },
          ),
          const Divider(height: 1),
          SwitchListTile.adaptive(
            secondary: _leadingIcon(Icons.visibility_off_outlined, AppColors.amber),
            title: const Text(
              'Hide Dashboard Amounts',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: const Text('Mask sensitive balances on home dashboard'),
            value: settings.hideDashboardAmounts,
            onChanged: (val) {
              ref
                  .read(settingsControllerProvider)
                  .toggleHideDashboardAmounts(val);
            },
          ),
        ],
      ),
    );
  }

  Widget _leadingIcon(IconData icon, Color color) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: color, size: 21),
    );
  }

  Widget _statusPill(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  Widget _buildTimeoutChip(String value, String label, String current) {
    final isSelected = value == current;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        if (selected) {
          ref.read(settingsControllerProvider).updateSessionTimeout(value);
        }
      },
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        color: isSelected ? Colors.white : null,
      ),
      selectedColor: AppColors.primary,
    );
  }

  Future<void> _selectAppPinLock(SettingsEntity settings) async {
    final ctrl = ref.read(settingsControllerProvider);
    if (!settings.hasPin) {
      final newPin = await PinSetupSheet.showCreate(context);
      if (newPin == null || !mounted) return;
      await ctrl.setPin(newPin);
      if (!_hasRecoveryCode && mounted) {
        final code = await ctrl.generateRecoveryKey();
        if (mounted) {
          setState(() => _hasRecoveryCode = true);
          await RecoveryCodeDialog.show(context, code);
        }
      }
    }
    // Mutually exclusive: App PIN ON, Screen Lock / Biometric OFF.
    await ctrl.toggleBiometricEnabled(false);
    await ctrl.toggleAppLock(true);
    await ref.read(lockProvider.notifier).unlock();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('App Lock (PIN) enabled. Screen Lock is turned off.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _selectScreenLock(SettingsEntity settings) async {
    final ctrl = ref.read(settingsControllerProvider);
    if (settings.hasPin) {
      final verified = await PinSetupSheet.showVerify(
        context,
        title: 'Switch to Screen Lock',
        subtitle: 'Verify your current App PIN to switch modes',
        onVerify: ctrl.verifyPin,
      );
      if (!verified || !mounted) return;
      await ctrl.removePin();
    }
    final verifiedDevice = await BiometricService().authenticate(
      reason: 'Confirm your device screen lock to enable Screen Lock',
      biometricEnabled: _biometricsAvailable,
    );
    if (!verifiedDevice) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Screen lock verification canceled or unavailable.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }
    // Mutually exclusive: Screen Lock ON, App PIN removed.
    await ctrl.toggleBiometricEnabled(true);
    await ctrl.toggleAppLock(true);
    await ref.read(lockProvider.notifier).unlock();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Screen Lock enabled. App PIN lock is turned off.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _disableAppLock(SettingsEntity settings) async {
    final ctrl = ref.read(settingsControllerProvider);
    if (settings.hasPin) {
      final verified = await PinSetupSheet.showVerify(
        context,
        title: 'Turn Off Lock',
        subtitle: 'Enter your current PIN to turn off App Lock',
        onVerify: ctrl.verifyPin,
      );
      if (!verified || !mounted) return;
    }

    await ctrl.toggleBiometricEnabled(false);
    await ctrl.toggleAppLock(false);
    await ref.read(lockProvider.notifier).unlock();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lock disabled'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _handleSetOrChangePin(SettingsEntity settings) async {
    final ctrl = ref.read(settingsControllerProvider);
    if (settings.hasPin) {
      final verified = await PinSetupSheet.showVerify(
        context,
        onVerify: ctrl.verifyPin,
      );
      if (!verified || !mounted) return;
    }

    final newPin = await PinSetupSheet.showCreate(
      context,
      title: settings.hasPin ? 'Set New PIN' : 'Create App PIN',
    );
    if (newPin == null || !mounted) return;
    await ctrl.setPin(newPin);

    if (!_hasRecoveryCode && mounted) {
      final code = await ctrl.generateRecoveryKey();
      if (mounted) {
        setState(() => _hasRecoveryCode = true);
        await RecoveryCodeDialog.show(context, code);
      }
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('App PIN updated'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _generateRecoveryCode() async {
    final ctrl = ref.read(settingsControllerProvider);
    final settings = ref.read(settingsProvider).valueOrNull;
    if (settings?.hasPin == true && _hasRecoveryCode) {
      final verified = await PinSetupSheet.showVerify(
        context,
        title: 'Regenerate Recovery Code',
        subtitle: 'Verify your PIN before generating a new code',
        onVerify: ctrl.verifyPin,
      );
      if (!verified || !mounted) return;
    }

    final code = await ctrl.generateRecoveryKey();
    if (!mounted) return;
    setState(() => _hasRecoveryCode = true);
    await RecoveryCodeDialog.show(context, code);
  }

  Future<void> _setupSecurityQuestion() async {
    final ctrl = ref.read(settingsControllerProvider);
    final settings = ref.read(settingsProvider).valueOrNull;
    if (settings?.hasPin == true && _securityQuestion != null) {
      final verified = await PinSetupSheet.showVerify(
        context,
        title: 'Update Security Question',
        subtitle: 'Verify your PIN to update your security question',
        onVerify: ctrl.verifyPin,
      );
      if (!verified || !mounted) return;
    }

    final saved = await SecurityQuestionSetupSheet.show(context);
    if (saved && mounted) {
      final q = await ctrl.getSecurityQuestion();
      if (!mounted) return;
      setState(() => _securityQuestion = q);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Security question saved'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }
}
