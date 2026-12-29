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
        return await _authenticateDeviceCredential(reason);
      }

      return await _auth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          stickyAuth: true,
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
        return await _authenticateDeviceCredential(reason);
      }
      return false;
    }
  }

  Future<bool> _authenticateDeviceCredential(String reason) async {
    try {
      final result = await _channel.invokeMethod<bool>(
        'authenticateDeviceCredential',
        {
          'title': 'Security Verification',
          'description': reason,
        },
      );
      return result ?? false;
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
