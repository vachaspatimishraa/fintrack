import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fintrack/core/constants/colors.dart';

/// Premium 4-digit PIN entry keypad with animated dots, shake feedback,
/// optional biometric shortcut, and >= 56dp accessible touch targets.
class PinPadWidget extends StatefulWidget {
  final int pinLength;
  final String? errorMessage;
  final bool disabled;
  final bool showBiometricButton;
  final VoidCallback? onBiometricPressed;
  final ValueChanged<String> onCompleted;
  final VoidCallback? onChanged;

  const PinPadWidget({
    super.key,
    this.pinLength = 4,
    this.errorMessage,
    this.disabled = false,
    this.showBiometricButton = false,
    this.onBiometricPressed,
    required this.onCompleted,
    this.onChanged,
  });

  @override
  State<PinPadWidget> createState() => PinPadWidgetState();
}

class PinPadWidgetState extends State<PinPadWidget>
    with SingleTickerProviderStateMixin {
  String _pin = '';
  late final AnimationController _shakeController;
  late final Animation<double> _shakeAnimation;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _shakeAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0, end: -12), weight: 1),
      TweenSequenceItem(tween: Tween(begin: -12, end: 12), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 12, end: -10), weight: 2),
      TweenSequenceItem(tween: Tween(begin: -10, end: 8), weight: 2),
      TweenSequenceItem(tween: Tween(begin: 8, end: 0), weight: 1),
    ]).animate(
      CurvedAnimation(parent: _shakeController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _shakeController.dispose();
    super.dispose();
  }

  void triggerErrorShake() {
    HapticFeedback.heavyImpact();
    _shakeController.forward(from: 0);
    setState(() {
      _pin = '';
    });
  }

  void clear() {
    setState(() {
      _pin = '';
    });
  }

  void _onDigitTap(String digit) {
    if (widget.disabled || _pin.length >= widget.pinLength) return;
    HapticFeedback.lightImpact();
    setState(() {
      _pin += digit;
    });
    widget.onChanged?.call();
    if (_pin.length == widget.pinLength) {
      final completed = _pin;
      Future.microtask(() => widget.onCompleted(completed));
    }
  }

  void _onBackspace() {
    if (widget.disabled || _pin.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
    });
    widget.onChanged?.call();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasError = widget.errorMessage != null && widget.errorMessage!.isNotEmpty;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _shakeAnimation,
          builder: (context, child) {
            return Transform.translate(
              offset: Offset(_shakeAnimation.value, 0),
              child: child,
            );
          },
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(widget.pinLength, (index) {
              final filled = index < _pin.length;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                curve: Curves.easeOutCubic,
                margin: const EdgeInsets.symmetric(horizontal: 10),
                width: filled ? 18 : 14,
                height: filled ? 18 : 14,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: hasError
                      ? theme.colorScheme.error
                      : filled
                          ? AppColors.primary
                          : Colors.transparent,
                  border: Border.all(
                    color: hasError
                        ? theme.colorScheme.error
                        : filled
                            ? AppColors.primary
                            : theme.colorScheme.outline.withValues(alpha: 0.6),
                    width: 2,
                  ),
                  boxShadow: filled && !hasError
                      ? [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.35),
                            blurRadius: 8,
                            spreadRadius: 1,
                          ),
                        ]
                      : null,
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 22,
          child: hasError
              ? Text(
                  widget.errorMessage!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                )
              : const SizedBox.shrink(),
        ),
        const SizedBox(height: 16),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 300),
          child: Column(
            children: [
              _buildRow(['1', '2', '3']),
              const SizedBox(height: 14),
              _buildRow(['4', '5', '6']),
              const SizedBox(height: 14),
              _buildRow(['7', '8', '9']),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  if (widget.showBiometricButton && widget.onBiometricPressed != null)
                    _KeypadActionButton(
                      icon: Icons.fingerprint_rounded,
                      semanticLabel: 'Unlock with biometrics',
                      color: AppColors.primary,
                      onTap: widget.disabled ? null : widget.onBiometricPressed,
                    )
                  else
                    const SizedBox(width: 68, height: 68),
                  _KeypadDigitButton(
                    digit: '0',
                    disabled: widget.disabled,
                    onTap: () => _onDigitTap('0'),
                  ),
                  _KeypadActionButton(
                    icon: Icons.backspace_outlined,
                    semanticLabel: 'Delete digit',
                    onTap: widget.disabled || _pin.isEmpty ? null : _onBackspace,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRow(List<String> digits) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: digits
          .map(
            (d) => _KeypadDigitButton(
              digit: d,
              disabled: widget.disabled,
              onTap: () => _onDigitTap(d),
            ),
          )
          .toList(),
    );
  }
}

class _KeypadDigitButton extends StatelessWidget {
  final String digit;
  final bool disabled;
  final VoidCallback onTap;

  const _KeypadDigitButton({
    required this.digit,
    required this.disabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Semantics(
      button: true,
      label: 'Digit $digit',
      child: Material(
        color: isDark
            ? theme.colorScheme.surfaceContainerHigh.withValues(alpha: 0.65)
            : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.65),
        shape: const CircleBorder(),
        child: InkWell(
          onTap: disabled ? null : onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 68,
            height: 68,
            child: Center(
              child: Text(
                digit,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: disabled
                      ? theme.colorScheme.onSurface.withValues(alpha: 0.35)
                      : theme.colorScheme.onSurface,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _KeypadActionButton extends StatelessWidget {
  final IconData icon;
  final String semanticLabel;
  final Color? color;
  final VoidCallback? onTap;

  const _KeypadActionButton({
    required this.icon,
    required this.semanticLabel,
    this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      label: semanticLabel,
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 68,
            height: 68,
            child: Center(
              child: Icon(
                icon,
                size: 26,
                color: onTap == null
                    ? theme.colorScheme.onSurface.withValues(alpha: 0.25)
                    : (color ?? theme.colorScheme.onSurfaceVariant),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Modal bottom sheet to create & confirm a 4-digit PIN, or verify an existing PIN.
class PinSetupSheet extends StatefulWidget {
  final String title;
  final String subtitle;
  final bool requireConfirmation;
  final Future<bool> Function(String pin)? onVerify;

  const PinSetupSheet({
    super.key,
    required this.title,
    required this.subtitle,
    this.requireConfirmation = true,
    this.onVerify,
  });

  /// Shows a bottom sheet to create and confirm a new 4-digit PIN.
  static Future<String?> showCreate(
    BuildContext context, {
    String title = 'Create App PIN',
    String subtitle = 'Enter a 4-digit PIN to secure FinTrack',
  }) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => PinSetupSheet(
        title: title,
        subtitle: subtitle,
        requireConfirmation: true,
      ),
    );
  }

  /// Shows a bottom sheet to verify an existing PIN.
  static Future<bool> showVerify(
    BuildContext context, {
    required Future<bool> Function(String pin) onVerify,
    String title = 'Verify Current PIN',
    String subtitle = 'Enter your current 4-digit PIN',
  }) async {
    final res = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => PinSetupSheet(
        title: title,
        subtitle: subtitle,
        requireConfirmation: false,
        onVerify: onVerify,
      ),
    );
    return res != null;
  }

  @override
  State<PinSetupSheet> createState() => _PinSetupSheetState();
}

class _PinSetupSheetState extends State<PinSetupSheet> {
  final _pinPadKey = GlobalKey<PinPadWidgetState>();
  String? _firstPin;
  String? _errorMessage;
  bool _isBusy = false;

  Future<void> _handleCompleted(String pin) async {
    if (widget.onVerify != null) {
      setState(() => _isBusy = true);
      final valid = await widget.onVerify!(pin);
      if (!mounted) return;
      setState(() => _isBusy = false);
      if (valid) {
        Navigator.pop(context, pin);
      } else {
        setState(() => _errorMessage = 'Incorrect PIN. Try again.');
        _pinPadKey.currentState?.triggerErrorShake();
      }
      return;
    }

    if (!widget.requireConfirmation) {
      Navigator.pop(context, pin);
      return;
    }

    if (_firstPin == null) {
      setState(() {
        _firstPin = pin;
        _errorMessage = null;
      });
      _pinPadKey.currentState?.clear();
    } else if (_firstPin == pin) {
      Navigator.pop(context, pin);
    } else {
      setState(() {
        _firstPin = null;
        _errorMessage = 'PINs did not match. Start again.';
      });
      _pinPadKey.currentState?.triggerErrorShake();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isConfirming = widget.requireConfirmation && _firstPin != null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.pin_rounded, color: AppColors.primary),
          ),
          const SizedBox(height: 12),
          Text(
            isConfirming ? 'Confirm Your PIN' : widget.title,
            style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            isConfirming
                ? 'Re-enter your 4-digit PIN to confirm'
                : widget.subtitle,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          PinPadWidget(
            key: _pinPadKey,
            disabled: _isBusy,
            errorMessage: _errorMessage,
            onChanged: () {
              if (_errorMessage != null) {
                setState(() => _errorMessage = null);
              }
            },
            onCompleted: _handleCompleted,
          ),
        ],
      ),
    );
  }
}
