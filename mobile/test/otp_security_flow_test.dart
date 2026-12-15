import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:task_manager_mobile/src/features/auth/auth_screen.dart';
import 'package:task_manager_mobile/src/features/auth/forgot_password_screen.dart';
import 'package:task_manager_mobile/src/features/profile/account_security_page.dart';
import 'package:task_manager_mobile/src/features/profile/profile_view.dart';
import 'package:task_manager_mobile/src/models/app_user.dart';
import 'package:task_manager_mobile/src/services/api_client.dart';
import 'package:task_manager_mobile/src/state/app_state.dart';
import 'package:task_manager_mobile/src/theme/workmind_theme.dart';

import 'app_test.dart' show MemoryStore, jsonResponse, user;

void main() {
  testWidgets(
    'forgot password verifies OTP and resets password back to sign in',
    (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      String? resetEmail;
      String? verifiedCode;

      final state = AppState(
        ApiClient(
          client: MockClient((request) async {
            final body = request.body.isNotEmpty
                ? jsonDecode(request.body) as Map<String, dynamic>
                : <String, dynamic>{};

            if (request.url.path.endsWith('/forgot-password/send-otp')) {
              return jsonResponse({
                'message': 'Code sent.',
                'masked_email': 'vi***@example.com',
                'expires_in': 600,
                'cooldown': 60,
              });
            }
            if (request.url.path.endsWith('/forgot-password/verify-otp')) {
              verifiedCode = body['otp'] as String?;
              if (verifiedCode != '482910') {
                return jsonResponse({'message': 'Invalid verification code.'}, 422);
              }
              return jsonResponse({
                'message': 'Verified.',
                'verification_token': 'reset-token-abc',
                'expires_in': 900,
              });
            }
            if (request.url.path.endsWith('/forgot-password/reset')) {
              resetEmail = body['email'] as String?;
              expect(body['otp_verification_token'], 'reset-token-abc');
              return jsonResponse({'message': 'Password reset.'});
            }
            return jsonResponse({'tasks': []});
          }),
        ),
        MemoryStore(),
      );
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox());
        state.dispose();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: WorkMindTheme.light(),
          home: AuthScreen(state: state),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('auth-forgot-password-btn')));
      await tester.pumpAndSettle();
      expect(find.byType(ForgotPasswordScreen), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('forgot-email-field')),
        'visal@example.com',
      );
      await tester.tap(find.byKey(const ValueKey('forgot-primary-btn')));
      await tester.pumpAndSettle();

      expect(find.text('Verify OTP code'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('forgot-otp-field')),
        '000000',
      );
      await tester.tap(find.byKey(const ValueKey('forgot-primary-btn')));
      await tester.pumpAndSettle();
      expect(find.text('Invalid verification code.'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('forgot-otp-field')),
        '482910',
      );
      await tester.tap(find.byKey(const ValueKey('forgot-primary-btn')));
      await tester.pumpAndSettle();

      expect(find.text('Set new password'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('forgot-new-password')),
        'NewPass!123',
      );
      await tester.enterText(
        find.byKey(const ValueKey('forgot-confirm-password')),
        'NewPass!123',
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('forgot-primary-btn')),
      );
      await tester.tap(find.byKey(const ValueKey('forgot-primary-btn')));
      await tester.pumpAndSettle();

      expect(find.byType(ForgotPasswordScreen), findsNothing);
      expect(find.byType(AuthScreen), findsOneWidget);
      expect(find.text('visal@example.com'), findsOneWidget);
      expect(resetEmail, 'visal@example.com');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'AccountSecurityPage verifies OTP when changing email and password in dark mode',
    (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      String? lastOtpPurpose;
      String? updatedEmail;
      bool passwordChanged = false;

      final state = AppState(
        ApiClient(
          client: MockClient((request) async {
            final body = request.body.isNotEmpty
                ? jsonDecode(request.body) as Map<String, dynamic>
                : <String, dynamic>{};

            if (request.url.path.endsWith('/profile/otp/send')) {
              lastOtpPurpose = body['purpose'] as String?;
              return jsonResponse({
                'message': 'Code sent.',
                'masked_email': lastOtpPurpose == 'email_change'
                    ? 'ne***@example.com'
                    : 'vi***@example.com',
                'expires_in': 600,
                'cooldown': 60,
              });
            }
            if (request.url.path.endsWith('/profile/otp/verify')) {
              return jsonResponse({
                'message': 'Verified.',
                'verification_token': 'token-${body['purpose']}',
                'expires_in': 900,
              });
            }
            if (request.method == 'PATCH' &&
                request.url.path.endsWith('/profile/email')) {
              updatedEmail = body['new_email'] as String?;
              expect(body['otp_verification_token'], 'token-email_change');
              return jsonResponse({
                'message': 'Updated.',
                'user': {...user, 'email': updatedEmail},
              });
            }
            if (request.method == 'PATCH' &&
                request.url.path.endsWith('/profile/password')) {
              passwordChanged = true;
              expect(body['otp_verification_token'], 'token-password_change');
              return jsonResponse({
                'message': 'Updated.',
                'user': {...user, 'email': updatedEmail ?? user['email']},
              });
            }
            return jsonResponse({'tasks': []});
          }),
        ),
        MemoryStore(),
      )
        ..user = AppUser.fromJson(user)
        ..starting = false
        ..readingSession = false
        ..hasLoadedTasks = true;

      addTearDown(() async {
        await tester.pumpWidget(const SizedBox());
        state.dispose();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: WorkMindTheme.dark(),
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: ProfileView(state: state, onOpenFocus: () {}),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('profile-account-security')));
      await tester.pumpAndSettle();
      expect(find.byType(AccountSecurityPage), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('security-new-email')),
        'new.visal@example.com',
      );
      await tester.enterText(
        find.byKey(const ValueKey('security-email-current-password')),
        'Current!123',
      );
      await tester.tap(find.byKey(const ValueKey('security-update-email-btn')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('otp-dialog-input')), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('otp-dialog-input')),
        '112233',
      );
      await tester.tap(find.byKey(const ValueKey('otp-dialog-verify-btn')));
      await tester.pumpAndSettle();

      expect(updatedEmail, 'new.visal@example.com');
      expect(state.user!.email, 'new.visal@example.com');

      await tester.enterText(
        find.byKey(const ValueKey('security-current-password')),
        'Current!123',
      );
      await tester.enterText(
        find.byKey(const ValueKey('security-new-password')),
        'StrongPass!99',
      );
      await tester.enterText(
        find.byKey(const ValueKey('security-confirm-password')),
        'StrongPass!99',
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('security-update-password-btn')),
      );
      await tester.tap(
        find.byKey(const ValueKey('security-update-password-btn')),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('otp-dialog-input')),
        '445566',
      );
      await tester.tap(find.byKey(const ValueKey('otp-dialog-verify-btn')));
      await tester.pumpAndSettle();

      expect(passwordChanged, isTrue);
      expect(tester.takeException(), isNull);
    },
  );
}
