import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:fintrack/core/config/supabase_config_service.dart';
import 'package:fintrack/features/auth/data/repositories/auth_repository.dart';
import 'package:fintrack/core/services/auth_service.dart';
import 'package:fintrack/core/services/sync_service.dart';
import 'package:fintrack/core/services/session_service.dart';
import 'package:fintrack/features/splash/providers/initialization_provider.dart';
import 'package:fintrack/features/sync/providers/sync_provider.dart';
import 'package:fintrack/features/settings/providers/settings_provider.dart';

enum AuthStatus { loading, authenticated, guest, unauthenticated, error }

class AuthState {
  final AuthStatus status;
  final User? user;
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
  StreamSubscription? _subscription;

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

  Future<void> _init() async {
    state = const AuthState.loading();
    try {
      await _sessionService.refreshSessionIfNeeded();

      final user = _repository.currentUser;
      final isGuest = _sessionService.isGuestModeEnabled();

      if (user != null) {
        await _syncService.claimGuestDataForUser(user.id);
        state = AuthState.authenticated(user);
        await _sessionService.setLastLoginNow();
        unawaited(_syncService.triggerSync());
      } else if (isGuest) {
        state = const AuthState.guest();
      } else {
        state = const AuthState.unauthenticated();
      }

      _subscription = _repository.authStateChanges.listen((data) async {
        final session = data.session;
        if (session != null) {
          await _syncService.claimGuestDataForUser(session.user.id);
          state = AuthState.authenticated(session.user);
          await _sessionService.setLastLoginNow();
          await _sessionService.setGuestMode(false);
          unawaited(_syncService.triggerSync());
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
    state = const AuthState.loading();
    try {
      await _repository.signInWithGoogle();
    } catch (e) {
      final errorStr = e.toString();
      debugPrint('Google Sign-In error: $errorStr');
      // If user merely dismissed the Google prompt without an error code
      if (errorStr.contains('GoogleSignInExceptionCode.canceled') &&
          !errorStr.contains('[16]') &&
          !errorStr.contains('failed')) {
        state = const AuthState.unauthenticated();
        return;
      }

      String userMessage = errorStr;
      if (errorStr.contains('[16]') ||
          errorStr.contains('Account reauth failed') ||
          errorStr.contains('code 10') ||
          errorStr.contains('28444')) {
        userMessage =
            'Google Sign-In failed (check Web Client ID, Android SHA-1, & Test Users in Google Cloud Console). Details: $errorStr';
      }
      state = AuthState.unauthenticated(errorMessage: userMessage);
    }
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

      // Disable cloud sync, but keep user's data locally accessible offline-first.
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

// Global service and repository providers
final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService(supabase: SupabaseConfigService.clientOrNull);
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final authService = ref.watch(authServiceProvider);
  return AuthRepository(authService: authService);
});

final sessionServiceProvider = Provider<SessionService>((ref) {
  // SharedPreferences is available after startup initialization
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
