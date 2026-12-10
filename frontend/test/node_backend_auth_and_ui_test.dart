import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:fintrack/core/constants/routes.dart';
import 'package:fintrack/core/database/isar/collections/account_model.dart';
import 'package:fintrack/core/network/api_client.dart';
import 'package:fintrack/core/router/app_router.dart';
import 'package:fintrack/core/services/auth_service.dart';
import 'package:fintrack/features/auth/presentation/controllers/auth_controller.dart';
import 'package:fintrack/features/auth/providers/auth_provider.dart';
import 'package:fintrack/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:fintrack/features/auth/presentation/screens/login_screen.dart';
import 'package:fintrack/features/auth/presentation/screens/register_screen.dart';

class _RecordingAuthController implements AuthController {
  final List<String> calls = [];
  String? lastOtpChannel;
  String? lastOtpTarget;

  @override
  Future<void> loginWithPassword({
    required String identifier,
    required String password,
  }) async {
    calls.add('login:$identifier');
  }

  @override
  Future<Map<String, dynamic>> requestOtp({
    required String channel,
    required String target,
    required String purpose,
  }) async {
    lastOtpChannel = channel;
    lastOtpTarget = target;
    calls.add('otp:$purpose:$channel:$target');
    return {'ok': true, 'devCode': '123456'};
  }

  @override
  Future<void> registerWithOtp({
    required String displayName,
    String? email,
    String? phone,
    String? password,
    required String otpChannel,
    required String otpCode,
  }) async {
    calls.add('register:$email:$phone:$otpChannel:$otpCode');
  }

  @override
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
    calls.add('verify:$purpose:$channel:$target:$otpCode');
  }

  @override
  Future<Map<String, dynamic>> forgotPassword({
    required String channel,
    required String target,
  }) async {
    calls.add('forgot:$channel:$target');
    return {'ok': true, 'devCode': '654321'};
  }

  @override
  Future<void> resetPassword({
    required String channel,
    required String target,
    required String otpCode,
    required String newPassword,
  }) async {
    calls.add('reset:$channel:$target:$otpCode');
  }

  @override
  Future<void> loginWithGoogle() async => calls.add('google');

  @override
  Future<void> continueAsGuest() async => calls.add('guest');

  @override
  Future<void> logout() async => calls.add('logout');
}

class _StaticAuthNotifier extends StateNotifier<AuthState> implements AuthNotifier {
  _StaticAuthNotifier(super.initial);

  void setTestState(AuthState next) {
    state = next;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('Custom Node Backend ApiClient & AuthService', () {
    test('login, OTP signup/reset, and automatic 401 token refresh work via REST API', () async {
      var pullAttempts = 0;

      final mockHttp = MockClient((request) async {
        final path = request.url.path;

        if (path == '/v1/auth/login' && request.method == 'POST') {
          return http.Response(
            jsonEncode({
              'accessToken': 'expired-access-1',
              'refreshToken': 'refresh-1',
              'expiresAt': DateTime.now().add(const Duration(minutes: 10)).toIso8601String(),
              'user': {
                'id': 'u-1',
                'email': 'test@elvyntra.com',
                'phone': '+919876543210',
                'displayName': 'Elvyntra User',
              },
            }),
            200,
          );
        }

        if (path == '/v1/auth/otp/request') {
          return http.Response(jsonEncode({'ok': true, 'deliveredVia': 'dev_log'}), 200);
        }

        if (path == '/v1/auth/register') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['otpChannel'], 'email');
          expect(body['email'], 'new@elvyntra.com');
          expect(body['phone'], '+919876543210');
          return http.Response(
            jsonEncode({
              'accessToken': 'access-2',
              'refreshToken': 'refresh-2',
              'expiresAt': DateTime.now().add(const Duration(minutes: 15)).toIso8601String(),
              'user': {
                'id': 'u-2',
                'email': 'new@elvyntra.com',
                'phone': '+919876543210',
                'displayName': body['displayName'],
                'emailVerified': true,
              },
            }),
            201,
          );
        }

        if (path == '/v1/auth/refresh') {
          return http.Response(
            jsonEncode({
              'accessToken': 'fresh-access',
              'refreshToken': 'refresh-rotated',
              'expiresAt': DateTime.now().add(const Duration(minutes: 15)).toIso8601String(),
              'user': {
                'id': 'u-2',
                'email': 'new@elvyntra.com',
                'phone': '+919876543210',
                'displayName': 'Aarav',
              },
            }),
            200,
          );
        }

        if (path == '/v1/sync/pull') {
          pullAttempts += 1;
          if (pullAttempts == 1) {
            return http.Response(jsonEncode({'error': 'UNAUTHORIZED', 'message': 'Expired'}), 401);
          }
          expect(request.headers['Authorization'], 'Bearer fresh-access');
          return http.Response(jsonEncode({'accounts': [], 'transactions': []}), 200);
        }

        return http.Response('{}', 200);
      });

      final client = FinTrackApiClient(
        baseUrl: 'https://api.elvyntra.com',
        httpClient: mockHttp,
      );
      final authService = AuthService(apiClient: client);

      final loggedUser = await authService.loginWithPassword(
        identifier: 'test@elvyntra.com',
        password: 'Password123!',
      );
      expect(loggedUser.email, 'test@elvyntra.com');

      await authService.requestOtp(
        channel: 'email',
        target: 'new@elvyntra.com',
        purpose: 'signup',
      );
      final registeredUser = await authService.registerWithOtp(
        displayName: 'Aarav',
        email: 'new@elvyntra.com',
        phone: '+919876543210',
        password: 'Password123!',
        otpChannel: 'email',
        otpCode: '123456',
      );
      expect(registeredUser.id, 'u-2');
      expect(registeredUser.emailVerified, isTrue);

      final pull = await client.getJson('/v1/sync/pull');
      expect(pullAttempts, 2);
      expect(pull['accounts'], isEmpty);
      expect(client.refreshToken, 'refresh-rotated');
    });
  });

  group('Multi-Channel Auth Screens', () {
    testWidgets('LoginScreen supports Password, Google, Guest, and navigation to Register & Forgot Password without OTP Login',
        (tester) async {
      final controller = _RecordingAuthController();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(
              (_) => _StaticAuthNotifier(const AuthState.unauthenticated()),
            ),
            authControllerProvider.overrideWithValue(controller),
          ],
          child: const MaterialApp(home: LoginScreen()),
        ),
      );

      expect(find.text('Email or Phone Number'), findsOneWidget);
      expect(find.text('Forgot Password?'), findsOneWidget);
      expect(find.text('Continue with Google'), findsOneWidget);
      expect(find.text('Continue without Login'), findsOneWidget);
      expect(find.text('Create Account'), findsOneWidget);
      expect(find.text('OTP Login'), findsNothing);

      await tester.enterText(find.byType(TextFormField).at(0), 'user@elvyntra.com');
      await tester.enterText(find.byType(TextFormField).at(1), 'Secret123!');
      await tester.ensureVisible(find.text('Sign In'));
      await tester.tap(find.text('Sign In'));
      await tester.pump();
      expect(controller.calls, contains('login:user@elvyntra.com'));
    });

    testWidgets('RegisterScreen validates Email, Phone, Password, and Email OTP flow',
        (tester) async {
      final controller = _RecordingAuthController();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authControllerProvider.overrideWithValue(controller),
          ],
          child: const MaterialApp(home: RegisterScreen()),
        ),
      );

      await tester.enterText(find.byType(TextFormField).at(0), 'Diya Patel');
      await tester.enterText(find.byType(TextFormField).at(1), 'diya@elvyntra.com');
      await tester.enterText(find.byType(TextFormField).at(2), '+919876543210');
      await tester.enterText(find.byType(TextFormField).at(3), 'Password123!');

      await tester.ensureVisible(find.text('Send OTP'));
      await tester.tap(find.text('Send OTP'));
      await tester.pumpAndSettle();
      expect(controller.calls, contains('otp:signup:email:diya@elvyntra.com'));
      expect(find.text('Resend (2:30)'), findsOneWidget);

      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Resend (2:29)'), findsOneWidget);

      await tester.pump(const Duration(seconds: 149));
      expect(find.text('Resend'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField).at(4), '123456');
      await tester.ensureVisible(find.text('Verify OTP & Create Account'));
      await tester.tap(find.text('Verify OTP & Create Account'));
      await tester.pump();
      expect(
        controller.calls,
        contains('register:diya@elvyntra.com:+919876543210:email:123456'),
      );
    });

    testWidgets('ForgotPasswordScreen sends email reset OTP and submits new password',
        (tester) async {
      final controller = _RecordingAuthController();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authControllerProvider.overrideWithValue(controller),
          ],
          child: const MaterialApp(home: ForgotPasswordScreen()),
        ),
      );

      await tester.enterText(find.byType(TextFormField).at(0), 'diya@elvyntra.com');
      await tester.tap(find.text('Send Code'));
      await tester.pumpAndSettle();
      expect(controller.calls, contains('forgot:email:diya@elvyntra.com'));
      expect(find.text('Resend (2:30)'), findsOneWidget);

      await tester.pump(const Duration(seconds: 150));
      expect(find.text('Resend'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField).at(1), '654321');
      await tester.enterText(find.byType(TextFormField).at(2), 'NewPassword99!');
      await tester.ensureVisible(find.widgetWithText(FilledButton, 'Reset Password'));
      await tester.tap(find.widgetWithText(FilledButton, 'Reset Password'));
      await tester.pump();
      expect(controller.calls, contains('reset:email:diya@elvyntra.com:654321'));
    });
  });

  group('Sync JSON parsing and GoRouter auth navigation', () {
    test('AccountModel.fromJson tolerates stringified Postgres BIGINT color_value and numeric balance', () {
      final account = AccountModel.fromJson({
        'id': 'acc-1',
        'name': 'Wallet',
        'type': 'Cash',
        'balance': '1250.75',
        'icon': 'wallet',
        'color_value': '4282339765',
        'is_archived': false,
        'is_deleted': false,
        'created_at': '2026-12-09T10:00:00.000Z',
        'updated_at': '2026-12-09T10:00:00.000Z',
      });

      expect(account.colorValue, 4282339765);
      expect(account.balance, 1250.75);
    });

    testWidgets('GoRouter navigates cleanly off LoginScreen after Google auth from both unauthenticated and pushed guest routes',
        (tester) async {
      final notifier = _StaticAuthNotifier(const AuthState.unauthenticated());
      final fakeUser = const AuthUser(
        id: 'u-google-1',
        email: 'arinteriorgroup@gmail.com',
        displayName: 'AR Interior',
        emailVerified: true,
      );

      final container = ProviderContainer(
        overrides: [
          authProvider.overrideWith((_) => notifier),
          authControllerProvider.overrideWith(
            (ref) => _InteractiveFakeAuthController(notifier, fakeUser),
          ),
        ],
      );
      addTearDown(container.dispose);

      final listenable = container.read(routerRefreshListenableProvider);

      // Build router equivalent to routerProvider to test redirect + LoginScreen interaction
      late GoRouter router;
      router = GoRouter(
        initialLocation: AppRoutes.login,
        refreshListenable: listenable,
        redirect: (context, state) {
          final status = container.read(authProvider).status;
          final matchedLocation = state.matchedLocation;
          final isLoggingIn = matchedLocation == AppRoutes.login;
          final isSplashing = matchedLocation == AppRoutes.splash;
          final isOnboarding = matchedLocation == AppRoutes.onboarding;
          if (status == AuthStatus.loading) return null;
          if (status == AuthStatus.unauthenticated || status == AuthStatus.error) {
            if (!isLoggingIn && !isOnboarding && !isSplashing) {
              return AppRoutes.login;
            }
          }
          if (status == AuthStatus.authenticated) {
            if (isLoggingIn || isOnboarding) {
              return AppRoutes.home;
            }
          } else if (status == AuthStatus.guest) {
            if (isOnboarding) {
              return AppRoutes.home;
            }
          }
          return null;
        },
        routes: [
          GoRoute(
            path: AppRoutes.login,
            builder: (_, _) => const LoginScreen(),
          ),
          GoRoute(
            path: AppRoutes.home,
            builder: (context, _) => Scaffold(
              body: Column(
                children: [
                  const Text('HOME_SCREEN'),
                  ElevatedButton(
                    onPressed: () => context.push(AppRoutes.login),
                    child: const Text('Go Login'),
                  ),
                ],
              ),
            ),
          ),
        ],
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Unauthenticated on /login -> tap Continue without Login -> should land on /home
      await tester.ensureVisible(find.text('Continue without Login'));
      await tester.tap(find.text('Continue without Login'));
      await tester.pumpAndSettle();
      expect(find.text('HOME_SCREEN'), findsOneWidget);
      expect(find.text('Continue without Login'), findsNothing);

      // 2. Guest pushed /login on top of /home -> tap Continue with Google -> should return to /home cleanly
      await tester.tap(find.text('Go Login'));
      await tester.pumpAndSettle();
      expect(find.text('Continue with Google'), findsOneWidget);

      await tester.ensureVisible(find.text('Continue with Google'));
      await tester.tap(find.text('Continue with Google'));
      await tester.pumpAndSettle();
      expect(find.text('HOME_SCREEN'), findsOneWidget);
      expect(find.text('Continue with Google'), findsNothing);

      // 3. Guest pushed /login -> tap Create Account -> RegisterScreen -> register -> should return cleanly to /home
      notifier.setTestState(const AuthState.guest());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Go Login'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Create Account'));
      await tester.tap(find.text('Create Account'));
      await tester.pumpAndSettle();
      expect(find.text('Create your FinTrack ID'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField).at(0), 'AR Admin');
      await tester.enterText(find.byType(TextFormField).at(1), 'Arinteriorgroup@gmail.com');
      await tester.enterText(find.byType(TextFormField).at(2), '+919876543210');
      await tester.enterText(find.byType(TextFormField).at(3), 'A.R.GROUP2019');
      await tester.enterText(find.byType(TextFormField).at(4), '123456');
      await tester.ensureVisible(find.text('Verify OTP & Create Account'));
      await tester.tap(find.text('Verify OTP & Create Account'));
      await tester.pumpAndSettle();
      expect(find.text('HOME_SCREEN'), findsOneWidget);
      expect(find.text('Create your FinTrack ID'), findsNothing);
      expect(find.text('Continue with Google'), findsNothing);
    });
  });

  group('Cross-Device Google OAuth & Fallback Helpers', () {
    test('shouldFallbackFromNativeGoogleSignIn falls back on config/plugin errors but not user cancel', () {
      expect(
        AuthService.shouldFallbackFromNativeGoogleSignIn(
          const GoogleSignInException(
            code: GoogleSignInExceptionCode.clientConfigurationError,
            description: 'SHA-1 mismatch',
          ),
        ),
        isTrue,
      );
      expect(
        AuthService.shouldFallbackFromNativeGoogleSignIn(
          const GoogleSignInException(
            code: GoogleSignInExceptionCode.unknownError,
            description: 'Credential Manager failed',
          ),
        ),
        isTrue,
      );
      expect(
        AuthService.shouldFallbackFromNativeGoogleSignIn(
          PlatformException(code: 'sign_in_failed', message: 'ApiException: 10'),
        ),
        isTrue,
      );
      expect(
        AuthService.shouldFallbackFromNativeGoogleSignIn(
          MissingPluginException('missing'),
        ),
        isTrue,
      );
      expect(
        AuthService.shouldFallbackFromNativeGoogleSignIn(
          const GoogleSignInException(
            code: GoogleSignInExceptionCode.canceled,
          ),
        ),
        isFalse,
      );
      expect(
        AuthService.shouldFallbackFromNativeGoogleSignIn(
          PlatformException(code: 'CANCELED', message: 'User canceled'),
        ),
        isFalse,
      );
    });

    test('buildGoogleAuthUri and extractIdTokenFromCallbackUri validate state and tokens', () {
      final uri = AuthService.buildGoogleAuthUri(
        baseUrl: 'https://fintrack-backend-agez.onrender.com/',
        clientId: 'web-client-id',
        nonce: 'nonce-123',
        state: 'state-abc',
      );
      expect(uri.host, 'accounts.google.com');
      expect(
        uri.queryParameters['redirect_uri'],
        'https://fintrack-backend-agez.onrender.com/v1/auth/google/callback',
      );
      expect(uri.queryParameters['response_type'], 'id_token');
      expect(uri.queryParameters['state'], 'state-abc');

      final queryCallback = Uri.parse(
        'fintrack://auth/callback?id_token=google-tok-1&state=state-abc',
      );
      expect(AuthService.extractIdTokenFromCallbackUri(queryCallback, 'state-abc'), 'google-tok-1');

      final fragmentCallback = Uri.parse(
        'fintrack://auth/callback#id_token=google-tok-2&state=state-abc',
      );
      expect(
        AuthService.extractIdTokenFromCallbackUri(fragmentCallback, 'state-abc'),
        'google-tok-2',
      );

      expect(
        () => AuthService.extractIdTokenFromCallbackUri(
          Uri.parse('fintrack://auth/callback?id_token=x&state=wrong'),
          'state-abc',
        ),
        throwsA(isA<BackendAuthException>()),
      );
      expect(
        () => AuthService.extractIdTokenFromCallbackUri(
          Uri.parse('fintrack://auth/callback?error=access_denied&state=state-abc'),
          'state-abc',
        ),
        throwsA(isA<BackendAuthException>()),
      );
    });
  });
}

class _InteractiveFakeAuthController extends _RecordingAuthController {
  final _StaticAuthNotifier _notifier;
  final AuthUser _user;

  _InteractiveFakeAuthController(this._notifier, this._user);

  @override
  Future<void> continueAsGuest() async {
    calls.add('guest');
    _notifier.setTestState(const AuthState.loading());
    await Future<void>.delayed(const Duration(milliseconds: 10));
    _notifier.setTestState(const AuthState.guest());
  }

  @override
  Future<void> loginWithGoogle() async {
    calls.add('google');
    _notifier.setTestState(const AuthState.loading());
    await Future<void>.delayed(const Duration(milliseconds: 10));
    _notifier.setTestState(AuthState.authenticated(_user));
  }

  @override
  Future<void> registerWithOtp({
    required String displayName,
    String? email,
    String? phone,
    String? password,
    required String otpChannel,
    required String otpCode,
  }) async {
    calls.add('register:$email:$phone:$otpChannel:$otpCode');
    _notifier.setTestState(const AuthState.loading());
    await Future<void>.delayed(const Duration(milliseconds: 10));
    _notifier.setTestState(AuthState.authenticated(_user));
  }
}
