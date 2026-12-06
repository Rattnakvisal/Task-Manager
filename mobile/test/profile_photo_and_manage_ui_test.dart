import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:image_picker/image_picker.dart';
import 'package:task_manager_mobile/src/models/app_user.dart';
import 'package:task_manager_mobile/src/models/task.dart';
import 'package:task_manager_mobile/src/features/profile/edit_profile_page.dart';
import 'package:task_manager_mobile/src/features/profile/profile_view.dart';
import 'package:task_manager_mobile/src/services/api_client.dart';
import 'package:task_manager_mobile/src/state/app_state.dart';
import 'package:task_manager_mobile/src/theme/workmind_theme.dart';
import 'package:task_manager_mobile/src/widgets/profile_photo_sheet.dart';
import 'package:task_manager_mobile/src/widgets/user_avatar.dart';
import 'package:task_manager_mobile/src/widgets/workspace_home_header.dart';

import 'app_test.dart' show MemoryStore, jsonResponse;

// 1x1 valid transparent PNG bytes
final Uint8List _samplePngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8DwHwAFBQIAX8jx0gAAAABJRU5ErkJggg==',
);

final String _sampleDataUri = 'data:image/png;base64,${base64Encode(_samplePngBytes)}';

Map<String, dynamic> _userJson({String? avatarUrl}) => {
  'id': 42,
  'name': 'Chun Rattnakvisal',
  'email': 'visal@workmind.app',
  'onboarding_completed': true,
  'sync_summary': {
    'streak': {'current_streak': 5, 'longest_streak': 7, 'total_active_days': 12},
    'focus': {'daily_target': 4, 'today_sessions': 2, 'today_minutes': 50},
  },
  'profile': {
    'headline': 'Product Engineer',
    'bio': 'Building unified web and mobile productivity flows.',
    'city': 'Phnom Penh',
    'country': 'Cambodia',
    'profile_sections': ['work', 'study', 'other'],
    'work_status': 'employed',
    'job_title': 'Lead Mobile Engineer',
    'company': 'WorkMind',
    'industry': 'Technology',
    'study_status': 'self_learning',
    'education_level': 'bachelor',
    'institution': 'AUB',
    'field_of_study': 'Software Engineering',
    'skills': ['Flutter', 'Laravel'],
    'interests': ['AI & Design'],
    'website': 'https://taskflow-ai-kh.vercel.app',
    'avatar_url': avatarUrl,
    'completion_percentage': 100,
  },
};

void main() {
  testWidgets('missing photo route keeps the photo and allows retry', (
    tester,
  ) async {
    var missingRoute = true;
    final state = AppState(
      ApiClient(
        baseUrl: 'https://example.test/api/mobile',
        client: MockClient((request) async {
          if (request.url.path.endsWith('/profile/avatar')) {
            return missingRoute
                ? jsonResponse({
                    'message': 'The route api/mobile/profile/avatar could not be found.',
                  }, 404)
                : jsonResponse({'user': _userJson(avatarUrl: _sampleDataUri)});
          }
          return jsonResponse({'tasks': []});
        }),
      ),
      MemoryStore(),
    )..user = AppUser.fromJson(_userJson(avatarUrl: _sampleDataUri));
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      state.dispose();
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: WorkMindTheme.light(),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showProfilePhotoOptionsModal(
                context,
                state: state,
                customPicker: (_) async => _samplePngBytes,
              ),
              child: const Text('Choose photo'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Choose photo'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('profile-photo-gallery')));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Profile photos are not available on the server yet. Please try again after the server is updated.',
      ),
      findsOneWidget,
    );
    expect(state.user!.profile.avatarUrl, _sampleDataUri);
    expect(find.textContaining('The route api/mobile'), findsNothing);

    missingRoute = false;
    await tester.tap(find.byKey(const ValueKey('profile-photo-gallery')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('profile-photo-gallery')), findsNothing);
    expect(state.user!.profile.avatarUrl, _sampleDataUri);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'UserAvatar displays MemoryImage from data URI and falls back cleanly on invalid input',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: WorkMindTheme.light(),
          home: Scaffold(
            body: Column(
              children: [
                UserAvatar(
                  name: 'Chun Visal',
                  avatarUrl: _sampleDataUri,
                  size: 64,
                  showCameraBadge: true,
                ),
                const UserAvatar(
                  name: 'Chun Visal',
                  avatarUrl: 'not-a-valid-image',
                  size: 48,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();

      final imageWidgets = tester.widgetList<Image>(find.byType(Image)).toList();
      expect(imageWidgets, hasLength(1));
      expect(imageWidgets.first.image, isA<MemoryImage>());
      expect(find.text('CV'), findsOneWidget);
    },
  );

  testWidgets(
    'Redesigned Manage Profile filters sections cleanly in Light and Dark modes without overflow',
    (tester) async {
      for (final (size, theme) in [
        (const Size(320, 568), WorkMindTheme.light()),
        (const Size(390, 844), WorkMindTheme.dark()),
      ]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final state = AppState(
          ApiClient(client: MockClient((_) async => jsonResponse({'tasks': []}))),
          MemoryStore(),
        )
          ..user = AppUser.fromJson(_userJson(avatarUrl: _sampleDataUri))
          ..tasks = [
            const Task(
              id: 1,
              title: 'Polish UI',
              priority: 'high',
              status: 'completed',
            ),
            const Task(
              id: 2,
              title: 'Add avatar upload',
              priority: 'medium',
              status: 'pending',
            ),
          ];

        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: ProfileDetailsScreen(
              state: state,
              onEditProfile: ({String? section}) async {},
              onOpenSetupStep: (_) async {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Tasks Done'), findsOneWidget);
        expect(find.text('1/2'), findsOneWidget);
        expect(find.text('Day Streak'), findsOneWidget);
        expect(find.text('Change photo'), findsOneWidget);
        expect(find.text('PERSONAL INFORMATION'), findsOneWidget);
        expect(find.text('WORK & STUDY'), findsOneWidget);
        expect(find.text('SKILLS & NOVA AI'), findsOneWidget);

        // Filter to Work & Study
        final workTab = find.byKey(const ValueKey('manage-filter-work_study'));
        await tester.ensureVisible(workTab);
        await tester.tap(workTab);
        await tester.pumpAndSettle();
        expect(find.text('WORK & STUDY'), findsOneWidget);
        expect(find.text('PERSONAL INFORMATION'), findsNothing);
        expect(find.text('SKILLS & NOVA AI'), findsNothing);

        // Switch back to Overview
        final overviewTab = find.byKey(const ValueKey('manage-filter-all'));
        await tester.ensureVisible(overviewTab);
        await tester.tap(overviewTab);
        await tester.pumpAndSettle();
        expect(find.text('PERSONAL INFORMATION'), findsOneWidget);
        expect(find.text('WORK & STUDY'), findsOneWidget);

        await tester.pumpWidget(const SizedBox());
        state.dispose();
      }
    },
  );

  testWidgets(
    'Users can upload and remove profile photos and sync across header, ProfileView, and EditProfilePage',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      String? uploadedDataUri;
      var removeCalled = false;

      final state = AppState(
        ApiClient(
          client: MockClient((request) async {
            if (request.method == 'POST' &&
                request.url.path.endsWith('/profile/avatar')) {
              final body = jsonDecode(request.body) as Map<String, dynamic>;
              uploadedDataUri = body['avatar_data'] as String?;
              return jsonResponse({
                'message': 'Profile photo updated.',
                'user': _userJson(avatarUrl: uploadedDataUri),
              });
            }
            if (request.method == 'DELETE' &&
                request.url.path.endsWith('/profile/avatar')) {
              removeCalled = true;
              return jsonResponse({
                'message': 'Profile photo removed.',
                'user': _userJson(avatarUrl: null),
              });
            }
            return jsonResponse({'tasks': []});
          }),
        ),
        MemoryStore(),
      )
        ..user = AppUser.fromJson(_userJson(avatarUrl: null))
        ..starting = false
        ..readingSession = false
        ..hasLoadedTasks = true;

      addTearDown(() async {
        await tester.pumpWidget(const SizedBox());
        state.dispose();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: WorkMindTheme.light(),
          home: Scaffold(
            body: AnimatedBuilder(
              animation: state,
              builder: (context, _) => SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    WorkspaceHomeHeader(
                      state: state,
                      onOpenNotifications: () {},
                    ),
                    const SizedBox(height: 12),
                    Builder(
                      builder: (ctx) => ElevatedButton(
                        key: const ValueKey('open-photo-modal-test'),
                        onPressed: () => showProfilePhotoOptionsModal(
                          ctx,
                          state: state,
                          customPicker: (ImageSource source) async {
                            if (source == ImageSource.gallery) {
                              return _samplePngBytes;
                            }
                            return null;
                          },
                        ),
                        child: const Text('Open Photo Sheet'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ProfileView(state: state, onOpenFocus: () {}),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Initially no uploaded MemoryImage photos are shown
      expect(find.byType(Image), findsNothing);

      // Open photo modal and choose gallery photo
      final openBtn = find.byKey(const ValueKey('open-photo-modal-test'));
      await tester.ensureVisible(openBtn);
      await tester.tap(openBtn);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('profile-photo-gallery')), findsOneWidget);
      expect(find.byKey(const ValueKey('profile-photo-camera')), findsOneWidget);
      expect(find.byKey(const ValueKey('profile-photo-remove')), findsNothing);

      await tester.tap(find.byKey(const ValueKey('profile-photo-gallery')));
      await tester.pumpAndSettle();

      expect(uploadedDataUri, startsWith('data:image/png;base64,'));
      expect(state.user!.profile.avatarUrl, uploadedDataUri);
      // Photo immediately appears in both WorkspaceHomeHeader and ProfileView!
      expect(find.byType(Image), findsNWidgets(2));

      // Verify EditProfilePage also shows the synced photo & Change photo chip
      await tester.pumpWidget(
        MaterialApp(
          theme: WorkMindTheme.light(),
          home: EditProfilePage(state: state),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('edit-profile-photo-button')), findsOneWidget);
      expect(find.text('Change photo'), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);

      // Now open modal again -> Remove photo option is shown and clears avatarUrl
      await tester.tap(
        find.byType(UserAvatar),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('profile-photo-remove')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('profile-photo-remove')));
      await tester.pumpAndSettle();

      expect(removeCalled, isTrue);
      expect(state.user!.profile.avatarUrl, isNull);
    },
  );
}
