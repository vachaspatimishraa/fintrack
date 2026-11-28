import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageService {
  final _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  static const String _appLockEnabledKey = 'app_lock_enabled';
  static const String _biometricEnabledKey = 'biometric_enabled';
  static const String _timeoutKey = 'app_lock_timeout';
  static const String _lastAuthTimeKey = 'last_auth_time';
  static const String _pinHashKey = 'app_pin_hash';
  static const String _pinSaltKey = 'app_pin_salt';
  static const String _recoveryKeyHashKey = 'app_recovery_key_hash';
  static const String _recoveryKeySaltKey = 'app_recovery_key_salt';
  static const String _securityQuestionKey = 'app_security_question';
  static const String _securityAnswerHashKey = 'app_security_answer_hash';
  static const String _securityAnswerSaltKey = 'app_security_answer_salt';
  static const String _failedAttemptsKey = 'app_lock_failed_attempts';
  static const String _lockoutUntilKey = 'app_lock_lockout_until';

  Future<void> saveAppLockEnabled(bool enabled) async {
    await _storage.write(key: _appLockEnabledKey, value: enabled.toString());
  }

  Future<bool> getAppLockEnabled() async {
    final value = await _storage.read(key: _appLockEnabledKey);
    return value == 'true';
  }

  Future<void> saveBiometricEnabled(bool enabled) async {
    await _storage.write(key: _biometricEnabledKey, value: enabled.toString());
  }

  Future<bool> getBiometricEnabled() async {
    final value = await _storage.read(key: _biometricEnabledKey);
    return value == 'true';
  }

  Future<void> saveTimeout(String timeout) async {
    await _storage.write(key: _timeoutKey, value: timeout);
  }

  Future<String> getTimeout() async {
    return await _storage.read(key: _timeoutKey) ?? 'immediately';
  }

  Future<void> saveLastAuthTime(int timestamp) async {
    await _storage.write(key: _lastAuthTimeKey, value: timestamp.toString());
  }

  Future<int?> getLastAuthTime() async {
    final value = await _storage.read(key: _lastAuthTimeKey);
    return value != null ? int.tryParse(value) : null;
  }

  Future<void> savePinHash(String hash, String salt) async {
    await _storage.write(key: _pinHashKey, value: hash);
    await _storage.write(key: _pinSaltKey, value: salt);
  }

  Future<({String hash, String salt})?> getPinHash() async {
    final hash = await _storage.read(key: _pinHashKey);
    final salt = await _storage.read(key: _pinSaltKey);
    if (hash == null || salt == null) return null;
    return (hash: hash, salt: salt);
  }

  Future<void> deletePinHash() async {
    await _storage.delete(key: _pinHashKey);
    await _storage.delete(key: _pinSaltKey);
  }

  Future<void> saveRecoveryKeyHash(String hash, String salt) async {
    await _storage.write(key: _recoveryKeyHashKey, value: hash);
    await _storage.write(key: _recoveryKeySaltKey, value: salt);
  }

  Future<({String hash, String salt})?> getRecoveryKeyHash() async {
    final hash = await _storage.read(key: _recoveryKeyHashKey);
    final salt = await _storage.read(key: _recoveryKeySaltKey);
    if (hash == null || salt == null) return null;
    return (hash: hash, salt: salt);
  }

  Future<void> deleteRecoveryKeyHash() async {
    await _storage.delete(key: _recoveryKeyHashKey);
    await _storage.delete(key: _recoveryKeySaltKey);
  }

  Future<void> saveSecurityQuestion(String question, String answerHash, String salt) async {
    await _storage.write(key: _securityQuestionKey, value: question);
    await _storage.write(key: _securityAnswerHashKey, value: answerHash);
    await _storage.write(key: _securityAnswerSaltKey, value: salt);
  }

  Future<({String question, String hash, String salt})?> getSecurityQuestion() async {
    final question = await _storage.read(key: _securityQuestionKey);
    final hash = await _storage.read(key: _securityAnswerHashKey);
    final salt = await _storage.read(key: _securityAnswerSaltKey);
    if (question == null || hash == null || salt == null) return null;
    return (question: question, hash: hash, salt: salt);
  }

  Future<void> deleteSecurityQuestion() async {
    await _storage.delete(key: _securityQuestionKey);
    await _storage.delete(key: _securityAnswerHashKey);
    await _storage.delete(key: _securityAnswerSaltKey);
  }

  Future<void> saveFailedAttempts(int count) async {
    await _storage.write(key: _failedAttemptsKey, value: count.toString());
  }

  Future<int> getFailedAttempts() async {
    final value = await _storage.read(key: _failedAttemptsKey);
    return value != null ? (int.tryParse(value) ?? 0) : 0;
  }

  Future<void> saveLockoutUntil(int? timestampMs) async {
    if (timestampMs == null) {
      await _storage.delete(key: _lockoutUntilKey);
    } else {
      await _storage.write(key: _lockoutUntilKey, value: timestampMs.toString());
    }
  }

  Future<int?> getLockoutUntil() async {
    final value = await _storage.read(key: _lockoutUntilKey);
    return value != null ? int.tryParse(value) : null;
  }

  Future<void> clearAll() async {
    await _storage.deleteAll();
  }
}
