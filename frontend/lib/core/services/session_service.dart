import 'package:shared_preferences/shared_preferences.dart';
import 'package:fintrack/core/network/api_client.dart';

class SessionService {
  final SharedPreferences _prefs;
  final FinTrackApiClient? _apiClient;

  static const String _keyLastLogin = 'auth_last_login_time';
  static const String _keyGuestMode = 'auth_guest_mode_enabled';

  SessionService(this._prefs, {FinTrackApiClient? apiClient})
      : _apiClient = apiClient ?? BackendConfigService.clientOrNull;

  Future<void> setLastLoginNow() async {
    await _prefs.setString(_keyLastLogin, DateTime.now().toIso8601String());
  }

  DateTime? getLastLoginTime() {
    final raw = _prefs.getString(_keyLastLogin);
    if (raw == null) return null;
    return DateTime.tryParse(raw);
  }

  Future<void> setGuestMode(bool enabled) async {
    await _prefs.setBool(_keyGuestMode, enabled);
  }

  bool isGuestModeEnabled() {
    return _prefs.getBool(_keyGuestMode) ?? false;
  }

  Future<void> clearSession() async {
    await _prefs.remove(_keyLastLogin);
    await _prefs.remove(_keyGuestMode);
  }

  bool isSessionValid() {
    final client = _apiClient;
    if (client == null) return false;
    return client.hasValidAccessToken;
  }

  Future<void> refreshSessionIfNeeded() async {
    final client = _apiClient;
    if (client != null && client.isConfigured && client.currentUser != null && !isSessionValid()) {
      try {
        await client.refreshSessionIfNeeded();
      } catch (_) {
        // Offline-first: preserve local session cache when network is unreachable
      }
    }
  }
}
