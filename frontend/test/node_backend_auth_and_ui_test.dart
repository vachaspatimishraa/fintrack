import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:fintrack/core/network/api_client.dart';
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

      await tester.enterText(find.byType(TextFormField).at(1), '654321');
      await tester.enterText(find.byType(TextFormField).at(2), 'NewPassword99!');
      await tester.ensureVisible(find.widgetWithText(FilledButton, 'Reset Password'));
      await tester.tap(find.widgetWithText(FilledButton, 'Reset Password'));
      await tester.pump();
      expect(controller.calls, contains('reset:email:diya@elvyntra.com:654321'));
    });
  });
}
