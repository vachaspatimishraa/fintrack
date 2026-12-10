import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:fintrack/core/config/env.dart';
import 'package:fintrack/core/network/api_client.dart';

class AuthService {
  final FinTrackApiClient? _apiClient;
  bool _googleSignInInitialized = false;

  AuthService({FinTrackApiClient? apiClient}) : _apiClient = apiClient;

  static bool get _usesNativeGooglePlugin =>
      kIsWeb ||
      (defaultTargetPlatform != TargetPlatform.linux &&
          defaultTargetPlatform != TargetPlatform.windows);

  /// Google Sign-In works natively on mobile/web and via browser OAuth on desktop.
  static bool get supportsGoogleSignIn => true;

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
    if (Env.googleWebClientId.isEmpty && Env.googleIosClientId.isEmpty) {
      throw const BackendAuthException(
        'GOOGLE_NOT_CONFIGURED',
        'Google Sign-In client ID is not configured for this build.',
      );
    }
    if (!_googleSignInInitialized) {
      await GoogleSignIn.instance.initialize(
        clientId: Env.googleIosClientId.isEmpty ? null : Env.googleIosClientId,
        serverClientId: Env.googleWebClientId.isEmpty ? null : Env.googleWebClientId,
      );
      _googleSignInInitialized = true;
    }
  }

  Future<AuthUser> signInWithGoogle() async {
    final client = _requireClient();

    if (!_usesNativeGooglePlugin) {
      return _signInWithGoogleDesktop(client);
    }

    await _ensureGoogleSignInInitialized();

    if (!GoogleSignIn.instance.supportsAuthenticate()) {
      return _signInWithGoogleDesktop(client);
    }

    late final GoogleSignInAccount googleUser;
    try {
      googleUser = await GoogleSignIn.instance.authenticate();
    } on MissingPluginException {
      return _signInWithGoogleDesktop(client);
    } on UnimplementedError {
      return _signInWithGoogleDesktop(client);
    }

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

  Future<AuthUser> _signInWithGoogleDesktop(FinTrackApiClient client) async {
    if (Env.googleWebClientId.isEmpty) {
      throw const BackendAuthException(
        'GOOGLE_NOT_CONFIGURED',
        'GOOGLE_WEB_CLIENT_ID is not configured for this build.',
      );
    }

    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final rng = Random.secure();
    final nonceBytes = List<int>.generate(24, (_) => rng.nextInt(256));
    final nonce = base64UrlEncode(nonceBytes).replaceAll('=', '');
    final statePayload = jsonEncode({'port': server.port, 'nonce': nonce});
    final state = base64UrlEncode(utf8.encode(statePayload)).replaceAll('=', '');

    final redirectUri = '${client.baseUrl}/v1/auth/google/callback';
    final authUri = Uri.https('accounts.google.com', '/o/oauth2/v2/auth', {
      'client_id': Env.googleWebClientId,
      'redirect_uri': redirectUri,
      'response_type': 'id_token',
      'scope': 'openid email profile',
      'nonce': nonce,
      'state': state,
      'prompt': 'select_account',
    });

    final idTokenCompleter = Completer<String>();
    final subscription = server.listen((request) async {
      if (request.uri.path != '/callback') {
        request.response
          ..statusCode = HttpStatus.notFound
          ..close();
        return;
      }

      final error = request.uri.queryParameters['error'];
      final returnedState = request.uri.queryParameters['state'];
      final idToken = request.uri.queryParameters['id_token'];

      request.response.headers.contentType = ContentType.html;
      if (error != null && error.isNotEmpty) {
        request.response.write(
          '<html><body style="font-family:sans-serif;text-align:center;padding:48px;">'
          '<h2>Sign-in could not be completed</h2>'
          '<p>Return to FinTrack to see details.</p></body></html>',
        );
        await request.response.close();
        if (!idTokenCompleter.isCompleted) {
          idTokenCompleter.completeError(
            BackendAuthException('GOOGLE_AUTH_FAILED', error),
          );
        }
        return;
      }

      if (returnedState != state || idToken == null || idToken.isEmpty) {
        request.response.write(
          '<html><body style="font-family:sans-serif;text-align:center;padding:48px;">'
          '<h2>Invalid Google Sign-In response</h2>'
          '<p>You may close this tab and retry in FinTrack.</p></body></html>',
        );
        await request.response.close();
        if (!idTokenCompleter.isCompleted) {
          idTokenCompleter.completeError(
            const BackendAuthException('MISSING_ID_TOKEN', 'No Google ID token returned.'),
          );
        }
        return;
      }

      request.response.write(
        '<html><body style="font-family:sans-serif;text-align:center;padding:48px;color:#0f172a;">'
        '<h2>Signed in to FinTrack</h2>'
        '<p>You can close this browser tab and return to FinTrack.</p></body></html>',
      );
      await request.response.close();
      if (!idTokenCompleter.isCompleted) {
        idTokenCompleter.complete(idToken);
      }
    });

    try {
      final launched = await _openExternalBrowser(authUri);
      if (!launched) {
        throw const BackendAuthException(
          'BROWSER_LAUNCH_FAILED',
          'Could not open browser for Google Sign-In.',
        );
      }

      final idToken = await idTokenCompleter.future.timeout(
        const Duration(minutes: 2),
        onTimeout: () => throw const BackendAuthException(
          'GOOGLE_TIMEOUT',
          'Google Sign-In canceled or timed out.',
        ),
      );

      final payload = await client.postJson(
        '/v1/auth/google',
        body: {'idToken': idToken},
        requiresAuth: false,
      );
      await client.applySessionPayload(payload);
      return client.currentUser!;
    } finally {
      await subscription.cancel();
      await server.close(force: true);
    }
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
    if (client == null) return;
    final refreshToken = client.refreshToken;
    if (client.isConfigured && refreshToken != null) {
      try {
        await client.postJson(
          '/v1/auth/logout',
          body: {'refreshToken': refreshToken},
          requiresAuth: false,
        );
      } catch (_) {}
    }
    if (_usesNativeGooglePlugin && _googleSignInInitialized) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {}
    }
    await client.clearSession();
  }

  Future<void> deleteAccount() async {
    final client = _apiClient;
    if (client != null && client.isConfigured && client.currentUser != null) {
      await client.deleteJson('/v1/account');
    }
    await client?.clearSession();
  }

  Future<bool> _openExternalBrowser(Uri uri) async {
    try {
      final ProcessResult res;
      if (Platform.isLinux) {
        res = await Process.run('xdg-open', [uri.toString()]);
      } else if (Platform.isMacOS) {
        res = await Process.run('open', [uri.toString()]);
      } else if (Platform.isWindows) {
        res = await Process.run('cmd', ['/c', 'start', '', uri.toString()]);
      } else {
        return false;
      }
      return res.exitCode == 0;
    } catch (_) {
      return false;
    }
  }
}
