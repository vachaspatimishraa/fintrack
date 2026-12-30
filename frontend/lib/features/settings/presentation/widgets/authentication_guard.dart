import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fintrack/core/constants/colors.dart';
import 'package:fintrack/core/services/biometric_service.dart';
import 'package:fintrack/core/services/screenshot_protection_service.dart';
import 'package:fintrack/core/utils/translations.dart';
import 'package:fintrack/features/auth/providers/auth_provider.dart';
import 'package:fintrack/features/sync/providers/sync_provider.dart';
import 'package:fintrack/features/settings/presentation/widgets/forgot_pin_sheet.dart';
import 'package:fintrack/features/settings/presentation/widgets/pin_pad_widget.dart';
import 'package:fintrack/features/settings/providers/security_provider.dart';
import 'package:fintrack/features/settings/providers/settings_provider.dart';

class AuthenticationGuard extends ConsumerStatefulWidget {
  final Widget child;

  const AuthenticationGuard({super.key, required this.child});

  @override
  ConsumerState<AuthenticationGuard> createState() => _AuthenticationGuardState();
}

class _AuthenticationGuardState extends ConsumerState<AuthenticationGuard>
    with WidgetsBindingObserver {
  bool _isAppBackground = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _applyPrivacySettings();
    _checkInitialLock();
  }

  Future<void> _checkInitialLock() async {
    final settings = await ref.read(settingsRepositoryProvider).loadSettings();
    if (!mounted) return;
    final authState = ref.read(authProvider);
    final isAuthenticated = authState.status == AuthStatus.authenticated ||
        authState.status == AuthStatus.guest;
    if (settings.appLockEnabled && isAuthenticated) {
      ref.read(lockProvider.notifier).lock();
    }
  }

  void _applyPrivacySettings() {
    final settingsAsync = ref.read(settingsProvider);
    settingsAsync.whenData((settings) {
      ScreenshotProtectionService.setEnabled(settings.screenshotProtectionEnabled);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Only blur/lock on true backgrounding (`paused`), never on `inactive`
    // (which fires during system dialogs, share sheets, and biometric prompts).
    final isBackground = state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden;
    if (_isAppBackground != isBackground) {
      setState(() => _isAppBackground = isBackground);
    }
    if (state == AppLifecycleState.paused) {
      ref.read(lockProvider.notifier).handleAppPaused();
    } else if (state == AppLifecycleState.resumed) {
      if (_isAppBackground) {
        setState(() => _isAppBackground = false);
      }
      ref.read(lockProvider.notifier).handleAppResumed();
      if (ref.read(authProvider).status == AuthStatus.authenticated) {
        unawaited(ref.read(syncStatusProvider.notifier).triggerSyncIfDue());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final lockState = ref.watch(lockProvider);
    final currentAuthState = ref.watch(authProvider);
    final isAuthenticated = currentAuthState.status == AuthStatus.authenticated ||
        currentAuthState.status == AuthStatus.guest;

    Widget currentWidget = widget.child;

    if (lockState.appLockEnabled && !lockState.isUnlocked && isAuthenticated) {
      currentWidget = _LockOverlay(
        lockState: lockState,
        onPinCompleted: (pin) => ref.read(lockProvider.notifier).authenticateWithPin(pin),
        onBiometricAuth: () => ref.read(lockProvider.notifier).authenticate(
              context.translate('authenticate_reason'),
            ),
        onDeviceCredentialAuth: () => ref
            .read(lockProvider.notifier)
            .authenticateWithDeviceCredential(
              context.translate('authenticate_reason'),
            ),
      );
    }

    if (_isAppBackground) {
      return Stack(
        textDirection: TextDirection.ltr,
        children: [
          currentWidget,
          Positioned.fill(
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: Container(
                color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.88),
                child: Center(
                  child: Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.lock_rounded,
                      size: 40,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    }

    return currentWidget;
  }
}

class _LockOverlay extends StatefulWidget {
  final AppLockState lockState;
  final Future<bool> Function(String pin) onPinCompleted;
  final Future<bool> Function() onBiometricAuth;
  final Future<bool> Function() onDeviceCredentialAuth;

  const _LockOverlay({
    required this.lockState,
    required this.onPinCompleted,
    required this.onBiometricAuth,
    required this.onDeviceCredentialAuth,
  });

  @override
  State<_LockOverlay> createState() => _LockOverlayState();
}

class _LockOverlayState extends State<_LockOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _scaleAnimation;
  final _pinPadKey = GlobalKey<PinPadWidgetState>();

  bool _biometricsAvailable = false;
  bool _biometricTriggered = false;
  Timer? _lockoutTimer;
  int _remainingLockoutSeconds = 0;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
    _scaleAnimation = Tween<double>(begin: 0.96, end: 1.04).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _pulseController.repeat(reverse: true);
    _syncLockoutTimer();
    _initBiometrics();
  }

  @override
  void didUpdateWidget(covariant _LockOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.lockState.lockoutUntil != widget.lockState.lockoutUntil) {
      _syncLockoutTimer();
    }
  }

  void _syncLockoutTimer() {
    _lockoutTimer?.cancel();
    final until = widget.lockState.lockoutUntil;
    if (until == null || DateTime.now().isAfter(until)) {
      _remainingLockoutSeconds = 0;
      return;
    }
    _remainingLockoutSeconds = until.difference(DateTime.now()).inSeconds + 1;
    _lockoutTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final diff = until.difference(DateTime.now()).inSeconds;
      if (diff <= 0) {
        timer.cancel();
        setState(() => _remainingLockoutSeconds = 0);
      } else {
        setState(() => _remainingLockoutSeconds = diff);
      }
    });
  }

  Future<void> _initBiometrics() async {
    final available = await BiometricService().isBiometricAvailable();
    if (!mounted) return;
    setState(() => _biometricsAvailable = available);

    // Only auto-prompt biometrics in Screen Lock mode (`!hasPin`), and never in a loop.
    final shouldAutoPrompt =
        !_biometricTriggered &&
        !widget.lockState.hasPin &&
        widget.lockState.biometricEnabled &&
        available;

    if (shouldAutoPrompt) {
      _biometricTriggered = true;
      Future.delayed(const Duration(milliseconds: 220), () {
        if (mounted) widget.onBiometricAuth();
      });
    }
  }

  @override
  void dispose() {
    _lockoutTimer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _handlePin(String pin) async {
    final ok = await widget.onPinCompleted(pin);
    if (!ok && mounted) {
      _pinPadKey.currentState?.triggerErrorShake();
    }
  }

  String? _resolveErrorText(BuildContext context) {
    if (_remainingLockoutSeconds > 0) {
      return 'Too many attempts. Try again in ${_remainingLockoutSeconds}s';
    }
    final err = widget.lockState.error;
    if (err == null) return null;
    if (err == 'incorrect_pin') {
      final remaining = 5 - widget.lockState.failedAttempts;
      return 'Incorrect PIN ($remaining ${remaining == 1 ? 'attempt' : 'attempts'} left)';
    }
    if (err == 'too_many_attempts') {
      return 'Too many attempts. Please wait a moment.';
    }
    if (err == 'auth_canceled') {
      return widget.lockState.hasPin
          ? 'Biometric canceled. Enter your App PIN.'
          : 'Biometric canceled. Use your screen password/PIN below or try again.';
    }
    return context.translate('auth_failed');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final hasPin = widget.lockState.hasPin;
    final showBiometricShortcut =
        _biometricsAvailable && widget.lockState.biometricEnabled;
    final errorText = _resolveErrorText(context);

    return PopScope(
      canPop: false,
      child: ScaffoldMessenger(
        child: Navigator(
          onGenerateRoute: (_) => MaterialPageRoute<void>(
            builder: (navContext) => Scaffold(
              body: Container(
                width: double.infinity,
                height: double.infinity,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: isDark
                        ? [
                            const Color(0xFF0A1612),
                            theme.colorScheme.surface,
                          ]
                        : [
                            AppColors.primary.withValues(alpha: 0.08),
                            theme.colorScheme.surface,
                          ],
                  ),
                ),
                child: SafeArea(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 20,
                        ),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight - 40,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                children: [
                                  const SizedBox(height: 12),
                                  ScaleTransition(
                                    scale: _scaleAnimation,
                                    child: Container(
                                      width: 72,
                                      height: 72,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: AppColors.primary.withValues(alpha: 0.14),
                                        border: Border.all(
                                          color: AppColors.primary.withValues(alpha: 0.35),
                                          width: 1.5,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: AppColors.primary.withValues(alpha: 0.18),
                                            blurRadius: 24,
                                            spreadRadius: 2,
                                          ),
                                        ],
                                      ),
                                      child: Icon(
                                        hasPin
                                            ? Icons.lock_rounded
                                            : (_biometricsAvailable
                                                ? Icons.fingerprint_rounded
                                                : Icons.shield_outlined),
                                        size: 34,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'FinTrack Locked',
                                    style: theme.textTheme.headlineSmall?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: -0.5,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    hasPin
                                        ? 'Enter your 4-digit PIN to unlock'
                                        : navContext.translate('authenticate_to_continue'),
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                              if (hasPin) ...[
                                const SizedBox(height: 20),
                                PinPadWidget(
                                  key: _pinPadKey,
                                  disabled: _remainingLockoutSeconds > 0 ||
                                      widget.lockState.authenticationInProgress,
                                  errorMessage: errorText,
                                  showBiometricButton: showBiometricShortcut,
                                  onBiometricPressed: widget.onBiometricAuth,
                                  onCompleted: _handlePin,
                                ),
                                const SizedBox(height: 12),
                                TextButton.icon(
                                  onPressed: () async {
                                    final messenger = ScaffoldMessenger.of(navContext);
                                    final recovered = await ForgotPinSheet.show(navContext);
                                    if (recovered && mounted) {
                                      messenger.showSnackBar(
                                        const SnackBar(
                                          content: Text('PIN reset successfully. Welcome back!'),
                                          behavior: SnackBarBehavior.floating,
                                        ),
                                      );
                                    }
                                  },
                                  icon: const Icon(Icons.lock_reset_rounded, size: 18),
                                  label: const Text('Forgot PIN?'),
                                ),
                              ] else ...[
                                Column(
                                  children: [
                                    if (errorText != null) ...[
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 10,
                                        ),
                                        decoration: BoxDecoration(
                                          color: theme.colorScheme.errorContainer
                                              .withValues(alpha: 0.6),
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Text(
                                          errorText,
                                          style: TextStyle(
                                            color: theme.colorScheme.onErrorContainer,
                                            fontWeight: FontWeight.w600,
                                          ),
                                          textAlign: TextAlign.center,
                                        ),
                                      ),
                                      const SizedBox(height: 20),
                                    ],
                                    SizedBox(
                                      width: double.infinity,
                                      height: 54,
                                      child: FilledButton.icon(
                                        onPressed: widget.onBiometricAuth,
                                        style: FilledButton.styleFrom(
                                          backgroundColor: AppColors.primary,
                                          foregroundColor: Colors.white,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(14),
                                          ),
                                        ),
                                        icon: Icon(
                                          _biometricsAvailable
                                              ? Icons.fingerprint_rounded
                                              : Icons.security_rounded,
                                        ),
                                        label: Text(
                                          widget.lockState.error != null
                                              ? 'Try Biometric Again'
                                              : 'Unlock with Biometric',
                                          maxLines: 1,
                                          softWrap: false,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    SizedBox(
                                      width: double.infinity,
                                      height: 50,
                                      child: OutlinedButton.icon(
                                        onPressed: widget.onDeviceCredentialAuth,
                                        style: OutlinedButton.styleFrom(
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(14),
                                          ),
                                        ),
                                        icon: const Icon(Icons.password_rounded),
                                        label: const Text(
                                          'Use Screen PIN / Password',
                                          maxLines: 1,
                                          softWrap: false,
                                          style: TextStyle(fontWeight: FontWeight.w600),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
