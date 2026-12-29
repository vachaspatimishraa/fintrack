import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fintrack/core/network/api_client.dart';
import 'package:fintrack/core/services/session_service.dart';
import 'package:fintrack/core/services/sync_service.dart';
import 'package:fintrack/features/accounts/presentation/widgets/empty_account_view.dart';
import 'package:fintrack/features/analytics/domain/repositories/analytics_repository.dart';
import 'package:fintrack/features/analytics/presentation/controllers/monthly_report_controller.dart';
import 'package:fintrack/features/auth/data/repositories/auth_repository.dart';
import 'package:fintrack/features/auth/providers/auth_provider.dart';
import 'package:fintrack/features/settings/domain/entities/settings_entity.dart';
import 'package:fintrack/features/settings/domain/repositories/settings_repository.dart';
import 'package:fintrack/features/settings/presentation/screens/settings_screen.dart';
import 'package:fintrack/features/settings/providers/settings_provider.dart';
import 'package:fintrack/features/sync/providers/sync_provider.dart';

class _FakeAuthRepository implements AuthRepository {
  final StreamController<AuthSessionEvent> _controller =
      StreamController<AuthSessionEvent>.broadcast();
  AuthUser? _currentUser;
  int signOutCalls = 0;

  @override
  AuthUser? get currentUser => _currentUser;

  @override
  bool get hasSession => _currentUser != null;

  @override
  Stream<AuthSessionEvent> get authStateChanges => _controller.stream;

  void emitAuth(AuthChangeEvent event, AuthUser? user) {
    _currentUser = user;
    _controller.add(AuthSessionEvent(event, user));
  }

  @override
  Future<AuthUser> signInWithGoogle() async => _currentUser!;

  @override
  Future<AuthUser> registerWithOtp({
    required String displayName,
    String? email,
    String? phone,
    String? password,
    required String otpChannel,
    required String otpCode,
  }) async {
    final created = AuthUser(
      id: 'new-user-99',
      email: email,
      phone: phone,
      displayName: displayName,
    );
    emitAuth(AuthChangeEvent.signedIn, created);
    return created;
  }

  @override
  Future<void> signOut() async {
    signOutCalls += 1;
    _currentUser = null;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  void dispose() {
    _controller.close();
  }
}

class _FakeSyncService implements SyncService {
  final StreamController<int> _pendingController =
      StreamController<int>.broadcast();
  final StreamController<bool> _syncController =
      StreamController<bool>.broadcast();

  final List<String> events = <String>[];
  Completer<void>? triggerSyncCompleter;
  int triggerSyncCount = 0;

  @override
  Stream<int> get onPendingCountChanged => _pendingController.stream;

  @override
  Stream<bool> get onSyncStatusChanged => _syncController.stream;

  @override
  Future<void> claimGuestDataForUser(String userId) async {
    events.add('claim:$userId');
  }

  @override
  Future<void> detachUserDataToLocal(String previousUserId) async {
    events.add('detach:$previousUserId');
  }

  @override
  Future<void> triggerSync() async {
    triggerSyncCount += 1;
    events.add('sync');
    _syncController.add(true);
    if (triggerSyncCompleter != null) {
      await triggerSyncCompleter!.future;
    }
    _syncController.add(false);
  }

  @override
  void dispose() {
    _pendingController.close();
    _syncController.close();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSettingsRepository implements SettingsRepository {
  SettingsEntity current = const SettingsEntity();

  @override
  Future<SettingsEntity> loadSettings() async => current;

  @override
  Future<void> updateSettings(SettingsEntity settings) async {
    current = settings;
  }

  @override
  Future<void> updateAppLock(bool enabled) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _StaticSyncNotifier extends SyncNotifier {
  _StaticSyncNotifier(super.syncService, super.ref, SyncState initial) {
    state = initial;
  }
}

class _StaticAuthNotifier extends StateNotifier<AuthState>
    implements AuthNotifier {
  _StaticAuthNotifier(super.initial);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAnalyticsRepository implements AnalyticsRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

AuthUser _fakeUser(String id, {String email = 'user@example.com'}) {
  return AuthUser(
    id: id,
    email: email,
    displayName: 'FinTrack Tester',
  );
}

void main() {
  group('Offline-first & Cloud Sync Lifecycle', () {
    test('SyncService.entityPriority orders parents before dependent entities', () {
      expect(
        SyncService.entityPriority('account'),
        lessThan(SyncService.entityPriority('transaction')),
      );
      expect(
        SyncService.entityPriority('category'),
        lessThan(SyncService.entityPriority('budget')),
      );
      expect(
        SyncService.entityPriority('account'),
        lessThan(SyncService.entityPriority('budget')),
      );
      expect(
        SyncService.entityPriority('budget'),
        lessThan(SyncService.entityPriority('transaction')),
      );
      expect(
        SyncService.entityPriority('goal'),
        lessThan(SyncService.entityPriority('transaction')),
      );
    });

    test(
      'Sign-in opens authenticated immediately after claiming guest data while sync runs in background',
      () async {
        SharedPreferences.setMockInitialValues({'auth_guest_mode_enabled': true});
        final prefs = await SharedPreferences.getInstance();
        final sessionService = SessionService(prefs);
        final fakeAuthRepo = _FakeAuthRepository();
        final fakeSync = _FakeSyncService()
          ..triggerSyncCompleter = Completer<void>();
        final fakeSettings = _FakeSettingsRepository();

        final container = ProviderContainer(
          overrides: [
            authRepositoryProvider.overrideWithValue(fakeAuthRepo),
            syncServiceProvider.overrideWithValue(fakeSync),
            sessionServiceProvider.overrideWithValue(sessionService),
            settingsRepositoryProvider.overrideWithValue(fakeSettings),
          ],
        );
        addTearDown(() {
          container.dispose();
          fakeAuthRepo.dispose();
          fakeSync.dispose();
        });

        container.read(authProvider);
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(container.read(authProvider).status, AuthStatus.guest);
        expect(fakeSync.triggerSyncCount, 0);

        final user = _fakeUser('user-abc');
        fakeAuthRepo.emitAuth(AuthChangeEvent.signedIn, user);

        // Allow microtasks for claimGuestDataForUser + AuthState.authenticated emission,
        // BEFORE completing the network sync Completer.
        await Future<void>.delayed(const Duration(milliseconds: 20));

        final state = container.read(authProvider);
        expect(state.status, AuthStatus.authenticated);
        expect(state.user?.id, 'user-abc');
        expect(fakeSync.events.first, 'claim:user-abc');
        expect(fakeSync.triggerSyncCount, 1);
        expect(fakeSync.triggerSyncCompleter!.isCompleted, isFalse);

        // Complete background sync cleanly
        fakeSync.triggerSyncCompleter!.complete();
        await Future<void>.delayed(Duration.zero);
      },
    );

    test(
      'Sign-out detaches user data to local guest records and stays in guest mode',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final sessionService = SessionService(prefs);
        final user = _fakeUser('user-keep-local');
        final fakeAuthRepo = _FakeAuthRepository().._currentUser = user;
        final fakeSync = _FakeSyncService();
        final fakeSettings = _FakeSettingsRepository();

        final container = ProviderContainer(
          overrides: [
            authRepositoryProvider.overrideWithValue(fakeAuthRepo),
            syncServiceProvider.overrideWithValue(fakeSync),
            sessionServiceProvider.overrideWithValue(sessionService),
            settingsRepositoryProvider.overrideWithValue(fakeSettings),
          ],
        );
        addTearDown(() {
          container.dispose();
          fakeAuthRepo.dispose();
          fakeSync.dispose();
        });

        container.read(authProvider);
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(container.read(authProvider).status, AuthStatus.authenticated);

        await container.read(authProvider.notifier).signOut();

        expect(fakeSync.events, contains('detach:user-keep-local'));
        expect(fakeAuthRepo.signOutCalls, 1);
        expect(sessionService.isGuestModeEnabled(), isTrue);
        expect(container.read(authProvider).status, AuthStatus.guest);
      },
    );

    test(
      'Creating an account via registerWithOtp claims guest data and triggers sync once without double-firing',
      () async {
        SharedPreferences.setMockInitialValues({'auth_guest_mode_enabled': true});
        final prefs = await SharedPreferences.getInstance();
        final sessionService = SessionService(prefs);
        final fakeAuthRepo = _FakeAuthRepository();
        final fakeSync = _FakeSyncService();
        final fakeSettings = _FakeSettingsRepository();

        final container = ProviderContainer(
          overrides: [
            authRepositoryProvider.overrideWithValue(fakeAuthRepo),
            syncServiceProvider.overrideWithValue(fakeSync),
            sessionServiceProvider.overrideWithValue(sessionService),
            settingsRepositoryProvider.overrideWithValue(fakeSettings),
          ],
        );
        addTearDown(() {
          container.dispose();
          fakeAuthRepo.dispose();
          fakeSync.dispose();
        });

        container.read(authProvider);
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(container.read(authProvider).status, AuthStatus.guest);

        await container.read(authProvider.notifier).registerWithOtp(
              displayName: 'Offline User',
              email: 'offline@elvyntra.com',
              phone: '+919876543210',
              password: 'Password123!',
              otpChannel: 'email',
              otpCode: '123456',
            );
        await Future<void>.delayed(const Duration(milliseconds: 20));

        expect(container.read(authProvider).status, AuthStatus.authenticated);
        expect(container.read(authProvider).user?.id, 'new-user-99');
        expect(fakeSync.events.where((e) => e == 'claim:new-user-99').length, 1);
        expect(fakeSync.triggerSyncCount, 1);
      },
    );

    test('MonthlyReportController date helpers work deterministically', () {
      final controller = MonthlyReportController(
        _FakeAnalyticsRepository(),
        ProviderContainer().read(Provider<Ref>((ref) => ref)),
      );
      expect(controller.monthLabel(DateTime(2026, 11, 1)), 'November 2026');
      expect(controller.previousMonth(DateTime(2026, 1, 1)), DateTime(2025, 12, 1));
      expect(controller.nextMonth(DateTime(2026, 12, 1)), DateTime(2027, 1, 1));
    });
  });

  group('Seamless Offline-First UI Regressions', () {
    testWidgets(
      'EmptyAccountView shows non-blocking backup status only while authenticated sync runs',
      (tester) async {
        final fakeSync = _FakeSyncService();
        addTearDown(fakeSync.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              syncServiceProvider.overrideWithValue(fakeSync),
              authProvider.overrideWith(
                (ref) => _StaticAuthNotifier(
                  AuthState.authenticated(_fakeUser('u-1')),
                ),
              ),
              syncStatusProvider.overrideWith(
                (ref) => _StaticSyncNotifier(
                  fakeSync,
                  ref,
                  SyncState(isSyncing: true, pendingCount: 0),
                ),
              ),
            ],
            child: const MaterialApp(
              home: Scaffold(body: EmptyAccountView()),
            ),
          ),
        );

        expect(find.text('Checking cloud backup...'), findsOneWidget);
        expect(find.text('Offline Mode'), findsNothing);
      },
    );

    testWidgets(
      'SettingsScreen hides offline banners and guest logout clutter',
      (tester) async {
        final fakeSync = _FakeSyncService();
        addTearDown(fakeSync.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              syncServiceProvider.overrideWithValue(fakeSync),
              settingsProvider.overrideWith(
                (ref) => Stream.value(const SettingsEntity()),
              ),
              authProvider.overrideWith(
                (ref) => _StaticAuthNotifier(const AuthState.guest()),
              ),
              syncStatusProvider.overrideWith(
                (ref) => _StaticSyncNotifier(
                  fakeSync,
                  ref,
                  SyncState(isSyncing: false, pendingCount: 0),
                ),
              ),
            ],
            child: const MaterialApp(home: SettingsScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Settings are managed locally.'), findsNothing);
        expect(find.text('Offline'), findsNothing);
        expect(find.text('Sign in with Google'), findsOneWidget);
        expect(find.text('Logout'), findsNothing);
      },
    );
  });
}
