import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:task_manager_mobile/src/models/app_user.dart';
import 'package:task_manager_mobile/src/features/profile/edit_profile_page.dart';
import 'package:task_manager_mobile/src/features/home/home_shell.dart';
import 'package:task_manager_mobile/src/features/profile/profile_view.dart';
import 'package:task_manager_mobile/src/services/api_client.dart';
import 'package:task_manager_mobile/src/state/app_state.dart';
import 'package:task_manager_mobile/src/widgets/sweet_alert.dart';

import 'app_test.dart' show MemoryStore, jsonResponse, user;

Future<void> openProfile(WidgetTester tester, AppState state) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(MaterialApp(home: HomeShell(state: state)));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(NavigationDestination, 'Profile'));
  await tester.pumpAndSettle();
}

AppState signedInState(MockClient client) =>
    AppState(ApiClient(client: client), MemoryStore())
      ..user = AppUser.fromJson(user)
      ..starting = false
      ..readingSession = false
      ..hasLoadedTasks = true;

void main() {
  testWidgets(
    'profile validates, retains failed edits, and saves the server name',
    (tester) async {
      var writes = 0;
      var fail = true;
      final state = signedInState(
        MockClient((request) async {
          if (request.method == 'POST' &&
              request.url.path.endsWith('/profile/otp/send')) {
            return jsonResponse({
              'message': 'Code sent.',
              'masked_email': 'vi***@example.com',
              'expires_in': 600,
              'cooldown': 60,
            });
          }
          if (request.method == 'POST' &&
              request.url.path.endsWith('/profile/otp/verify')) {
            return jsonResponse({
              'message': 'Verified.',
              'verification_token': 'verified-profile-token',
              'expires_in': 900,
            });
          }
          if (request.method == 'PATCH' &&
              request.url.path.endsWith('/profile')) {
            writes++;
            if (fail) return jsonResponse({'message': 'Please retry'}, 500);
            return jsonResponse({
              'user': {...user, 'name': 'Updated Name'},
            });
          }
          return jsonResponse({'tasks': []});
        }),
      );
      await openProfile(tester, state);
      await tester.tap(find.text('Edit profile'));
      await tester.pumpAndSettle();
      expect(find.byType(EditProfilePage), findsOneWidget);
      final nameField = find.byKey(const ValueKey('edit-profile-name-field'));
      await tester.enterText(nameField, '   ');
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      expect(writes, 0);
      expect(find.text('Please enter your name.'), findsOneWidget);
      await tester.enterText(nameField, 'Updated Name');
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('otp-dialog-input')), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('otp-dialog-input')),
        '123456',
      );
      await tester.tap(find.byKey(const ValueKey('otp-dialog-verify-btn')));
      await tester.pumpAndSettle();
      expect(find.text('Please retry'), findsOneWidget);
      expect(state.user!.name, user['name']);
      expect(
        tester
            .widget<TextFormField>(nameField)
            .controller!
            .text,
        'Updated Name',
      );
      fail = false;
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      expect(writes, 2);
      expect(state.user!.name, 'Updated Name');
      expect(find.byType(EditProfilePage), findsNothing);
      expect(find.text('Updated Name'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      state.dispose();
    },
  );

  test('a late profile response cannot restore a signed-out account', () async {
    final response = Completer<http.Response>();
    final state = signedInState(MockClient((_) => response.future));
    final update = state.updateProfileName('New Name');
    final expectation = expectLater(update, throwsA(isA<Exception>()));
    await state.clearSession();
    response.complete(
      jsonResponse({
        'user': {...user, 'name': 'New Name'},
      }),
    );
    await expectation;
    expect(state.user, isNull);
    state.dispose();
  });

  testWidgets('profile supports a narrow screen and enlarged text', (
    tester,
  ) async {
    final state = signedInState(
      MockClient((_) async => jsonResponse({'tasks': []})),
    );
    state.user = const AppUser(
      id: 1,
      name: 'A long account name for accessibility',
      email: 'long.account.address@example.com',
    );
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(1.6)),
          child: child!,
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ProfileView(state: state, onOpenFocus: () {}),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('A long account name for accessibility'), findsOneWidget);
    await tester.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0, -1000),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    state.dispose();
  });

  testWidgets(
    'profile displays essential account info without cloud sync or stats cards',
    (tester) async {
      final state = signedInState(
        MockClient((_) async => jsonResponse({'tasks': []})),
      );
      await openProfile(tester, state);
      expect(find.text('SETTINGS & ACCOUNT'), findsOneWidget);
      expect(find.text('Manage your account and preferences'), findsOneWidget);
      expect(find.text('Account'), findsOneWidget);
      expect(find.text('Preferences'), findsOneWidget);
      expect(find.text('Support'), findsOneWidget);
      expect(find.text('Manage Profile'), findsOneWidget);
      expect(find.text('Edit profile'), findsOneWidget);
      expect(find.text('Data & session'), findsOneWidget);
      expect(find.text('About Work-Mind'), findsOneWidget);
      expect(find.text('Cloud Sync & Linked Storage'), findsNothing);
      expect(find.text('Focus preferences'), findsNothing);
      expect(find.text('Active tasks'), findsNothing);
      expect(find.text('Focus today'), findsNothing);

      await tester.tap(find.text('Edit profile'));
      await tester.pumpAndSettle();
      expect(find.byType(EditProfilePage), findsOneWidget);
      expect(find.byType(WorkMindModalCard), findsNothing);
      expect(find.text('ACCOUNT PROFILE'), findsOneWidget);
      expect(find.text('FULL NAME'), findsOneWidget);
      expect(find.text('SIGN-IN EMAIL'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.byType(EditProfilePage), findsNothing);

      await tester.drag(
        find.byType(CustomScrollView).hitTestable().first,
        const Offset(0, -400),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Data & session'));
      await tester.pumpAndSettle();
      expect(find.byType(WorkMindModalCard), findsOneWidget);
      expect(find.text('PRIVACY & SESSION'), findsOneWidget);
      expect(find.text('Data & Session'), findsOneWidget);
      await tester.tap(find.text('Got It'));
      await tester.pumpAndSettle();
      expect(find.byType(WorkMindModalCard), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      state.dispose();
    },
  );

  testWidgets('SweetAlert renders success, confirm, and error variants cleanly', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SweetAlert(
            type: SweetAlertType.success,
            title: 'Profile Updated!',
            message: 'Changes saved cleanly.',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('SUCCESS'), findsOneWidget);
    expect(find.text('Profile Updated!'), findsOneWidget);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SweetAlert(
            type: SweetAlertType.confirm,
            title: 'Confirm Action',
            message: 'Proceed with change?',
            confirmText: 'Yes',
            cancelText: 'No',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('CONFIRM ACTION'), findsOneWidget);
    expect(find.text('Yes'), findsOneWidget);
    expect(find.text('No'), findsOneWidget);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SweetAlert(
            type: SweetAlertType.error,
            title: 'Request Failed',
            message: 'Unable to connect right now.',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('SOMETHING WENT WRONG'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pending sign-out blocks duplicate requests and allows retry', (
    tester,
  ) async {
    final response = Completer<http.Response>();
    var requests = 0;
    final state = signedInState(
      MockClient((request) {
        if (request.url.path.endsWith('/logout')) {
          requests++;
          return response.future;
        }
        return Future.value(jsonResponse({'tasks': []}));
      }),
    );
    await openProfile(tester, state);
    await tester.drag(
      find.byType(CustomScrollView).hitTestable().first,
      const Offset(0, -1300),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign Out'));
    await tester.pumpAndSettle();
    expect(find.byType(WorkMindModalCard), findsOneWidget);
    expect(find.text('SIGN OUT'), findsOneWidget);
    await tester.tap(
      find.widgetWithText(WorkMindGradientButton, 'Sign Out'),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(
      find.byWidgetPredicate(
        (widget) => widget is ButtonStyleButton && widget.onPressed == null,
      ),
      findsOneWidget,
    );
    await tester.pump();
    expect(requests, 1);
    expect(find.byType(WorkMindModalCard), findsNothing);
    response.complete(jsonResponse({'message': 'Try again'}, 500));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign Out'));
    await tester.pumpAndSettle();
    expect(find.byType(WorkMindModalCard), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    state.dispose();
  });
}
