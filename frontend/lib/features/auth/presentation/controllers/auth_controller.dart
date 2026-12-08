import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fintrack/features/auth/providers/auth_provider.dart';
export '../../providers/auth_provider.dart' show AuthStatus, AuthState, authProvider;

class AuthController {
  final Ref _ref;

  AuthController(this._ref);

  Future<void> loginWithGoogle() => _ref.read(authProvider.notifier).loginWithGoogle();

  Future<void> loginWithPassword({
    required String identifier,
    required String password,
  }) =>
      _ref.read(authProvider.notifier).loginWithPassword(
            identifier: identifier,
            password: password,
          );

  Future<Map<String, dynamic>> requestOtp({
    required String channel,
    required String target,
    required String purpose,
  }) =>
      _ref.read(authProvider.notifier).requestOtp(
            channel: channel,
            target: target,
            purpose: purpose,
          );

  Future<void> registerWithOtp({
    required String displayName,
    String? email,
    String? phone,
    String? password,
    required String otpChannel,
    required String otpCode,
  }) =>
      _ref.read(authProvider.notifier).registerWithOtp(
            displayName: displayName,
            email: email,
            phone: phone,
            password: password,
            otpChannel: otpChannel,
            otpCode: otpCode,
          );

  Future<void> verifyOtp({
    required String channel,
    required String target,
    required String purpose,
    required String otpCode,
    String? displayName,
    String? email,
    String? phone,
    String? password,
  }) =>
      _ref.read(authProvider.notifier).verifyOtp(
            channel: channel,
            target: target,
            purpose: purpose,
            otpCode: otpCode,
            displayName: displayName,
            email: email,
            phone: phone,
            password: password,
          );

  Future<Map<String, dynamic>> forgotPassword({
    required String channel,
    required String target,
  }) =>
      _ref.read(authProvider.notifier).forgotPassword(
            channel: channel,
            target: target,
          );

  Future<void> resetPassword({
    required String channel,
    required String target,
    required String otpCode,
    required String newPassword,
  }) =>
      _ref.read(authProvider.notifier).resetPassword(
            channel: channel,
            target: target,
            otpCode: otpCode,
            newPassword: newPassword,
          );

  Future<void> continueAsGuest() => _ref.read(authProvider.notifier).enableGuestMode();
  Future<void> logout() => _ref.read(authProvider.notifier).signOut();
}

final authControllerProvider = Provider<AuthController>(AuthController.new);
