import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

class BiometricService {
  final LocalAuthentication _auth = LocalAuthentication();
  static const _channel = MethodChannel('com.fintrack.app/security');

  Future<bool> isBiometricAvailable() async {
    try {
      final canCheck = await _auth.canCheckBiometrics;
      final isSupported = await _auth.isDeviceSupported();
      return canCheck || isSupported;
    } on PlatformException catch (e) {
      if (kDebugMode) {
        debugPrint('Biometric availability check failed: ${e.code}');
      }
      return false;
    }
  }

  Future<bool> hasEnrolledBiometrics() async {
    try {
      final enrolled = await _auth.getAvailableBiometrics();
      return enrolled.isNotEmpty;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> authenticate({
    String reason = 'Please authenticate to access FinTrack',
    bool biometricEnabled = true,
  }) async {
    try {
      if (!biometricEnabled && Platform.isAndroid) {
        return await authenticateDeviceCredential(reason);
      }

      return await _auth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          // stickyAuth: false lets users cancel biometric cleanly without getting re-prompted in a loop.
          stickyAuth: false,
          biometricOnly: false,
          useErrorDialogs: true,
        ),
      );
    } on PlatformException catch (e) {
      if (kDebugMode) {
        debugPrint('Biometric auth PlatformException: ${e.code} - ${e.message}');
      }
      if (Platform.isAndroid &&
          (e.code == 'NotAvailable' ||
              e.code == 'NotEnrolled' ||
              e.code == 'PasscodeNotSet' ||
              e.code == 'OtherOperatingSystem')) {
        return await authenticateDeviceCredential(reason);
      }
      return false;
    }
  }

  /// Prompts the OS screen lock (PIN / Pattern / Password), bypassing fingerprint/face.
  Future<bool> authenticateDeviceCredential(String reason) async {
    try {
      if (Platform.isAndroid) {
        final result = await _channel.invokeMethod<bool>(
          'authenticateDeviceCredential',
          {
            'title': 'Unlock FinTrack',
            'description': reason,
          },
        );
        return result ?? false;
      }
      return await _auth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          stickyAuth: false,
          biometricOnly: false,
          useErrorDialogs: true,
        ),
      );
    } on PlatformException {
      return false;
    }
  }

  Future<List<BiometricType>> getAvailableBiometrics() async {
    try {
      return await _auth.getAvailableBiometrics();
    } on PlatformException {
      return <BiometricType>[];
    }
  }
}
