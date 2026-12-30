import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:fintrack/core/config/backend_config.dart';

enum AuthChangeEvent { signedIn, signedOut, tokenRefreshed, userUpdated }

class AuthUser {
  final String id;
  final String? email;
  final String? phone;
  final String displayName;
  final String? avatarUrl;
  final bool emailVerified;
  final bool phoneVerified;

  const AuthUser({
    required this.id,
    this.email,
    this.phone,
    this.displayName = 'FinTrack User',
    this.avatarUrl,
    this.emailVerified = false,
    this.phoneVerified = false,
  });

  Map<String, dynamic> get userMetadata => {
        'full_name': displayName,
        'display_name': displayName,
        if (avatarUrl != null && avatarUrl!.isNotEmpty) 'avatar_url': avatarUrl,
      };

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'phone': phone,
        'displayName': displayName,
        'avatarUrl': avatarUrl,
        'emailVerified': emailVerified,
        'phoneVerified': phoneVerified,
      };

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: json['id'] as String? ?? '',
      email: json['email'] as String?,
      phone: json['phone'] as String?,
      displayName: (json['displayName'] ?? json['display_name'] ?? 'FinTrack User') as String,
      avatarUrl: (json['avatarUrl'] ?? json['avatar_url']) as String?,
      emailVerified: (json['emailVerified'] ?? json['email_verified']) as bool? ?? false,
      phoneVerified: (json['phoneVerified'] ?? json['phone_verified']) as bool? ?? false,
    );
  }
}

class AuthSessionEvent {
  final AuthChangeEvent event;
  final AuthUser? user;

  const AuthSessionEvent(this.event, this.user);
}

class ApiException implements Exception {
  final int statusCode;
  final String code;
  final String message;

  const ApiException(this.statusCode, this.code, this.message);

  @override
  String toString() => 'ApiException($statusCode, $code): $message';
}

class BackendAuthException implements Exception {
  final String code;
  final String message;

  const BackendAuthException(this.code, this.message);

  @override
  String toString() => message;
}

class FinTrackApiClient {
  static const _requestTimeout = Duration(seconds: 30);
  static const _warmUpTimeout = Duration(seconds: 60);
  static const _keyAccessToken = 'fintrack_api_access_token';
  static const _keyRefreshToken = 'fintrack_api_refresh_token';
  static const _keyExpiresAt = 'fintrack_api_expires_at';
  static const _keyUserJson = 'fintrack_api_user_json';

  final String baseUrl;
  final http.Client _http;
  final FlutterSecureStorage _storage;
  final FlutterSecureStorage _legacyStorage;
  final StreamController<AuthSessionEvent> _authController =
      StreamController<AuthSessionEvent>.broadcast();

  AuthUser? _currentUser;
  String? _accessToken;
  String? _refreshToken;
  DateTime? _expiresAt;
  Future<bool>? _refreshInFlight;
  bool _isInitialized = false;

  FinTrackApiClient({
    required this.baseUrl,
    http.Client? httpClient,
    FlutterSecureStorage? storage,
  })  : _http = httpClient ?? http.Client(),
        _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            ),
        _legacyStorage = storage ?? const FlutterSecureStorage();

  bool get isConfigured => baseUrl.isNotEmpty;
  AuthUser? get currentUser => _currentUser;
  String? get accessToken => _accessToken;
  String? get refreshToken => _refreshToken;
  bool get hasValidAccessToken =>
      _accessToken != null &&
      _expiresAt != null &&
      _expiresAt!.isAfter(DateTime.now().add(const Duration(seconds: 15)));

  Stream<AuthSessionEvent> get authStateChanges => _authController.stream;

  Future<void> initialize() async {
    if (_isInitialized) return;
    Future<String?> readWithMigration(String key) async {
      String? val;
      try {
        val = await _storage.read(key: key);
      } catch (_) {}
      if ((val == null || val.isEmpty) && !identical(_storage, _legacyStorage)) {
        try {
          val = await _legacyStorage.read(key: key);
          if (val != null && val.isNotEmpty) {
            await _storage.write(key: key, value: val);
          }
        } catch (_) {}
      }
      return val;
    }

    try {
      _refreshToken = await readWithMigration(_keyRefreshToken);
      _accessToken = await readWithMigration(_keyAccessToken);
      final rawExp = await readWithMigration(_keyExpiresAt);
      _expiresAt = rawExp != null ? DateTime.tryParse(rawExp) : null;
      final rawUser = await readWithMigration(_keyUserJson);
      if (rawUser != null && rawUser.isNotEmpty) {
        _currentUser = AuthUser.fromJson(jsonDecode(rawUser) as Map<String, dynamic>);
      }
      _isInitialized = true;
    } catch (_) {
      // Offline / test fallback if secure storage plugin unavailable
    }
  }

  Future<bool> refreshSessionIfNeeded() async {
    if (!isConfigured || _refreshToken == null) return false;
    if (hasValidAccessToken) return true;
    return _refreshTokens();
  }

  Future<void> applySessionPayload(Map<String, dynamic> payload) async {
    final userJson = payload['user'] as Map<String, dynamic>?;
    if (userJson == null) {
      throw const BackendAuthException('INVALID_SESSION', 'Missing user payload from server.');
    }
    final nextUser = AuthUser.fromJson(userJson);
    _accessToken = payload['accessToken'] as String?;
    _refreshToken = payload['refreshToken'] as String?;
    final rawExp = payload['expiresAt'] as String?;
    _expiresAt = rawExp != null
        ? DateTime.tryParse(rawExp)
        : DateTime.now().add(const Duration(minutes: 15));
    _currentUser = nextUser;

    try {
      // Persist refresh token and user identity first so sessions survive partial writes.
      if (_refreshToken != null) {
        await _storage.write(key: _keyRefreshToken, value: _refreshToken);
      }
      await _storage.write(key: _keyUserJson, value: jsonEncode(nextUser.toJson()));
      if (_accessToken != null) {
        await _storage.write(key: _keyAccessToken, value: _accessToken);
      }
      if (_expiresAt != null) {
        await _storage.write(key: _keyExpiresAt, value: _expiresAt!.toIso8601String());
      }
    } catch (_) {}

    if (!_authController.isClosed) {
      _authController.add(AuthSessionEvent(AuthChangeEvent.signedIn, nextUser));
    }
  }

  Future<void> clearSession({bool notify = true}) async {
    _accessToken = null;
    _refreshToken = null;
    _expiresAt = null;
    _currentUser = null;
    try {
      await _storage.delete(key: _keyAccessToken);
      await _storage.delete(key: _keyRefreshToken);
      await _storage.delete(key: _keyExpiresAt);
      await _storage.delete(key: _keyUserJson);
    } catch (_) {}
    if (notify && !_authController.isClosed) {
      _authController.add(const AuthSessionEvent(AuthChangeEvent.signedOut, null));
    }
  }

  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, String>? query,
    bool requiresAuth = true,
  }) async {
    final res = await _send(
      'GET',
      path,
      query: query,
      requiresAuth: requiresAuth,
    );
    return _decodeMap(res.body);
  }

  Future<Map<String, dynamic>> postJson(
    String path, {
    Map<String, dynamic>? body,
    bool requiresAuth = true,
  }) async {
    final res = await _send(
      'POST',
      path,
      body: body,
      requiresAuth: requiresAuth,
    );
    return _decodeMap(res.body);
  }

  Future<Map<String, dynamic>> putJson(
    String path, {
    Map<String, dynamic>? body,
    bool requiresAuth = true,
  }) async {
    final res = await _send(
      'PUT',
      path,
      body: body,
      requiresAuth: requiresAuth,
    );
    return _decodeMap(res.body);
  }

  Future<Map<String, dynamic>> deleteJson(
    String path, {
    Map<String, String>? query,
    bool requiresAuth = true,
  }) async {
    final res = await _send(
      'DELETE',
      path,
      query: query,
      requiresAuth: requiresAuth,
    );
    return _decodeMap(res.body);
  }

  Future<void> uploadBytes(
    String fullOrRelativeUrl, {
    required Uint8List bytes,
    required String contentType,
    bool sendBearerIfSameOrigin = true,
  }) async {
    final uri = fullOrRelativeUrl.startsWith('http')
        ? Uri.parse(fullOrRelativeUrl)
        : Uri.parse('$baseUrl$fullOrRelativeUrl');

    final headers = <String, String>{'Content-Type': contentType};
    final isSameOrigin = isConfigured &&
        uri.host == Uri.parse(baseUrl).host &&
        sendBearerIfSameOrigin;
    if (isSameOrigin) {
      await refreshSessionIfNeeded();
      if (_accessToken != null) {
        headers['Authorization'] = 'Bearer $_accessToken';
      }
    }

    final response = await _http
        .put(uri, headers: headers, body: bytes)
        .timeout(_requestTimeout);
    if (response.statusCode >= 400) {
      throw _parseError(response);
    }
  }

  Future<http.Response> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, dynamic>? body,
    bool requiresAuth = true,
    bool isRetry = false,
  }) async {
    if (!isConfigured) {
      throw const ApiException(503, 'NOT_CONFIGURED', 'Backend API URL is not configured.');
    }

    if (requiresAuth && !hasValidAccessToken && _refreshToken != null) {
      await _refreshTokens();
    }

    final uri = Uri.parse('$baseUrl$path').replace(queryParameters: query);
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (requiresAuth && _accessToken != null) {
      headers['Authorization'] = 'Bearer $_accessToken';
    }

    final encodedBody = body != null ? jsonEncode(body) : null;
    late http.Response response;
    try {
      switch (method) {
        case 'GET':
          response = await _http.get(uri, headers: headers).timeout(_requestTimeout);
          break;
        case 'POST':
          response = await _http
              .post(uri, headers: headers, body: encodedBody)
              .timeout(_requestTimeout);
          break;
        case 'PUT':
          response = await _http
              .put(uri, headers: headers, body: encodedBody)
              .timeout(_requestTimeout);
          break;
        case 'DELETE':
          response = await _http
              .delete(uri, headers: headers, body: encodedBody)
              .timeout(_requestTimeout);
          break;
        default:
          throw ArgumentError('Unsupported HTTP method: $method');
      }
    } on TimeoutException {
      throw const ApiException(
        504,
        'TIMEOUT',
        'The server took too long to respond. Please check your connection and try again.',
      );
    }

    if (response.statusCode == 401 && requiresAuth && !isRetry && _refreshToken != null) {
      final refreshed = await _refreshTokens();
      if (refreshed) {
        return _send(
          method,
          path,
          query: query,
          body: body,
          requiresAuth: requiresAuth,
          isRetry: true,
        );
      }
    }

    if (response.statusCode >= 400) {
      throw _parseError(response);
    }
    return response;
  }

  Future<bool> _refreshTokens() async {
    if (_refreshInFlight != null) return _refreshInFlight!;
    final refreshTok = _refreshToken;
    if (!isConfigured || refreshTok == null) return false;

    final completer = Completer<bool>();
    _refreshInFlight = completer.future;

    try {
      final uri = Uri.parse('$baseUrl/v1/auth/refresh');
      final res = await _http
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({'refreshToken': refreshTok}),
          )
          .timeout(_requestTimeout);

      if (res.statusCode == 200) {
        final data = _decodeMap(res.body);
        await applySessionPayload(data);
        if (!completer.isCompleted) completer.complete(true);
        return true;
      }

      if (res.statusCode == 401) {
        String code = '';
        try {
          code = (_decodeMap(res.body)['error'] as String?) ?? '';
        } catch (_) {}
        // Stay signed in unless the server explicitly deleted the account or revoked all sessions.
        if (code == 'USER_NOT_FOUND' || code == 'REFRESH_REVOKED') {
          await clearSession();
        }
      }
      if (!completer.isCompleted) completer.complete(false);
      return false;
    } catch (_) {
      if (!completer.isCompleted) completer.complete(false);
      return false;
    } finally {
      _refreshInFlight = null;
    }
  }

  Map<String, dynamic> _decodeMap(String body) {
    if (body.trim().isEmpty) return {};
    final decoded = jsonDecode(body);
    return decoded is Map<String, dynamic> ? decoded : {'data': decoded};
  }

  Exception _parseError(http.Response response) {
    try {
      final map = _decodeMap(response.body);
      final code = map['error'] as String? ?? 'HTTP_${response.statusCode}';
      final message = map['message'] as String? ?? 'Request failed (${response.statusCode}).';
      if (response.statusCode == 401 || code.contains('AUTH') || code.contains('OTP')) {
        return BackendAuthException(code, message);
      }
      return ApiException(response.statusCode, code, message);
    } catch (_) {
      return ApiException(response.statusCode, 'HTTP_ERROR', 'Request failed (${response.statusCode}).');
    }
  }

  void dispose() {
    if (!_authController.isClosed) _authController.close();
  }

  /// Sends a lightweight health ping to wake cold-started free-tier backends.
  Future<void> warmUp() async {
    if (!isConfigured) return;
    try {
      await _http
          .get(Uri.parse('$baseUrl/health'))
          .timeout(_warmUpTimeout);
    } catch (_) {}
  }
}

class BackendConfigService {
  static FinTrackApiClient? _client;
  static bool _initialized = false;
  static Future<void>? _initFuture;

  static bool get isConfigured => BackendConfig.baseUrl.isNotEmpty;
  static bool get isInitialized => _initialized;

  static FinTrackApiClient? get clientOrNull {
    if (!_initialized && !isConfigured) return null;
    _client ??= FinTrackApiClient(baseUrl: BackendConfig.baseUrl);
    return _client;
  }

  static Future<void> warmUp() async {
    await clientOrNull?.warmUp();
  }

  Future<void> initialize() async {
    if (_initialized) return;
    if (_initFuture != null) {
      await _initFuture;
      return;
    }
    final client = _client ?? FinTrackApiClient(baseUrl: BackendConfig.baseUrl);
    _client = client;
    _initFuture = () async {
      await client.initialize();
      _initialized = true;
    }();
    try {
      await _initFuture;
    } finally {
      if (!_initialized) {
        _initFuture = null;
      }
    }
  }
}
