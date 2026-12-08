import 'package:google_sign_in/google_sign_in.dart';
import 'package:fintrack/core/config/env.dart';
import 'package:fintrack/core/network/api_client.dart';

class AuthService {
  final FinTrackApiClient? _apiClient;
  bool _googleSignInInitialized = false;

  AuthService({FinTrackApiClient? apiClient}) : _apiClient = apiClient;

  AuthUser? get currentUser => _apiClient?.currentUser;
  bool get hasSession => _apiClient?.refreshToken != null || _apiClient?.currentUser != null;
  Stream<AuthSessionEvent> get authStateChanges =>
      _apiClient?.authStateChanges ?? const Stream.empty();

  FinTrackApiClient _requireClient() {
    final client = _apiClient;
    if (client == null || !client.isConfigured) {
      throw const BackendAuthException(
        'NOT_CONFIGURED',
        'Cloud backend URL (API_BASE_URL) is not configured for this build.',
      );
    }
    return client;
  }

  Future<void> _ensureGoogleSignInInitialized() async {
    if (!_googleSignInInitialized) {
      try {
        await GoogleSignIn.instance.initialize(
          clientId: Env.googleIosClientId.isEmpty ? null : Env.googleIosClientId,
          serverClientId: Env.googleWebClientId.isEmpty ? null : Env.googleWebClientId,
        );
        _googleSignInInitialized = true;
      } catch (_) {
        _googleSignInInitialized = true;
      }
    }
  }

  Future<AuthUser> signInWithGoogle() async {
    final client = _requireClient();
    await _ensureGoogleSignInInitialized();

    final googleUser = await GoogleSignIn.instance.authenticate();
    final googleAuth = googleUser.authentication;
    final idToken = googleAuth.idToken;
    if (idToken == null) {
      throw const BackendAuthException('MISSING_ID_TOKEN', 'No Google ID token returned.');
    }

    final payload = await client.postJson(
      '/v1/auth/google',
      body: {'idToken': idToken},
      requiresAuth: false,
    );
    await client.applySessionPayload(payload);
    return client.currentUser!;
  }

  Future<AuthUser> loginWithPassword({
    required String identifier,
    required String password,
  }) async {
    final client = _requireClient();
    final payload = await client.postJson(
      '/v1/auth/login',
      body: {
        'identifier': identifier.trim(),
        'password': password,
      },
      requiresAuth: false,
    );
    await client.applySessionPayload(payload);
    return client.currentUser!;
  }

  Future<Map<String, dynamic>> requestOtp({
    required String channel,
    required String target,
    required String purpose,
  }) async {
    final client = _requireClient();
    return client.postJson(
      '/v1/auth/otp/request',
      body: {
        'channel': channel,
        'target': target.trim(),
        'purpose': purpose,
      },
      requiresAuth: false,
    );
  }

  Future<AuthUser> registerWithOtp({
    required String displayName,
    String? email,
    String? phone,
    String? password,
    required String otpChannel,
    required String otpCode,
  }) async {
    final client = _requireClient();
    final payload = await client.postJson(
      '/v1/auth/register',
      body: {
        'displayName': displayName.trim().isEmpty ? 'FinTrack User' : displayName.trim(),
        if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
        if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
        if (password != null && password.isNotEmpty) 'password': password,
        'otpChannel': otpChannel,
        'otpCode': otpCode.trim(),
      },
      requiresAuth: false,
    );
    await client.applySessionPayload(payload);
    return client.currentUser!;
  }

  Future<AuthUser> verifyOtp({
    required String channel,
    required String target,
    required String purpose,
    required String otpCode,
    String? displayName,
    String? email,
    String? phone,
    String? password,
  }) async {
    final client = _requireClient();
    final payload = await client.postJson(
      '/v1/auth/otp/verify',
      body: {
        'channel': channel,
        'target': target.trim(),
        'purpose': purpose,
        'otpCode': otpCode.trim(),
        if (displayName != null && displayName.trim().isNotEmpty)
          'displayName': displayName.trim(),
        if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
        if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
        if (password != null && password.isNotEmpty) 'password': password,
      },
      requiresAuth: false,
    );
    await client.applySessionPayload(payload);
    return client.currentUser!;
  }

  Future<Map<String, dynamic>> forgotPassword({
    required String channel,
    required String target,
  }) async {
    final client = _requireClient();
    return client.postJson(
      '/v1/auth/password/forgot',
      body: {
        'channel': channel,
        'target': target.trim(),
      },
      requiresAuth: false,
    );
  }

  Future<void> resetPassword({
    required String channel,
    required String target,
    required String otpCode,
    required String newPassword,
  }) async {
    final client = _requireClient();
    await client.postJson(
      '/v1/auth/password/reset',
      body: {
        'channel': channel,
        'target': target.trim(),
        'otpCode': otpCode.trim(),
        'newPassword': newPassword,
      },
      requiresAuth: false,
    );
  }

  Future<void> signOut() async {
    final client = _apiClient;
    if (client != null) {
      final refreshTok = client.refreshToken;
      if (client.isConfigured && refreshTok != null) {
        try {
          await client.postJson(
            '/v1/auth/logout',
            body: {'refreshToken': refreshTok},
            requiresAuth: false,
          );
        } catch (_) {}
      }
      await client.clearSession();
    }
    try {
      await _ensureGoogleSignInInitialized();
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
  }

  Future<void> deleteAccount() async {
    final client = _apiClient;
    if (client != null && client.isConfigured) {
      await client.deleteJson('/v1/account');
      await client.clearSession();
    }
    try {
      await _ensureGoogleSignInInitialized();
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
  }
}
