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
  static const MethodChannel _authChannel = MethodChannel('com.fintrack.app/auth');

  final FinTrackApiClient? _apiClient;
  final Future<bool> Function(Uri uri)? _externalUrlLauncher;
  bool _googleSignInInitialized = false;

  AuthService({
    FinTrackApiClient? apiClient,
    Future<bool> Function(Uri uri)? externalUrlLauncher,
  })  : _apiClient = apiClient,
        _externalUrlLauncher = externalUrlLauncher;

  static bool get _usesNativeGooglePlugin {
    if (kIsWeb) return true;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return true;
      case TargetPlatform.iOS:
        return Env.googleIosClientId.isNotEmpty;
      case TargetPlatform.macOS:
      case TargetPlatform.linux:
      case TargetPlatform.windows:
      case TargetPlatform.fuchsia:
        return false;
    }
  }

  static bool get _usesMobileAppCallback =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  /// Google Sign-In works natively on mobile/web with an automatic browser OAuth fallback across all targets.
  static bool get supportsGoogleSignIn => true;

  @visibleForTesting
  static bool shouldFallbackFromNativeGoogleSignIn(Object error) {
    if (error is MissingPluginException || error is UnimplementedError) {
      return true;
    }
    if (error is GoogleSignInException) {
      return error.code != GoogleSignInExceptionCode.canceled &&
          error.code != GoogleSignInExceptionCode.interrupted;
    }
    if (error is PlatformException) {
      final code = error.code.toLowerCase();
      final msg = (error.message ?? '').toLowerCase();
      if (code.contains('cancel') || msg.contains('canceled') || msg.contains('cancelled')) {
        return false;
      }
      return true;
    }
    return false;
  }

  @visibleForTesting
  static Uri buildGoogleAuthUri({
    required String baseUrl,
    required String clientId,
    required String nonce,
    required String state,
  }) {
    final normalizedBase = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    return Uri.https('accounts.google.com', '/o/oauth2/v2/auth', {
      'client_id': clientId,
      'redirect_uri': '$normalizedBase/v1/auth/google/callback',
      'response_type': 'id_token',
      'scope': 'openid email profile',
      'nonce': nonce,
      'state': state,
      'prompt': 'select_account',
    });
  }

  @visibleForTesting
  static String extractIdTokenFromCallbackUri(Uri callbackUri, String expectedState) {
    final params = <String, String>{...callbackUri.queryParameters};
    if (callbackUri.fragment.isNotEmpty) {
      params.addAll(Uri.splitQueryString(callbackUri.fragment));
    }

    final error = params['error'];
    if (error != null && error.isNotEmpty) {
      throw BackendAuthException('GOOGLE_AUTH_FAILED', error);
    }

    final returnedState = params['state'];
    final idToken = params['id_token'];
    if (returnedState != expectedState || idToken == null || idToken.isEmpty) {
      throw const BackendAuthException('MISSING_ID_TOKEN', 'No Google ID token returned.');
    }
    return idToken;
  }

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

  Future<AuthUser> _exchangeGoogleIdToken(FinTrackApiClient client, String idToken) async {
    final payload = await client.postJson(
      '/v1/auth/google',
      body: {'idToken': idToken},
      requiresAuth: false,
    );
    await client.applySessionPayload(payload);
    return client.currentUser!;
  }

  Future<AuthUser> signInWithGoogle() async {
    final client = _requireClient();

    if (!_usesNativeGooglePlugin) {
      return _signInWithBrowserOAuth(client);
    }

    try {
      await _ensureGoogleSignInInitialized();

      if (!GoogleSignIn.instance.supportsAuthenticate()) {
        return await _signInWithBrowserOAuth(client);
      }

      final googleUser = await GoogleSignIn.instance.authenticate();
      final idToken = googleUser.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        debugPrint('[AUTH] Native Google Sign-In returned empty idToken; falling back to browser OAuth.');
        return await _signInWithBrowserOAuth(client);
      }

      return await _exchangeGoogleIdToken(client, idToken);
    } catch (e) {
      if (shouldFallbackFromNativeGoogleSignIn(e)) {
        debugPrint('[AUTH] Native Google Sign-In unavailable ($e); falling back to browser OAuth.');
        return _signInWithBrowserOAuth(client);
      }
      if (e is GoogleSignInException &&
          (e.code == GoogleSignInExceptionCode.canceled ||
              e.code == GoogleSignInExceptionCode.interrupted)) {
        throw const BackendAuthException('GOOGLE_CANCELED', 'Google Sign-In canceled.');
      }
      rethrow;
    }
  }

  Future<AuthUser> _signInWithBrowserOAuth(FinTrackApiClient client) async {
    if (Env.googleWebClientId.isEmpty) {
      throw const BackendAuthException(
        'GOOGLE_NOT_CONFIGURED',
        'GOOGLE_WEB_CLIENT_ID is not configured for this build.',
      );
    }

    if (_usesMobileAppCallback) {
      return _signInWithMobileAppOAuth(client);
    }
    return _signInWithDesktopLoopbackOAuth(client);
  }

  String _generateNonce() {
    final rng = Random.secure();
    final nonceBytes = List<int>.generate(24, (_) => rng.nextInt(256));
    return base64UrlEncode(nonceBytes).replaceAll('=', '');
  }

  String _encodeState(Map<String, dynamic> stateMap) {
    return base64UrlEncode(utf8.encode(jsonEncode(stateMap))).replaceAll('=', '');
  }

  Future<AuthUser> _signInWithMobileAppOAuth(FinTrackApiClient client) async {
    final nonce = _generateNonce();
    final state = _encodeState({'mode': 'app', 'nonce': nonce});
    final authUri = buildGoogleAuthUri(
      baseUrl: client.baseUrl,
      clientId: Env.googleWebClientId,
      nonce: nonce,
      state: state,
    );

    final idTokenCompleter = Completer<String>();
    void handleCallbackUrl(String? rawUrl) {
      if (rawUrl == null || rawUrl.isEmpty || idTokenCompleter.isCompleted) return;
      final uri = Uri.tryParse(rawUrl);
      if (uri == null) return;
      try {
        idTokenCompleter.complete(extractIdTokenFromCallbackUri(uri, state));
      } catch (err) {
        idTokenCompleter.completeError(err);
      }
    }

    _authChannel.setMethodCallHandler((call) async {
      if (call.method == 'onAuthCallback') {
        handleCallbackUrl(call.arguments as String?);
      }
    });

    try {
      // Clear any stale callback queued prior to this sign-in attempt, unless it matches this state.
      try {
        final pending = await _authChannel.invokeMethod<String>('consumePendingAuthCallback');
        if (pending != null && pending.contains(state)) {
          handleCallbackUrl(pending);
        }
      } catch (_) {}

      final launched = await _openExternalBrowser(authUri);
      if (!launched) {
        throw const BackendAuthException(
          'BROWSER_LAUNCH_FAILED',
          'Could not open browser for Google Sign-In.',
        );
      }

      final idToken = await idTokenCompleter.future.timeout(
        const Duration(minutes: 3),
        onTimeout: () => throw const BackendAuthException(
          'GOOGLE_TIMEOUT',
          'Google Sign-In canceled or timed out.',
        ),
      );
      return await _exchangeGoogleIdToken(client, idToken);
    } finally {
      _authChannel.setMethodCallHandler(null);
    }
  }

  Future<AuthUser> _signInWithDesktopLoopbackOAuth(FinTrackApiClient client) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final nonce = _generateNonce();
    final state = _encodeState({'port': server.port, 'nonce': nonce});
    final authUri = buildGoogleAuthUri(
      baseUrl: client.baseUrl,
      clientId: Env.googleWebClientId,
      nonce: nonce,
      state: state,
    );

    final idTokenCompleter = Completer<String>();
    final subscription = server.listen((request) async {
      if (request.uri.path != '/callback') {
        request.response
          ..statusCode = HttpStatus.notFound
          ..close();
        return;
      }

      request.response.headers.contentType = ContentType.html;
      try {
        final idToken = extractIdTokenFromCallbackUri(request.uri, state);
        request.response.write(
          '<html><body style="font-family:sans-serif;text-align:center;padding:48px;color:#0f172a;">'
          '<h2>Signed in to FinTrack</h2>'
          '<p>You can close this browser tab and return to FinTrack.</p></body></html>',
        );
        await request.response.close();
        if (!idTokenCompleter.isCompleted) {
          idTokenCompleter.complete(idToken);
        }
      } catch (err) {
        request.response.write(
          '<html><body style="font-family:sans-serif;text-align:center;padding:48px;">'
          '<h2>Sign-in could not be completed</h2>'
          '<p>Return to FinTrack to see details.</p></body></html>',
        );
        await request.response.close();
        if (!idTokenCompleter.isCompleted) {
          idTokenCompleter.completeError(err);
        }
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

      return await _exchangeGoogleIdToken(client, idToken);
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
    if (_externalUrlLauncher != null) {
      return _externalUrlLauncher(uri);
    }
    try {
      if (Platform.isAndroid || Platform.isIOS) {
        final opened = await _authChannel.invokeMethod<bool>(
          'launchExternalUrl',
          {'url': uri.toString()},
        );
        return opened == true;
      }
      if (Platform.isLinux) {
        final res = await Process.run('xdg-open', [uri.toString()]);
        return res.exitCode == 0;
      }
      if (Platform.isMacOS) {
        final res = await Process.run('open', [uri.toString()]);
        return res.exitCode == 0;
      }
      if (Platform.isWindows) {
        // Use rundll32 directly so cmd.exe does not truncate the URL at '&' characters.
        final res = await Process.run('rundll32', [
          'url.dll,FileProtocolHandler',
          uri.toString(),
        ]);
        if (res.exitCode == 0) return true;
        final escaped = uri.toString().replaceAll("'", "''");
        final psRes = await Process.run(
          'powershell',
          ['-NoProfile', '-Command', "Start-Process '$escaped'"],
        );
        return psRes.exitCode == 0;
      }
      return false;
    } catch (_) {
      return false;
    }
  }
}
