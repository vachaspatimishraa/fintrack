import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fintrack/features/settings/data/services/session_manager.dart';
import 'package:fintrack/core/services/biometric_service.dart';
import 'package:fintrack/features/settings/data/services/secure_storage_service.dart';
import 'package:fintrack/features/settings/providers/settings_provider.dart';
import 'package:fintrack/features/auth/providers/auth_provider.dart';
import 'package:fintrack/features/settings/domain/entities/settings_entity.dart';

final sessionManagerProvider = Provider<SessionManager>((ref) {
  final storage = ref.watch(secureStorageServiceProvider);
  return SessionManager(storage);
});

final biometricServiceProvider = Provider<BiometricService>((ref) => BiometricService());
final secureStorageServiceProvider = Provider<SecureStorageService>((ref) => SecureStorageService());

class AppLockState {
  final bool appLockEnabled;
  final bool hasPin;
  final bool biometricEnabled;
  final bool isUnlocked;
  final DateTime? lastAuthenticatedAt;
  final String sessionTimeout;
  final bool authenticationInProgress;
  final DateTime? suspendedAt;
  final int failedAttempts;
  final DateTime? lockoutUntil;
  final String? error;

  AppLockState({
    required this.appLockEnabled,
    this.hasPin = false,
    this.biometricEnabled = false,
    required this.isUnlocked,
    this.lastAuthenticatedAt,
    required this.sessionTimeout,
    required this.authenticationInProgress,
    this.suspendedAt,
    this.failedAttempts = 0,
    this.lockoutUntil,
    this.error,
  });

  bool get isLockedOut => lockoutUntil != null && DateTime.now().isBefore(lockoutUntil!);

  AppLockState copyWith({
    bool? appLockEnabled,
    bool? hasPin,
    bool? biometricEnabled,
    bool? isUnlocked,
    DateTime? lastAuthenticatedAt,
    String? sessionTimeout,
    bool? authenticationInProgress,
    DateTime? suspendedAt,
    bool clearSuspendedAt = false,
    int? failedAttempts,
    DateTime? lockoutUntil,
    bool clearLockoutUntil = false,
    String? error,
    bool clearError = false,
  }) {
    return AppLockState(
      appLockEnabled: appLockEnabled ?? this.appLockEnabled,
      hasPin: hasPin ?? this.hasPin,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      isUnlocked: isUnlocked ?? this.isUnlocked,
      lastAuthenticatedAt: lastAuthenticatedAt ?? this.lastAuthenticatedAt,
      sessionTimeout: sessionTimeout ?? this.sessionTimeout,
      authenticationInProgress: authenticationInProgress ?? this.authenticationInProgress,
      suspendedAt: clearSuspendedAt ? null : (suspendedAt ?? this.suspendedAt),
      failedAttempts: failedAttempts ?? this.failedAttempts,
      lockoutUntil: clearLockoutUntil ? null : (lockoutUntil ?? this.lockoutUntil),
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class LockNotifier extends StateNotifier<AppLockState> {
  final Ref _ref;
  static const int _maxFailedAttempts = 5;
  static const Duration _lockoutDuration = Duration(seconds: 30);

  LockNotifier(this._ref)
      : super(AppLockState(
          appLockEnabled: false,
          isUnlocked: false,
          sessionTimeout: 'never',
          authenticationInProgress: false,
        )) {
    _init();
  }

  void _init() {
    _loadSecurityCounters();
    _ref.listen<AsyncValue<SettingsEntity>>(settingsProvider, (prev, next) {
      next.whenData((settings) {
        final wasEnabled = prev?.valueOrNull?.appLockEnabled;
        final justEnabledInSession = wasEnabled == false && settings.appLockEnabled;
        state = state.copyWith(
          appLockEnabled: settings.appLockEnabled,
          hasPin: settings.hasPin,
          biometricEnabled: settings.biometricEnabled,
          sessionTimeout: settings.sessionTimeout,
          // Avoid locking the user out immediately when they toggle App Lock ON in Settings.
          isUnlocked: justEnabledInSession ? true : state.isUnlocked,
        );
      });
    }, fireImmediately: true);
  }

  Future<void> _loadSecurityCounters() async {
    final storage = _ref.read(secureStorageServiceProvider);
    final attempts = await storage.getFailedAttempts();
    final lockoutMs = await storage.getLockoutUntil();
    final lockout = lockoutMs != null ? DateTime.fromMillisecondsSinceEpoch(lockoutMs) : null;
    if (lockout != null && DateTime.now().isAfter(lockout)) {
      await storage.saveFailedAttempts(0);
      await storage.saveLockoutUntil(null);
      return;
    }
    state = state.copyWith(
      failedAttempts: attempts,
      lockoutUntil: lockout,
    );
  }

  void lock() {
    if (!state.isUnlocked) return;
    if (kDebugMode) debugPrint('APP LOCK: Locking application');
    state = state.copyWith(isUnlocked: false, clearError: true);
  }

  Future<void> unlock() async {
    if (kDebugMode) debugPrint('APP LOCK: Unlocking application');
    final storage = _ref.read(secureStorageServiceProvider);
    await storage.saveFailedAttempts(0);
    await storage.saveLockoutUntil(null);
    state = state.copyWith(
      isUnlocked: true,
      authenticationInProgress: false,
      failedAttempts: 0,
      clearLockoutUntil: true,
      clearError: true,
      lastAuthenticatedAt: DateTime.now(),
      clearSuspendedAt: true,
    );
    await _ref.read(sessionManagerProvider).unlock();
  }

  void handleAppPaused() {
    if (state.appLockEnabled && state.isUnlocked && !state.authenticationInProgress) {
      state = state.copyWith(suspendedAt: DateTime.now());
    }
  }

  void handleAppResumed() {
    if (state.appLockEnabled && state.suspendedAt != null) {
      final suspendedAt = state.suspendedAt!;
      final duration = DateTime.now().difference(suspendedAt);
      final timeout = _getDurationFromPreference(state.sessionTimeout);

      if (timeout != null && duration >= timeout) {
        if (kDebugMode) debugPrint('APP LOCK: Session Timeout Expired, locking app');
        state = state.copyWith(isUnlocked: false, clearSuspendedAt: true);
      } else {
        state = state.copyWith(clearSuspendedAt: true);
      }
    }
  }

  Duration? _getDurationFromPreference(String preference) {
    switch (preference) {
      case 'immediately':
        return Duration.zero;
      case '1_min':
        return const Duration(minutes: 1);
      case '5_min':
        return const Duration(minutes: 5);
      case '15_min':
        return const Duration(minutes: 15);
      case '30_min':
        return const Duration(minutes: 30);
      case '1_hour':
        return const Duration(hours: 1);
      case 'never':
      default:
        return null;
    }
  }

  Future<bool> authenticateWithPin(String pin) async {
    if (state.isUnlocked) return true;
    if (state.isLockedOut) {
      state = state.copyWith(error: 'too_many_attempts');
      return false;
    }

    state = state.copyWith(authenticationInProgress: true, clearError: true);
    try {
      final repo = _ref.read(settingsRepositoryProvider);
      final isValid = await repo.verifyPin(pin);
      if (isValid) {
        await unlock();
        return true;
      }

      final storage = _ref.read(secureStorageServiceProvider);
      final nextAttempts = state.failedAttempts + 1;
      DateTime? nextLockout;
      if (nextAttempts >= _maxFailedAttempts) {
        nextLockout = DateTime.now().add(_lockoutDuration);
        await storage.saveLockoutUntil(nextLockout.millisecondsSinceEpoch);
        await storage.saveFailedAttempts(0);
      } else {
        await storage.saveFailedAttempts(nextAttempts);
      }

      state = state.copyWith(
        authenticationInProgress: false,
        failedAttempts: nextLockout != null ? 0 : nextAttempts,
        lockoutUntil: nextLockout,
        error: nextLockout != null ? 'too_many_attempts' : 'incorrect_pin',
      );
      return false;
    } catch (e) {
      state = state.copyWith(authenticationInProgress: false, error: 'incorrect_pin');
      return false;
    }
  }

  Future<bool> resetPinWithRecoveryKey(String recoveryKey, String newPin) async {
    final repo = _ref.read(settingsRepositoryProvider);
    final valid = await repo.verifyRecoveryKey(recoveryKey);
    if (!valid) return false;
    await repo.updatePin(newPin);
    await unlock();
    return true;
  }

  Future<bool> resetPinWithSecurityAnswer(String answer, String newPin) async {
    final repo = _ref.read(settingsRepositoryProvider);
    final valid = await repo.verifySecurityAnswer(answer);
    if (!valid) return false;
    await repo.updatePin(newPin);
    await unlock();
    return true;
  }

  Future<void> resetPinDirect(String newPin) async {
    final repo = _ref.read(settingsRepositoryProvider);
    await repo.updatePin(newPin);
    await unlock();
  }

  Future<bool> authenticateWithDeviceCredential(String reason) async {
    if (state.authenticationInProgress || state.isUnlocked) {
      return false;
    }
    state = state.copyWith(authenticationInProgress: true, clearError: true);
    try {
      final service = _ref.read(biometricServiceProvider);
      final success = await service.authenticateDeviceCredential(reason);
      if (success) {
        await unlock();
        return true;
      }
      state = state.copyWith(authenticationInProgress: false, error: 'auth_canceled');
      return false;
    } catch (e) {
      state = state.copyWith(authenticationInProgress: false, error: 'auth_fail');
      return false;
    }
  }

  Future<bool> authenticate(String reason) async {
    if (state.authenticationInProgress || state.isUnlocked) {
      return false;
    }

    if (kDebugMode) debugPrint('APP LOCK: Authentication Started');
    state = state.copyWith(authenticationInProgress: true, clearError: true);

    try {
      final service = _ref.read(biometricServiceProvider);

      // Read saved biometricEnabled setting
      final settings = _ref.read(settingsProvider).value;
      final biometricEnabled = settings?.biometricEnabled ?? true;

      final success = await service.authenticate(
        reason: reason,
        biometricEnabled: biometricEnabled,
      );

      if (success) {
        if (kDebugMode) debugPrint('APP LOCK: Authentication Success');
        await unlock();
        return true;
      } else {
        if (kDebugMode) debugPrint('APP LOCK: Authentication Canceled/Failed');
        state = state.copyWith(authenticationInProgress: false, error: 'auth_canceled');
        return false;
      }
    } catch (e) {
      if (kDebugMode) debugPrint('APP LOCK: Authentication ERROR: $e');
      state = state.copyWith(authenticationInProgress: false, error: 'auth_fail');
      return false;
    }
  }
}

final lockProvider = StateNotifierProvider<LockNotifier, AppLockState>((ref) {
  final notifier = LockNotifier(ref);
  ref.listen<AuthState>(authProvider, (previous, next) {
    if (next.status == AuthStatus.guest && previous?.status == AuthStatus.authenticated) {
      notifier.unlock();
    }
  });
  return notifier;
});
