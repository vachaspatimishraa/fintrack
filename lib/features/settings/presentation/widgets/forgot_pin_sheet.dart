import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fintrack/core/constants/colors.dart';
import 'package:fintrack/features/auth/presentation/controllers/auth_controller.dart';
import 'package:fintrack/features/settings/presentation/controllers/settings_controller.dart';
import 'package:fintrack/features/settings/presentation/widgets/pin_pad_widget.dart';
import 'package:fintrack/features/settings/providers/security_provider.dart';

/// Displays a freshly generated 12-character Recovery Code with a copy action.
class RecoveryCodeDialog extends StatefulWidget {
  final String recoveryCode;

  const RecoveryCodeDialog({super.key, required this.recoveryCode});

  static Future<void> show(BuildContext context, String recoveryCode) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => RecoveryCodeDialog(recoveryCode: recoveryCode),
    );
  }

  @override
  State<RecoveryCodeDialog> createState() => _RecoveryCodeDialogState();
}

class _RecoveryCodeDialogState extends State<RecoveryCodeDialog> {
  bool _copied = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.key_rounded, color: AppColors.primary, size: 22),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Save Recovery Code',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'If you ever forget your App PIN, you can use this backup code to reset it offline. Store it somewhere safe — it will not be shown again.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.4),
              ),
            ),
            child: SelectableText(
              widget.recoveryCode,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(
                fontFamily: 'monospace',
                fontWeight: FontWeight.bold,
                letterSpacing: 2.0,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: widget.recoveryCode));
              if (!mounted) return;
              setState(() => _copied = true);
            },
            icon: Icon(_copied ? Icons.check_rounded : Icons.copy_rounded, size: 18),
            label: Text(_copied ? 'Copied to Clipboard' : 'Copy Recovery Code'),
          ),
        ],
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text("I've Saved It"),
        ),
      ],
    );
  }
}

/// Modal bottom sheet to configure a Security Question backup for Forgot PIN.
class SecurityQuestionSetupSheet extends ConsumerStatefulWidget {
  const SecurityQuestionSetupSheet({super.key});

  static Future<bool> show(BuildContext context) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => const SecurityQuestionSetupSheet(),
    );
    return saved ?? false;
  }

  @override
  ConsumerState<SecurityQuestionSetupSheet> createState() =>
      _SecurityQuestionSetupSheetState();
}

class _SecurityQuestionSetupSheetState
    extends ConsumerState<SecurityQuestionSetupSheet> {
  static const List<String> _presets = [
    'What was the name of your first school?',
    'In what city were you born?',
    'What was the name of your first pet?',
    'What is your favorite childhood book?',
    'Custom question...',
  ];

  String _selectedPreset = _presets.first;
  final _customQuestionCtrl = TextEditingController();
  final _answerCtrl = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _customQuestionCtrl.dispose();
    _answerCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final question = _selectedPreset == _presets.last
        ? _customQuestionCtrl.text.trim()
        : _selectedPreset;
    final answer = _answerCtrl.text.trim();

    if (question.isEmpty) {
      setState(() => _error = 'Please enter a security question.');
      return;
    }
    if (answer.length < 2) {
      setState(() => _error = 'Please enter an answer (at least 2 characters).');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await ref.read(settingsControllerProvider).setSecurityQuestion(question, answer);
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Failed to save security question.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(24, 8, 24, 24 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Security Question Backup',
              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              'Use a memorable question to reset your PIN if you forget it offline.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            DropdownButtonFormField<String>(
              initialValue: _selectedPreset,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: 'Security Question',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
              items: _presets
                  .map((q) => DropdownMenuItem(value: q, child: Text(q, overflow: TextOverflow.ellipsis)))
                  .toList(),
              onChanged: (val) {
                if (val != null) setState(() => _selectedPreset = val);
              },
            ),
            if (_selectedPreset == _presets.last) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _customQuestionCtrl,
                decoration: InputDecoration(
                  labelText: 'Your Custom Question',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: _answerCtrl,
              decoration: InputDecoration(
                labelText: 'Answer (case-insensitive)',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _save(),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: TextStyle(color: theme.colorScheme.error, fontSize: 13),
              ),
            ],
            const SizedBox(height: 20),
            SizedBox(
              height: 52,
              child: FilledButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Save Security Question'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _RecoveryMethod { chooser, recoveryCode, securityQuestion, setNewPin }

/// Modal bottom sheet allowing the user to recover from a forgotten App PIN
/// using their Recovery Code, Security Question, or Google Account.
class ForgotPinSheet extends ConsumerStatefulWidget {
  const ForgotPinSheet({super.key});

  static Future<bool> show(BuildContext context) async {
    final recovered = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => const ForgotPinSheet(),
    );
    return recovered ?? false;
  }

  @override
  ConsumerState<ForgotPinSheet> createState() => _ForgotPinSheetState();
}

class _ForgotPinSheetState extends ConsumerState<ForgotPinSheet> {
  _RecoveryMethod _step = _RecoveryMethod.chooser;
  bool _loadingMeta = true;
  bool _hasRecoveryKey = false;
  String? _securityQuestion;
  bool _isBusy = false;
  String? _error;

  final _codeCtrl = TextEditingController();
  final _answerCtrl = TextEditingController();
  final _pinPadKey = GlobalKey<PinPadWidgetState>();
  String? _firstNewPin;

  @override
  void initState() {
    super.initState();
    _loadBackupOptions();
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    _answerCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadBackupOptions() async {
    final ctrl = ref.read(settingsControllerProvider);
    final hasKey = await ctrl.hasRecoveryKey();
    final question = await ctrl.getSecurityQuestion();
    if (!mounted) return;
    setState(() {
      _hasRecoveryKey = hasKey;
      _securityQuestion = question;
      _loadingMeta = false;
    });
  }

  Future<void> _verifyCode() async {
    final code = _codeCtrl.text.trim();
    if (code.isEmpty) {
      setState(() => _error = 'Enter your recovery code.');
      return;
    }
    setState(() {
      _isBusy = true;
      _error = null;
    });
    final valid = await ref.read(settingsControllerProvider).verifyRecoveryKey(code);
    if (!mounted) return;
    if (valid) {
      setState(() {
        _isBusy = false;
        _step = _RecoveryMethod.setNewPin;
      });
    } else {
      setState(() {
        _isBusy = false;
        _error = 'Invalid recovery code. Check and try again.';
      });
    }
  }

  Future<void> _verifySecurityAnswer() async {
    final answer = _answerCtrl.text.trim();
    if (answer.isEmpty) {
      setState(() => _error = 'Enter your answer.');
      return;
    }
    setState(() {
      _isBusy = true;
      _error = null;
    });
    final valid = await ref.read(settingsControllerProvider).verifySecurityAnswer(answer);
    if (!mounted) return;
    if (valid) {
      setState(() {
        _isBusy = false;
        _step = _RecoveryMethod.setNewPin;
      });
    } else {
      setState(() {
        _isBusy = false;
        _error = 'Incorrect answer. Please try again.';
      });
    }
  }

  Future<void> _verifyWithGoogle() async {
    setState(() {
      _isBusy = true;
      _error = null;
    });
    try {
      await ref.read(authControllerProvider).loginWithGoogle();
      if (!mounted) return;
      final authState = ref.read(authProvider);
      if (authState.status == AuthStatus.authenticated) {
        setState(() {
          _isBusy = false;
          _step = _RecoveryMethod.setNewPin;
        });
      } else {
        setState(() {
          _isBusy = false;
          _error = 'Google verification was cancelled or failed.';
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isBusy = false;
        _error = 'Unable to verify with Google right now.';
      });
    }
  }

  Future<void> _handleNewPinEntered(String pin) async {
    if (_firstNewPin == null) {
      setState(() {
        _firstNewPin = pin;
        _error = null;
      });
      _pinPadKey.currentState?.clear();
      return;
    }

    if (_firstNewPin == pin) {
      setState(() => _isBusy = true);
      await ref.read(lockProvider.notifier).resetPinDirect(pin);
      if (!mounted) return;
      Navigator.pop(context, true);
    } else {
      setState(() {
        _firstNewPin = null;
        _error = 'PINs did not match. Enter new PIN again.';
      });
      _pinPadKey.currentState?.triggerErrorShake();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authState = ref.watch(authProvider);
    final isGoogleSignedIn = authState.status == AuthStatus.authenticated;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(24, 8, 24, 24 + bottomInset),
      child: SingleChildScrollView(
        child: _loadingMeta
            ? const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator.adaptive()),
              )
            : _buildContent(theme, isGoogleSignedIn, authState.user?.email),
      ),
    );
  }

  Widget _buildContent(ThemeData theme, bool isGoogleSignedIn, String? email) {
    switch (_step) {
      case _RecoveryMethod.chooser:
        final hasAnyOption = _hasRecoveryKey || _securityQuestion != null || isGoogleSignedIn;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.amber.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.lock_reset_rounded, color: AppColors.amber),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Forgot App PIN?',
                        style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        'Choose a backup verification method to reset your PIN',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (_hasRecoveryKey)
              _RecoveryOptionTile(
                icon: Icons.key_rounded,
                color: AppColors.primary,
                title: 'Use Recovery Code',
                subtitle: 'Enter your 12-character FT-XXXX-XXXX code',
                onTap: () => setState(() {
                  _error = null;
                  _step = _RecoveryMethod.recoveryCode;
                }),
              ),
            if (_securityQuestion != null) ...[
              const SizedBox(height: 10),
              _RecoveryOptionTile(
                icon: Icons.quiz_outlined,
                color: AppColors.sky,
                title: 'Answer Security Question',
                subtitle: _securityQuestion!,
                onTap: () => setState(() {
                  _error = null;
                  _step = _RecoveryMethod.securityQuestion;
                }),
              ),
            ],
            if (isGoogleSignedIn) ...[
              const SizedBox(height: 10),
              _RecoveryOptionTile(
                icon: Icons.verified_user_outlined,
                color: AppColors.emerald,
                title: 'Verify with Google Account',
                subtitle: email ?? 'Re-authenticate your Google session',
                onTap: _isBusy ? null : _verifyWithGoogle,
              ),
            ],
            if (!hasAnyOption)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.colorScheme.errorContainer.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  'No backup recovery plan was configured. If you remember your device biometrics, unlock with biometrics and set up a Recovery Code in Settings > Security.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: TextStyle(color: theme.colorScheme.error, fontSize: 13),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        );

      case _RecoveryMethod.recoveryCode:
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildBackHeader('Enter Recovery Code'),
            const SizedBox(height: 12),
            TextField(
              controller: _codeCtrl,
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(
                labelText: 'Recovery Code',
                hintText: 'FT-XXXX-XXXX',
                prefixIcon: const Icon(Icons.key_rounded),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onSubmitted: (_) => _verifyCode(),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: TextStyle(color: theme.colorScheme.error, fontSize: 13)),
            ],
            const SizedBox(height: 18),
            SizedBox(
              height: 52,
              child: FilledButton(
                onPressed: _isBusy ? null : _verifyCode,
                child: _isBusy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Verify Recovery Code'),
              ),
            ),
          ],
        );

      case _RecoveryMethod.securityQuestion:
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildBackHeader('Answer Security Question'),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                _securityQuestion ?? '',
                style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _answerCtrl,
              decoration: InputDecoration(
                labelText: 'Your Answer',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onSubmitted: (_) => _verifySecurityAnswer(),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: TextStyle(color: theme.colorScheme.error, fontSize: 13)),
            ],
            const SizedBox(height: 18),
            SizedBox(
              height: 52,
              child: FilledButton(
                onPressed: _isBusy ? null : _verifySecurityAnswer,
                child: _isBusy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Verify Answer'),
              ),
            ),
          ],
        );

      case _RecoveryMethod.setNewPin:
        final isConfirming = _firstNewPin != null;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              isConfirming ? 'Confirm New PIN' : 'Set New 4-Digit PIN',
              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              isConfirming
                  ? 'Re-enter your new PIN to finish recovery'
                  : 'Identity verified. Choose a new 4-digit PIN.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            PinPadWidget(
              key: _pinPadKey,
              disabled: _isBusy,
              errorMessage: _error,
              onChanged: () {
                if (_error != null) setState(() => _error = null);
              },
              onCompleted: _handleNewPinEntered,
            ),
          ],
        );
    }
  }

  Widget _buildBackHeader(String title) {
    return Row(
      children: [
        IconButton(
          onPressed: () => setState(() {
            _error = null;
            _step = _RecoveryMethod.chooser;
          }),
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Back',
        ),
        const SizedBox(width: 4),
        Text(
          title,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}

class _RecoveryOptionTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  const _RecoveryOptionTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 22),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(
          subtitle,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: theme.colorScheme.onSurfaceVariant, fontSize: 12),
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
      ),
    );
  }
}
