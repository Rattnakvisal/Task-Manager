import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:task_manager_mobile/src/app.dart';
import 'package:task_manager_mobile/src/models/app_user.dart';
import 'package:task_manager_mobile/src/features/profile/edit_profile_page.dart';
import 'package:task_manager_mobile/src/features/home/home_shell.dart';
import 'package:task_manager_mobile/src/features/profile/profile_view.dart';
import 'package:task_manager_mobile/src/features/onboarding/workspace_onboarding_screen.dart';
import 'package:task_manager_mobile/src/services/api_client.dart';
import 'package:task_manager_mobile/src/state/app_state.dart';

import 'app_test.dart' show MemoryStore, jsonResponse;

Map<String, dynamic> _incompleteUser() => {
  'id': 2,
  'name': 'Chun Rattnakvisal',
  'email': 'chunrattnakvisal246@gmail.com',
  'onboarding_completed': false,
  'profile': {
    'headline': null,
    'bio': null,
    'city': null,
    'country': null,
    'profile_sections': ['work', 'study', 'other'],
    'skills': [],
    'interests': [],
    'completion_percentage': 20,
  },
  'ai_preference': null,
};

Map<String, dynamic> _completedUser() => {
  'id': 2,
  'name': 'Chun Rattnakvisal',
  'email': 'chunrattnakvisal246@gmail.com',
  'onboarding_completed': true,
  'onboarding_completed_at': '2026-12-01T10:00:00Z',
  'profile': {
    'headline': 'Software Developer',
    'bio': 'Building clean Laravel & Flutter apps.',
    'city': 'Phnom Penh',
    'country': 'Cambodia',
    'profile_sections': ['work', 'study', 'other'],
    'work_status': 'freelancer',
    'job_title': 'Software Developer',
    'company': 'Acleda Bank',
    'industry': 'Technology',
    'study_status': 'student',
    'education_level': 'bachelor',
    'institution': 'Acleda University Of Business',
    'field_of_study': 'Software Engineering',
    'skills': ['Laravel', 'Flutter', 'PostgreSQL'],
    'interests': ['Architecture', 'Testing'],
    'website': 'https://taskflow-ai-kh.vercel.app',
    'completion_percentage': 100,
  },
  'ai_preference': {
    'occupation': 'software_it',
    'experience_level': 'intermediate',
    'learning_interests': ['technology', 'leadership'],
    'assistance_areas': ['technical', 'planning'],
    'other_needs': 'Focus on software development mastery.',
  },
};

void main() {
  testWidgets(
    'incomplete user is routed to website-style WorkspaceOnboardingScreen and completes onboarding',
    (tester) async {
      tester.view.physicalSize = const Size(430, 920);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      Map<String, dynamic>? submittedPayload;
      var completed = false;
      final store = MemoryStore()..values['access_token'] = 'token-123';

      final state = AppState(
        ApiClient(
          client: MockClient((request) async {
            if (request.url.path.endsWith('/me')) {
              return jsonResponse({
                'user': completed ? _completedUser() : _incompleteUser(),
              });
            }
            if (request.method == 'POST' &&
                request.url.path.endsWith('/onboarding')) {
              submittedPayload =
                  jsonDecode(request.body) as Map<String, dynamic>;
              completed = true;
              return jsonResponse({
                'message': 'Welcome to WorkMind!',
                'user': _completedUser(),
              });
            }
            if (request.url.path.endsWith('/alerts')) {
              return jsonResponse({'notifications': [], 'unread_count': 0});
            }
            return jsonResponse({'tasks': []});
          }),
        ),
        store,
      );

      addTearDown(() async {
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 1));
        state.dispose();
      });

      await tester.pumpWidget(TaskManagerApp(state: state));
      await tester.pumpAndSettle();

      expect(find.byType(WorkspaceOnboardingScreen), findsOneWidget);
      expect(find.byType(HomeShell), findsNothing);
      expect(find.text('Let’s make WorkMind yours'), findsOneWidget);
      expect(find.text('chunrattnakvisal246@gmail.com'), findsWidgets);

      await tester.enterText(
        find.byKey(const ValueKey('onboarding-headline-field')),
        'Software Developer',
      );
      await tester.pump();
      expect(find.text('Software Developer'), findsWidgets);

      await tester.tap(
        find.byKey(const ValueKey('onboarding-continue-button')),
      );
      await tester.pumpAndSettle();
      expect(find.text('What describes your world?'), findsOneWidget);
      expect(find.text('Work information'), findsOneWidget);
      expect(find.text('Study information'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey('onboarding-continue-button')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Personalize Nova'), findsOneWidget);
      expect(find.text('Profile Summary'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey('onboarding-finish-button')),
      );
      await tester.pumpAndSettle();

      expect(submittedPayload, isNotNull);
      expect(submittedPayload!['name'], 'Chun Rattnakvisal');
      expect(submittedPayload!['headline'], 'Software Developer');
      expect(submittedPayload!['profile_sections'], isNotEmpty);
      expect(state.user!.onboardingCompleted, isTrue);
      expect(find.byType(HomeShell), findsOneWidget);
      expect(find.byType(WorkspaceOnboardingScreen), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('WorkspaceOnboardingScreen renders cleanly on narrow screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final state = AppState(
      ApiClient(client: MockClient((_) async => jsonResponse({'tasks': []}))),
      MemoryStore(),
    )..user = AppUser.fromJson(_incompleteUser());

    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      state.dispose();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 568),
            textScaler: TextScaler.linear(1.4),
          ),
          child: WorkspaceOnboardingScreen(state: state),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('ProfileView renders full user info and opens Workspace setup', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final state = AppState(
      ApiClient(client: MockClient((_) async => jsonResponse({'tasks': []}))),
      MemoryStore(),
    )
      ..user = AppUser.fromJson(_completedUser())
      ..starting = false
      ..readingSession = false
      ..hasLoadedTasks = true;

    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      state.dispose();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ProfileView(state: state, onOpenFocus: () {}),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('SETTINGS & ACCOUNT'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
    expect(find.text('Manage your account and preferences'), findsOneWidget);
    expect(find.byKey(const ValueKey('profile-setup-action')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('profile-notification-bell')),
      findsOneWidget,
    );
    expect(find.text('Chun Rattnakvisal'), findsOneWidget);
    expect(find.text('chunrattnakvisal246@gmail.com'), findsOneWidget);
    expect(find.text('Account'), findsOneWidget);
    expect(find.text('Preferences'), findsOneWidget);
    expect(find.text('Support'), findsOneWidget);
    expect(find.text('Manage Profile'), findsOneWidget);
    expect(find.text('100%'), findsOneWidget);
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    expect(find.text('Workspace & profile setup'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('profile-language-toggle')));
    await tester.pumpAndSettle();
    expect(find.text('ការកំណត់ និងគណនី'), findsOneWidget);
    expect(find.text('ប្រវត្តិរូប'), findsOneWidget);
    expect(find.text('គណនី'), findsOneWidget);
    expect(find.text('ខ្មែរ'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('profile-language-toggle')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Manage Profile'));
    await tester.pumpAndSettle();

    expect(find.byType(ProfileDetailsScreen), findsOneWidget);
    expect(find.text('PERSONAL INFORMATION'), findsOneWidget);
    expect(find.text('WORK & STUDY'), findsOneWidget);
    expect(find.text('SKILLS & NOVA AI'), findsOneWidget);
    expect(find.text('Phnom Penh'), findsOneWidget);
    expect(find.text('Cambodia'), findsOneWidget);
    expect(find.text('Focus areas'), findsOneWidget);
    expect(find.text('Work · Study · Personal growth'), findsOneWidget);
    expect(find.text('Software Developer'), findsWidgets);
    expect(find.text('Acleda Bank'), findsOneWidget);
    expect(find.text('Technology'), findsWidgets);
    expect(find.text('Acleda University Of Business'), findsOneWidget);
    expect(find.text('Software Engineering'), findsOneWidget);
    expect(find.text('Laravel'), findsOneWidget);
    expect(find.text('Flutter'), findsOneWidget);
    expect(find.text('PostgreSQL'), findsOneWidget);
    expect(find.text('https://taskflow-ai-kh.vercel.app'), findsOneWidget);

    await tester.tap(find.text('Edit profile').first);
    await tester.pumpAndSettle();
    expect(find.byType(EditProfilePage), findsOneWidget);
    expect(find.text('Personal Information'), findsOneWidget);
    expect(find.text('Work Information'), findsOneWidget);
    expect(find.text('Study Information'), findsOneWidget);
    expect(find.text('Nova AI Personalization'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(EditProfilePage), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('registering a new account opens WorkspaceOnboardingScreen, supports Khmer toggle and step-back guard', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 920);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = MemoryStore();
    Map<String, dynamic>? submittedPayload;
    var completed = false;

    final state = AppState(
      ApiClient(
        client: MockClient((request) async {
          if (request.method == 'POST' && request.url.path.endsWith('/register')) {
            return jsonResponse({
              'token': 'new-user-token',
              'user': _incompleteUser(),
            }, 201);
          }
          if (request.method == 'POST' && request.url.path.endsWith('/onboarding')) {
            submittedPayload = jsonDecode(request.body) as Map<String, dynamic>;
            completed = true;
            return jsonResponse({
              'message': 'Welcome to WorkMind!',
              'user': _completedUser(),
            });
          }
          if (request.url.path.endsWith('/me')) {
            return jsonResponse({
              'user': completed ? _completedUser() : _incompleteUser(),
            });
          }
          if (request.url.path.endsWith('/alerts')) {
            return jsonResponse({'notifications': [], 'unread_count': 0});
          }
          return jsonResponse({'tasks': []});
        }),
      ),
      store,
    );

    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
      state.dispose();
    });

    await tester.pumpWidget(TaskManagerApp(state: state));
    await tester.pumpAndSettle();

    // Skip intro slides straight to registration
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Full name'),
      'Chun Rattnakvisal',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email address'),
      'chunrattnakvisal246@gmail.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'StrongPass1!',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Confirm password'),
      'StrongPass1!',
    );
    await tester.ensureVisible(find.text('Create account').last);
    await tester.tap(find.text('Create account').last);
    await tester.pumpAndSettle();

    // Post-register lands directly on WorkspaceOnboardingScreen
    expect(find.byType(WorkspaceOnboardingScreen), findsOneWidget);
    expect(find.byType(HomeShell), findsNothing);

    // Toggle to Khmer
    await tester.tap(find.byKey(const ValueKey('onboarding-language-toggle')));
    await tester.pumpAndSettle();
    expect(state.isKhmer, isTrue);
    expect(store.values['app_language'], 'km');
    expect(find.text('តោះរៀបចំ WorkMind ឱ្យសមនឹងអ្នក'), findsOneWidget);

    // Back button on Step 1 cannot bypass onboarding
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(WorkspaceOnboardingScreen), findsOneWidget);
    expect(find.byType(HomeShell), findsNothing);
    expect(
      find.text('សូមបំពេញការរៀបចំប្រវត្តិរូប ឬចុច ចាកចេញ ដើម្បីប្តូរគណនី។'),
      findsOneWidget,
    );

    // Continue to Step 2 and toggle a suggested interest chip
    await tester.tap(find.byKey(const ValueKey('onboarding-continue-button')));
    await tester.pumpAndSettle();
    expect(find.text('ជំហាន ២ នៃ ៣'), findsOneWidget);

    await tester.ensureVisible(find.text('AI & Tech'));
    await tester.tap(find.text('AI & Tech'));
    await tester.pumpAndSettle();

    // System back on Step 2 returns to Step 1
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('ជំហាន ១ នៃ ៣'), findsOneWidget);

    // Toggle back to English, go through Step 2 & Step 3, and finish
    await tester.tap(find.byKey(const ValueKey('onboarding-language-toggle')));
    await tester.pumpAndSettle();
    expect(state.isKhmer, isFalse);

    await tester.tap(find.byKey(const ValueKey('onboarding-continue-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('onboarding-continue-button')));
    await tester.pumpAndSettle();

    expect(find.text('Profile Summary'), findsOneWidget);
    expect(find.text('Edit Step 1'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('onboarding-finish-button')));
    await tester.pumpAndSettle();

    expect(submittedPayload, isNotNull);
    expect(submittedPayload!['interests'], contains('AI & Tech'));
    expect(find.byType(HomeShell), findsOneWidget);
    expect(
      find.text('Welcome to WorkMind! Your profile and Nova AI are ready.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Manage Profile always displays all sections and EditProfilePage saves extended info',
    (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      Map<String, dynamic>? savedPatch;
      final state = AppState(
        ApiClient(
          client: MockClient((request) async {
            if (request.method == 'POST' &&
                request.url.path.endsWith('/profile/otp/send')) {
              return jsonResponse({
                'message': 'Code sent.',
                'masked_email': 'ch***@gmail.com',
                'expires_in': 600,
                'cooldown': 60,
              });
            }
            if (request.method == 'POST' &&
                request.url.path.endsWith('/profile/otp/verify')) {
              return jsonResponse({
                'message': 'Verified.',
                'verification_token': 'otp-verified-token',
                'expires_in': 900,
              });
            }
            if (request.method == 'PATCH' &&
                request.url.path.endsWith('/profile')) {
              savedPatch = jsonDecode(request.body) as Map<String, dynamic>;
              return jsonResponse({'user': _completedUser()});
            }
            return jsonResponse({'tasks': []});
          }),
        ),
        MemoryStore(),
      )
        ..user = AppUser.fromJson(_incompleteUser())
        ..starting = false
        ..readingSession = false
        ..hasLoadedTasks = true;

      addTearDown(() async {
        await tester.pumpWidget(const SizedBox());
        state.dispose();
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: ProfileView(state: state, onOpenFocus: () {}),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Manage Profile'));
      await tester.pumpAndSettle();

      expect(find.byType(ProfileDetailsScreen), findsOneWidget);
      expect(find.text('PERSONAL INFORMATION'), findsOneWidget);
      expect(find.text('WORK & STUDY'), findsOneWidget);
      expect(find.text('SKILLS & NOVA AI'), findsOneWidget);
      expect(find.text('Full name'), findsOneWidget);
      expect(find.text('Not set'), findsWidgets);

      await tester.tap(find.text('Edit profile').first);
      await tester.pumpAndSettle();
      expect(find.byType(EditProfilePage), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('edit-profile-name-field')),
        'Chun Rattnakvisal',
      );
      await tester.enterText(
        find.widgetWithText(
          TextFormField,
          'e.g. Software Developer · UI/UX Student',
        ),
        'Software Developer',
      );
      await tester.ensureVisible(find.widgetWithText(ActionChip, 'Laravel'));
      await tester.tap(find.widgetWithText(ActionChip, 'Laravel'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('otp-dialog-input')), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('otp-dialog-input')),
        '654321',
      );
      await tester.tap(find.byKey(const ValueKey('otp-dialog-verify-btn')));
      await tester.pumpAndSettle();

      expect(savedPatch, isNotNull);
      expect(savedPatch!['otp_verification_token'], 'otp-verified-token');
      expect(savedPatch!['headline'], 'Software Developer');
      expect(savedPatch!['skills'], contains('Laravel'));
      expect(state.user!.profile.company, 'Acleda Bank');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'WorkspaceOnboardingScreen supports quick presets, collapsible Step 2 cards, and Live Nova Preview',
    (tester) async {
      tester.view.physicalSize = const Size(430, 920);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final state = AppState(
        ApiClient(client: MockClient((_) async => jsonResponse({'tasks': []}))),
        MemoryStore(),
      )..user = AppUser.fromJson(_incompleteUser());

      addTearDown(() async {
        await tester.pumpWidget(const SizedBox());
        state.dispose();
      });

      await tester.pumpWidget(
        MaterialApp(home: WorkspaceOnboardingScreen(state: state)),
      );
      await tester.pumpAndSettle();

      // Step 1: One-tap Headline & Location presets
      await tester.ensureVisible(find.text('UI/UX Designer'));
      await tester.tap(find.text('UI/UX Designer'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Phnom Penh, Cambodia'));
      await tester.tap(find.text('Phnom Penh, Cambodia'));
      await tester.pumpAndSettle();
      expect(find.text('UI/UX Designer · Phnom Penh, Cambodia'), findsOneWidget);

      // Step 2: Work information card can collapse and re-expand cleanly
      await tester.tap(find.byKey(const ValueKey('onboarding-continue-button')));
      await tester.pumpAndSettle();
      expect(find.text('Work information'), findsOneWidget);
      await tester.tap(find.text('Work information'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Work information'));
      await tester.pumpAndSettle();

      // Step 3: Live Nova Preview reflects selected preset & experience level
      await tester.tap(find.byKey(const ValueKey('onboarding-continue-button')));
      await tester.pumpAndSettle();
      expect(find.text('LIVE NOVA PREVIEW'), findsOneWidget);
      expect(
        find.textContaining('Design / Creative (Beginner)'),
        findsOneWidget,
      );

      await tester.ensureVisible(find.text('Advanced'));
      await tester.tap(find.text('Advanced'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Design / Creative (Advanced)'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
