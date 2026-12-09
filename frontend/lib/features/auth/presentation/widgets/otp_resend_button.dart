import 'dart:async';
import 'package:flutter/material.dart';

/// Default 2.5-minute cooldown between consecutive OTP email requests.
const int kOtpResendCooldownSeconds = 150;

/// Manages the resend countdown state for OTP actions cleanly across screens.
class OtpResendCooldownController extends ChangeNotifier {
  int _remainingSeconds = 0;
  Timer? _timer;

  int get remainingSeconds => _remainingSeconds;
  bool get isCoolingDown => _remainingSeconds > 0;

  /// Resolves a server-provided cooldown or falls back to 2.5 minutes (150s).
  static int resolveCooldownSeconds(Map<String, dynamic>? response) {
    final raw = response?['resendCooldownSeconds'] ?? response?['retryAfterSeconds'];
    if (raw is int && raw > 0) return raw;
    if (raw is num && raw > 0) return raw.ceil();
    return kOtpResendCooldownSeconds;
  }

  /// Formats remaining seconds cleanly as `m:ss` (e.g. `2:30`).
  static String formatDuration(int totalSeconds) {
    final safeSeconds = totalSeconds < 0 ? 0 : totalSeconds;
    final minutes = safeSeconds ~/ 60;
    final seconds = safeSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  void start([int seconds = kOtpResendCooldownSeconds]) {
    _timer?.cancel();
    _remainingSeconds = seconds > 0 ? seconds : kOtpResendCooldownSeconds;
    notifyListeners();

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingSeconds <= 1) {
        _remainingSeconds = 0;
        timer.cancel();
      } else {
        _remainingSeconds -= 1;
      }
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

/// Outlined action button that enforces a 2.5-minute countdown before OTP resend.
class OtpResendButton extends StatelessWidget {
  final OtpResendCooldownController cooldown;
  final bool isSending;
  final bool otpSent;
  final String initialLabel;
  final VoidCallback onPressed;

  const OtpResendButton({
    super.key,
    required this.cooldown,
    required this.isSending,
    required this.otpSent,
    required this.initialLabel,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: cooldown,
      builder: (context, _) {
        final remaining = cooldown.remainingSeconds;
        final disabled = isSending || remaining > 0;

        String label;
        if (remaining > 0) {
          label = 'Resend (${OtpResendCooldownController.formatDuration(remaining)})';
        } else if (otpSent) {
          label = 'Resend';
        } else {
          label = initialLabel;
        }

        return SizedBox(
          height: 56,
          child: OutlinedButton(
            onPressed: disabled ? null : onPressed,
            child: isSending
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(label),
          ),
        );
      },
    );
  }
}
