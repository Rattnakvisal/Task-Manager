import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:task_manager_mobile/src/app.dart';
import 'package:task_manager_mobile/src/models/app_user.dart';
import 'package:task_manager_mobile/src/screens/home_shell.dart';
import 'package:task_manager_mobile/src/screens/profile_view.dart';
import 'package:task_manager_mobile/src/screens/workspace_onboarding_screen.dart';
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

    expect(find.text('WORK & STUDY'), findsOneWidget);
    expect(find.text('SKILLS & NOVA AI'), findsOneWidget);
    expect(find.text('Phnom Penh, Cambodia'), findsWidgets);
    expect(find.text('Software Developer @ Acleda Bank · Technology'), findsOneWidget);
    expect(find.text('Laravel, Flutter, PostgreSQL'), findsOneWidget);
    expect(find.text('Workspace & profile setup'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
