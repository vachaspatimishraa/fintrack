import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fintrack/core/network/api_client.dart';
import 'package:fintrack/core/services/auth_service.dart';
import 'package:fintrack/core/services/session_service.dart';
import 'package:fintrack/core/services/sync_service.dart';
import 'package:fintrack/features/auth/data/repositories/auth_repository.dart';
import 'package:fintrack/features/settings/providers/settings_provider.dart';
import 'package:fintrack/features/splash/providers/initialization_provider.dart';
import 'package:fintrack/features/sync/providers/sync_provider.dart';

enum AuthStatus { loading, authenticated, guest, unauthenticated, error }

class AuthState {
  final AuthStatus status;
  final AuthUser? user;
  final String? errorMessage;

  const AuthState({
    required this.status,
    this.user,
    this.errorMessage,
  });

  const AuthState.unknown()
      : status = AuthStatus.loading,
        user = null,
        errorMessage = null;

  const AuthState.loading()
      : status = AuthStatus.loading,
        user = null,
        errorMessage = null;

  const AuthState.authenticated(this.user)
      : status = AuthStatus.authenticated,
        errorMessage = null;

  const AuthState.guest()
      : status = AuthStatus.guest,
        user = null,
        errorMessage = null;

  const AuthState.unauthenticated({this.errorMessage})
      : status = AuthStatus.unauthenticated,
        user = null;

  const AuthState.error(this.errorMessage)
      : status = AuthStatus.error,
        user = null;
}

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthRepository _repository;
  final SyncService _syncService;
  final SessionService _sessionService;
  final Ref _ref;
  StreamSubscription<AuthSessionEvent>? _subscription;
  Future<void>? _authTransitionFuture;
  String? _authTransitionUserId;

  AuthNotifier({
    required AuthRepository repository,
    required SyncService syncService,
    required SessionService sessionService,
    required Ref ref,
  })  : _repository = repository,
        _syncService = syncService,
        _sessionService = sessionService,
        _ref = ref,
        super(const AuthState.loading()) {
    _init();
  }

  AuthNotifier.loading()
      : _repository = null as dynamic,
        _syncService = null as dynamic,
        _sessionService = null as dynamic,
        _ref = null as dynamic,
        super(const AuthState.loading());

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  Future<void> _handleAuthenticatedUser(AuthUser user) async {
    if (state.status == AuthStatus.authenticated && state.user?.id == user.id) {
      return;
    }
    if (_authTransitionFuture != null && _authTransitionUserId == user.id) {
      return _authTransitionFuture!;
    }

    final future = () async {
      await _syncService.claimGuestDataForUser(user.id);
      state = AuthState.authenticated(user);
      await _sessionService.setLastLoginNow();
      await _sessionService.setGuestMode(false);
      unawaited(_syncService.triggerSync());
    }();

    _authTransitionUserId = user.id;
    _authTransitionFuture = future;
    try {
      await future;
    } finally {
      if (identical(_authTransitionFuture, future)) {
        _authTransitionFuture = null;
        _authTransitionUserId = null;
      }
    }
  }

  Future<void> _init() async {
    state = const AuthState.loading();
    try {
      final user = _repository.currentUser;
      final isGuest = _sessionService.isGuestModeEnabled();

      if (user != null) {
        await _handleAuthenticatedUser(user);
        unawaited(_sessionService.refreshSessionIfNeeded());
      } else if (isGuest) {
        state = const AuthState.guest();
      } else {
        state = const AuthState.unauthenticated();
      }

      _subscription = _repository.authStateChanges.listen((data) async {
        final user = data.user;
        if (data.event != AuthChangeEvent.signedOut && user != null) {
          await _handleAuthenticatedUser(user);
        } else {
          final currentGuest = _sessionService.isGuestModeEnabled();
          if (currentGuest) {
            state = const AuthState.guest();
          } else {
            state = const AuthState.unauthenticated();
          }
        }
      });
    } catch (e) {
      debugPrint('AuthNotifier initialization error: $e');
      state = AuthState.error(e.toString());
    }
  }

  Future<bool> hasGuestData() => _syncService.hasGuestData();

  Future<void> migrateGuestData() async {
    try {
      await _syncService.migrateGuestData();
    } catch (e) {
      debugPrint('Guest data migration error: $e');
    }
  }

  Future<void> loginWithGoogle() async {
    final prevState = state;
    state = const AuthState.loading();
    try {
      final user = await _repository.signInWithGoogle();
      await _handleAuthenticatedUser(user);
    } catch (e, st) {
      debugPrint('[AUTH] loginWithGoogle error: $e\n$st');
      final msg = e.toString();
      final isCanceled = (e is BackendAuthException && e.code == 'GOOGLE_CANCELED') ||
          msg.toLowerCase().contains('canceled') ||
          msg.toLowerCase().contains('cancelled');
      if (isCanceled) {
        state = prevState.status == AuthStatus.guest
            ? const AuthState.guest()
            : const AuthState.unauthenticated();
        return;
      }
      state = AuthState(
        status: prevState.status == AuthStatus.guest
            ? AuthStatus.guest
            : AuthStatus.unauthenticated,
        errorMessage: 'Google Sign-In failed: $msg',
      );
    }
  }

  Future<void> loginWithPassword({
    required String identifier,
    required String password,
  }) async {
    final prevState = state;
    state = const AuthState.loading();
    try {
      final user = await _repository.loginWithPassword(
        identifier: identifier,
        password: password,
      );
      await _handleAuthenticatedUser(user);
    } catch (e) {
      state = AuthState(
        status: prevState.status == AuthStatus.guest
            ? AuthStatus.guest
            : AuthStatus.unauthenticated,
        errorMessage: e.toString(),
      );
      rethrow;
    }
  }

  Future<Map<String, dynamic>> requestOtp({
    required String channel,
    required String target,
    required String purpose,
  }) {
    return _repository.requestOtp(
      channel: channel,
      target: target,
      purpose: purpose,
    );
  }

  Future<void> registerWithOtp({
    required String displayName,
    String? email,
    String? phone,
    String? password,
    required String otpChannel,
    required String otpCode,
  }) async {
    final prevState = state;
    state = const AuthState.loading();
    try {
      final user = await _repository.registerWithOtp(
        displayName: displayName,
        email: email,
        phone: phone,
        password: password,
        otpChannel: otpChannel,
        otpCode: otpCode,
      );
      await _handleAuthenticatedUser(user);
    } catch (e) {
      state = AuthState(
        status: prevState.status == AuthStatus.guest
            ? AuthStatus.guest
            : AuthStatus.unauthenticated,
        errorMessage: e.toString(),
      );
      rethrow;
    }
  }

  Future<void> verifyOtp({
    required String channel,
    required String target,
    required String purpose,
    required String otpCode,
    String? displayName,
    String? email,
    String? phone,
    String? password,
  }) async {
    final prevState = state;
    state = const AuthState.loading();
    try {
      final user = await _repository.verifyOtp(
        channel: channel,
        target: target,
        purpose: purpose,
        otpCode: otpCode,
        displayName: displayName,
        email: email,
        phone: phone,
        password: password,
      );
      await _handleAuthenticatedUser(user);
    } catch (e) {
      state = AuthState(
        status: prevState.status == AuthStatus.guest
            ? AuthStatus.guest
            : AuthStatus.unauthenticated,
        errorMessage: e.toString(),
      );
      rethrow;
    }
  }

  Future<Map<String, dynamic>> forgotPassword({
    required String channel,
    required String target,
  }) {
    return _repository.forgotPassword(channel: channel, target: target);
  }

  Future<void> resetPassword({
    required String channel,
    required String target,
    required String otpCode,
    required String newPassword,
  }) {
    return _repository.resetPassword(
      channel: channel,
      target: target,
      otpCode: otpCode,
      newPassword: newPassword,
    );
  }

  Future<void> enableGuestMode() async {
    state = const AuthState.loading();
    try {
      await _sessionService.setGuestMode(true);
      state = const AuthState.guest();
    } catch (e) {
      state = AuthState.unauthenticated(errorMessage: e.toString());
    }
  }

  Future<void> signOut() async {
    final previousUserId = state.user?.id ?? _repository.currentUser?.id;
    state = const AuthState.loading();
    try {
      if (previousUserId != null) {
        await _syncService.detachUserDataToLocal(previousUserId);
      }

      await _repository.signOut();
      await _sessionService.clearSession();

      try {
        final settingsRepo = _ref.read(settingsRepositoryProvider);
        final currentSettings = await settingsRepo.loadSettings();
        await settingsRepo.updateSettings(currentSettings.copyWith(syncEnabled: false));
      } catch (_) {}

      if (previousUserId != null) {
        await _sessionService.setGuestMode(true);
        state = const AuthState.guest();
      } else {
        await _sessionService.setGuestMode(false);
        state = const AuthState.unauthenticated();
      }
    } catch (e) {
      state = AuthState.error(e.toString());
    }
  }
}

final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService(apiClient: BackendConfigService.clientOrNull);
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final authService = ref.watch(authServiceProvider);
  return AuthRepository(authService: authService);
});

final sessionServiceProvider = Provider<SessionService>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return SessionService(prefs);
});

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final repository = ref.watch(authRepositoryProvider);
  final syncService = ref.watch(syncServiceProvider);
  final sessionService = ref.watch(sessionServiceProvider);
  return AuthNotifier(
    repository: repository,
    syncService: syncService,
    sessionService: sessionService,
    ref: ref,
  );
});
