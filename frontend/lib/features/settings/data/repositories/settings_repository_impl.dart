import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:fintrack/features/settings/domain/entities/settings_entity.dart';
import 'package:fintrack/features/settings/domain/entities/app_information_entity.dart';
import 'package:fintrack/features/settings/domain/entities/backup_history_entity.dart';
import 'package:fintrack/features/settings/domain/repositories/settings_repository.dart';
import 'package:fintrack/features/settings/domain/repositories/backup_repository.dart';
import 'package:fintrack/features/settings/domain/utils/settings_performance_service.dart';
import 'package:fintrack/features/settings/data/services/secure_storage_service.dart';
import 'package:fintrack/features/settings/domain/repositories/settings_remote_datasource.dart';
import 'package:fintrack/features/settings/data/datasources/local/settings_local_datasource.dart';
import 'package:fintrack/features/settings/data/mappers/settings_mapper.dart';

class SettingsRepositoryImpl implements SettingsRepository {
  final SettingsLocalDatasource _localDatasource;
  final SettingsRemoteDatasource _remoteDatasource;
  final BackupRepository _backupRepository;
  final SecureStorageService _secureStorage;
  
  SettingsEntity? _cachedSettings;

  SettingsRepositoryImpl({
    required SettingsLocalDatasource localDatasource,
    required SettingsRemoteDatasource remoteDatasource,
    required BackupRepository backupRepository,
    required SecureStorageService secureStorage,
  })  : _localDatasource = localDatasource,
        _remoteDatasource = remoteDatasource,
        _backupRepository = backupRepository,
        _secureStorage = secureStorage;

  @override
  Future<SettingsEntity> loadSettings() async {
    if (_cachedSettings != null) return _cachedSettings!;
    
    return SettingsPerformanceService.track('loadSettings', () async {
      final model = await _localDatasource.getSettings();
      _cachedSettings = SettingsMapper.toEntity(model);
      return _cachedSettings!;
    });
  }

  @override
  Stream<SettingsEntity> watchSettings() {
    return _localDatasource.watchSettings().map((model) {
      final entity = SettingsMapper.toEntity(model);
      _cachedSettings = entity;
      return entity;
    });
  }

  @override
  Future<void> updateSettings(SettingsEntity settings) async {
    return SettingsPerformanceService.track('updateSettings', () async {
      final model = SettingsMapper.toModel(settings);
      await _localDatasource.saveSettings(model);
      _cachedSettings = settings;
    });
  }

  @override
  Future<void> resetSettings() async {
    await _localDatasource.reset();
    await _secureStorage.clearAll();
    _cachedSettings = null;
  }

  // Appearance
  @override
  Future<void> updateThemeMode(String mode) async {
    final current = await loadSettings();
    await updateSettings(current.copyWith(themeMode: mode, amoledMode: mode == 'amoled'));
  }

  @override
  Future<void> updateDynamicColor(bool enabled) async {
    final current = await loadSettings();
    await updateSettings(current.copyWith(dynamicColor: enabled));
  }

  @override
  Future<void> updateAmoledMode(bool enabled) async {
    final current = await loadSettings();
    await updateSettings(current.copyWith(amoledMode: enabled));
  }

  // Localization
  @override
  Future<void> updateCurrency(String currencyCode) async {
    final current = await loadSettings();
    await updateSettings(current.copyWith(currency: currencyCode));
  }

  @override
  Future<void> updateLanguage(String languageCode) async {
    final current = await loadSettings();
    await updateSettings(current.copyWith(language: languageCode));
  }

  // Security
  @override
  Future<void> updateAppLock(bool enabled) async {
    await _secureStorage.saveAppLockEnabled(enabled);
    final current = await loadSettings();
    await updateSettings(current.copyWith(appLockEnabled: enabled));
  }

  @override
  Future<void> updateBiometric(bool enabled) async {
    await _secureStorage.saveBiometricEnabled(enabled);
    final current = await loadSettings();
    await updateSettings(current.copyWith(biometricEnabled: enabled));
  }

  @override
  Future<void> updatePin(String pin) async {
    if (pin.length < 4) {
      throw ArgumentError('PIN must be at least 4 digits.');
    }
    final salt = _generateSalt();
    final hash = _hashSecret(pin, salt);
    await _secureStorage.savePinHash(hash, salt);
    final current = await loadSettings();
    await updateSettings(current.copyWith(hasPin: true));
  }

  @override
  Future<bool> verifyPin(String pin) async {
    final stored = await _secureStorage.getPinHash();
    if (stored == null) return false;
    return _verifySecret(pin, stored.salt, stored.hash);
  }

  @override
  Future<void> removePin() async {
    await _secureStorage.deletePinHash();
    final current = await loadSettings();
    await updateSettings(current.copyWith(hasPin: false));
  }

  @override
  Future<String> generateAndSaveRecoveryKey() async {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random.secure();
    String chunk() => List.generate(4, (_) => chars[random.nextInt(chars.length)]).join();
    final plainKey = 'FT-${chunk()}-${chunk()}';
    final normalized = _normalizeRecoveryKey(plainKey);
    final salt = _generateSalt();
    final hash = _hashSecret(normalized, salt);
    await _secureStorage.saveRecoveryKeyHash(hash, salt);
    return plainKey;
  }

  @override
  Future<bool> hasRecoveryKey() async {
    return (await _secureStorage.getRecoveryKeyHash()) != null;
  }

  @override
  Future<bool> verifyRecoveryKey(String key) async {
    final stored = await _secureStorage.getRecoveryKeyHash();
    if (stored == null) return false;
    final normalized = _normalizeRecoveryKey(key);
    if (normalized.isEmpty) return false;
    return _verifySecret(normalized, stored.salt, stored.hash);
  }

  @override
  Future<void> setSecurityQuestion(String question, String answer) async {
    final trimmedQuestion = question.trim();
    final normalizedAnswer = _normalizeSecurityAnswer(answer);
    if (trimmedQuestion.isEmpty || normalizedAnswer.isEmpty) {
      throw ArgumentError('Security question and answer cannot be empty.');
    }
    final salt = _generateSalt();
    final hash = _hashSecret(normalizedAnswer, salt);
    await _secureStorage.saveSecurityQuestion(trimmedQuestion, hash, salt);
  }

  @override
  Future<String?> getSecurityQuestion() async {
    final data = await _secureStorage.getSecurityQuestion();
    return data?.question;
  }

  @override
  Future<bool> verifySecurityAnswer(String answer) async {
    final stored = await _secureStorage.getSecurityQuestion();
    if (stored == null) return false;
    final normalized = _normalizeSecurityAnswer(answer);
    if (normalized.isEmpty) return false;
    return _verifySecret(normalized, stored.salt, stored.hash);
  }

  @override
  Future<void> clearRecoveryBackup() async {
    await _secureStorage.deleteRecoveryKeyHash();
    await _secureStorage.deleteSecurityQuestion();
  }

  String _generateSalt() {
    final random = Random.secure();
    final saltBytes = List<int>.generate(16, (_) => random.nextInt(256));
    return base64UrlEncode(saltBytes);
  }

  String _normalizeRecoveryKey(String key) {
    return key.trim().toUpperCase().replaceAll(RegExp(r'[\s-]+'), '');
  }

  String _normalizeSecurityAnswer(String answer) {
    return answer.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  }

  static const int _pbkdf2Iterations = 100000;

  String _hashSecret(String secret, String salt) {
    final derived = _pbkdf2HmacSha256(
      utf8.encode(secret),
      utf8.encode(salt),
      _pbkdf2Iterations,
      32,
    );
    return 'pbkdf2\$$_pbkdf2Iterations\$${base64UrlEncode(derived)}';
  }

  bool _verifySecret(String secret, String salt, String storedHash) {
    if (storedHash.startsWith('pbkdf2\$')) {
      final parts = storedHash.split('\$');
      if (parts.length != 3) return false;
      final iterations = int.tryParse(parts[1]);
      if (iterations == null || iterations <= 0) return false;
      final derived = _pbkdf2HmacSha256(
        utf8.encode(secret),
        utf8.encode(salt),
        iterations,
        32,
      );
      final candidate = 'pbkdf2\$$iterations\$${base64UrlEncode(derived)}';
      return _constantTimeEquals(candidate, storedHash);
    }
    // Legacy single-round salted SHA-256 fallback for previously saved PINs.
    final legacyHash = sha256.convert(utf8.encode('$salt:$secret')).toString();
    return _constantTimeEquals(legacyHash, storedHash);
  }

  Uint8List _pbkdf2HmacSha256(
    List<int> password,
    List<int> salt,
    int iterations,
    int keyLength,
  ) {
    final hmac = Hmac(sha256, password);
    const hashLen = 32;
    final blockCount = (keyLength + hashLen - 1) ~/ hashLen;
    final result = BytesBuilder(copy: false);

    for (var block = 1; block <= blockCount; block++) {
      final blockSalt = Uint8List(salt.length + 4);
      blockSalt.setRange(0, salt.length, salt);
      blockSalt[salt.length] = (block >> 24) & 0xff;
      blockSalt[salt.length + 1] = (block >> 16) & 0xff;
      blockSalt[salt.length + 2] = (block >> 8) & 0xff;
      blockSalt[salt.length + 3] = block & 0xff;

      var u = Uint8List.fromList(hmac.convert(blockSalt).bytes);
      final t = Uint8List.fromList(u);
      for (var i = 1; i < iterations; i++) {
        u = Uint8List.fromList(hmac.convert(u).bytes);
        for (var j = 0; j < hashLen; j++) {
          t[j] ^= u[j];
        }
      }
      result.add(t);
    }
    return Uint8List.sublistView(result.toBytes(), 0, keyLength);
  }

  bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (int i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }

  @override
  Future<void> updateSessionTimeout(String timeout) async {
    await _secureStorage.saveTimeout(timeout);
    final current = await loadSettings();
    await updateSettings(current.copyWith(sessionTimeout: timeout));
  }

  @override
  Future<void> updateHideAccountBalances(bool enabled) async {
    final current = await loadSettings();
    await updateSettings(current.copyWith(hideAccountBalances: enabled));
  }

  @override
  Future<void> updateHideDashboardAmounts(bool enabled) async {
    final current = await loadSettings();
    await updateSettings(current.copyWith(hideDashboardAmounts: enabled));
  }

  @override
  Future<void> updateHideRecentTransactions(bool enabled) async {
    final current = await loadSettings();
    await updateSettings(current.copyWith(hideRecentTransactions: enabled));
  }

  @override
  Future<void> updateHideAnalyticsValues(bool enabled) async {
    final current = await loadSettings();
    await updateSettings(current.copyWith(hideAnalyticsValues: enabled));
  }

  @override
  Future<void> updateScreenshotProtection(bool enabled) async {
    final current = await loadSettings();
    await updateSettings(current.copyWith(screenshotProtectionEnabled: enabled));
  }

  // Backup & Sync
  @override
  Future<void> createBackup() async {
    await _backupRepository.createManualBackup();
  }

  @override
  Future<void> restoreBackup(String backupUuid) async {
    await _backupRepository.restoreFromBackup(backupUuid);
  }

  @override
  Future<List<BackupHistoryEntity>> getBackupHistory() async {
    return _backupRepository.getBackupHistory();
  }

  @override
  Future<void> synchronize() async {
    await _remoteDatasource.synchronize();
    await _backupRepository.triggerCloudSync();
  }

  @override
  Future<void> toggleSync(bool enabled) async {
    final current = await loadSettings();
    await updateSettings(current.copyWith(syncEnabled: enabled));
  }

  @override
  Future<void> toggleBackup(bool enabled) async {
    final current = await loadSettings();
    await updateSettings(current.copyWith(backupEnabled: enabled));
  }

  // About
  @override
  Future<AppInformationEntity> loadAppInformation() async {
    final packageInfo = await PackageInfo.fromPlatform();
    return AppInformationEntity(
      appName: packageInfo.appName,
      packageName: packageInfo.packageName,
      version: packageInfo.version,
      buildNumber: packageInfo.buildNumber,
      buildDate: DateTime(2026, 7, 4),
    );
  }

  @override
  Future<String> loadPrivacyPolicy() async {
    return 'FinTrack stores your accounts, transactions, budgets, and goals locally on your device first. '
        'Cloud synchronization is strictly opt-in via Google Sign-In and transmits encrypted data only for your authenticated account. '
        'Financial descriptions and monetary figures are never written to diagnostic logs or shared with third parties.';
  }

  @override
  Future<String> loadTermsOfService() async {
    return 'FinTrack is provided for personal finance organization and budgeting insights. '
        'You retain full ownership of all locally stored and exported data. '
        'Always verify critical financial calculations and back up important records regularly.';
  }

  @override
  Future<List<Map<String, String>>> loadReleaseNotes() async {
    return const [
      {
        'version': '1.0.0',
        'date': '2026-11-27',
        'notes': 'Offline-first wallets & transactions, Analytics, Budgets, Goals, Reports export (PDF/Excel/CSV), biometric app lock, and Material 3 themes.',
      },
    ];
  }

  // Developer
  @override
  Future<void> clearApplicationCache() async {
    _cachedSettings = null;
  }

  @override
  Future<void> clearAnalyticsCache() async {
    _cachedSettings = null;
  }

  @override
  Future<void> rebuildIndexes() async {
    _cachedSettings = null;
    await loadSettings();
  }
}
