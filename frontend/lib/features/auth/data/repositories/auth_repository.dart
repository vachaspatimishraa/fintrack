import 'package:fintrack/core/network/api_client.dart';
import 'package:fintrack/core/services/auth_service.dart';

class AuthRepository {
  final AuthService _authService;

  AuthRepository({required AuthService authService}) : _authService = authService;

  AuthUser? get currentUser => _authService.currentUser;
  bool get hasSession => _authService.hasSession;
  Stream<AuthSessionEvent> get authStateChanges => _authService.authStateChanges;

  Future<AuthUser> signInWithGoogle() => _authService.signInWithGoogle();

  Future<AuthUser> loginWithPassword({
    required String identifier,
    required String password,
  }) =>
      _authService.loginWithPassword(identifier: identifier, password: password);

  Future<Map<String, dynamic>> requestOtp({
    required String channel,
    required String target,
    required String purpose,
  }) =>
      _authService.requestOtp(channel: channel, target: target, purpose: purpose);

  Future<AuthUser> registerWithOtp({
    required String displayName,
    String? email,
    String? phone,
    String? password,
    required String otpChannel,
    required String otpCode,
  }) =>
      _authService.registerWithOtp(
        displayName: displayName,
        email: email,
        phone: phone,
        password: password,
        otpChannel: otpChannel,
        otpCode: otpCode,
      );

  Future<AuthUser> verifyOtp({
    required String channel,
    required String target,
    required String purpose,
    required String otpCode,
    String? displayName,
    String? email,
    String? phone,
    String? password,
  }) =>
      _authService.verifyOtp(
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
      _authService.forgotPassword(channel: channel, target: target);

  Future<void> resetPassword({
    required String channel,
    required String target,
    required String otpCode,
    required String newPassword,
  }) =>
      _authService.resetPassword(
        channel: channel,
        target: target,
        otpCode: otpCode,
        newPassword: newPassword,
      );

  Future<void> signOut() => _authService.signOut();
  Future<void> deleteAccount() => _authService.deleteAccount();
}
