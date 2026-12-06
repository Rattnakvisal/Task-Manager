import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:task_manager_mobile/src/app.dart';
import 'package:task_manager_mobile/src/models/app_user.dart';
import 'package:task_manager_mobile/src/screens/nova_ai_sheet.dart';
import 'package:task_manager_mobile/src/screens/task_editor.dart';
import 'package:task_manager_mobile/src/services/api_client.dart';
import 'package:task_manager_mobile/src/state/app_state.dart';
import 'package:task_manager_mobile/src/state/focus_timer.dart';

import 'app_test.dart' show MemoryStore, jsonResponse, user;

void main() {
  test('synced daily targets above twelve survive updates and local restore', () async {
    final state = AppState(
      ApiClient(client: MockClient((request) async {
        if (request.url.path.endsWith('/me')) {
          return jsonResponse({'user': {
            ...user,
            'preferences': {'daily_focus_target': 18},
            'sync_summary': {'focus': {'daily_target': 18}},
          }});
        }
        if (request.url.path.endsWith('/preferences')) {
          return jsonResponse({'summary': {'focus': {'daily_target': 24}}});
        }
        return jsonResponse({'tasks': []});
      })),
      MemoryStore()..values['access_token'] = 'saved-token',
    );
    addTearDown(state.dispose);
    await state.initialize();
    expect(state.focus.timer.dailyGoalSessions, 18);
    await state.updateDailyFocusTarget(24);
    expect(state.focus.timer.dailyGoalSessions, 24);
    final restored = FocusTimer()..restore(state.focus.timer.toJson());
    addTearDown(restored.dispose);
    expect(restored.dailyGoalSessions, 24);
  });

  test('AppState hydrates synced preferences, theme, streak dates, and syncs focus sessions', () async {
    final requests = <({String method, String path, Map<String, dynamic>? body})>[];
    final state = AppState(
      ApiClient(
        client: MockClient((request) async {
          final body = request.body.isNotEmpty
              ? jsonDecode(request.body) as Map<String, dynamic>
              : null;
          requests.add((method: request.method, path: request.url.path, body: body));

          if (request.url.path.endsWith('/me')) {
            return jsonResponse({
              'user': {
                ...user,
                'preferences': {
                  'language': 'km',
                  'theme': 'dark',
                  'daily_focus_target': 6,
                },
                'sync_summary': {
                  'streak': {
                    'current_streak': 2,
                    'longest_streak': 4,
                    'total_active_days': 2,
                    'active_dates': ['2026-12-03', '2026-12-04'],
                  },
                  'focus': {
                    'daily_target': 6,
                    'today_sessions': 2,
                    'today_minutes': 50,
                    'total_sessions': 5,
                    'total_minutes': 125,
                  },
                },
              },
            });
          }
          if (request.url.path.endsWith('/preferences')) {
            return jsonResponse({
              'success': true,
              'preferences': body ?? {'language': 'en', 'theme': 'light', 'daily_focus_target': 6},
            });
          }
          if (request.url.path.endsWith('/focus/sessions')) {
            return jsonResponse({
              'success': true,
              'summary': {
                'streak': {'current_streak': 3, 'longest_streak': 4, 'total_active_days': 3, 'active_dates': []},
                'focus': {'daily_target': 6, 'today_sessions': 3, 'today_minutes': 75, 'total_sessions': 6, 'total_minutes': 150},
                'preferences': {'language': 'km', 'theme': 'dark', 'daily_focus_target': 6},
              },
            }, 201);
          }
          return jsonResponse({'tasks': []});
        }),
      ),
      MemoryStore()..values['access_token'] = 'saved-token',
    );
    addTearDown(state.dispose);

    await state.initialize();
    expect(state.language, 'km');
    expect(state.isKhmer, isTrue);
    expect(state.themePreference, 'dark');
    expect(state.flutterThemeMode, ThemeMode.dark);
    expect(state.focus.timer.dailyGoalSessions, 6);
    expect(state.syncedFocusSessionsToday, 2);

    await state.setThemePreference('light');
    expect(state.flutterThemeMode, ThemeMode.light);

    await state.syncCompletedFocusSession(
      mode: 'work',
      durationSeconds: 1500,
    );
    expect(state.syncedFocusSessionsToday, 3);
    expect(state.syncedFocusMinutesToday, 75);
    expect(
      requests.any((r) => r.method == 'PATCH' && r.path.endsWith('/preferences')),
      isTrue,
    );
    expect(
      requests.any((r) => r.method == 'POST' && r.path.endsWith('/focus/sessions')),
      isTrue,
    );
    final completion = requests.lastWhere(
      (r) => r.method == 'POST' && r.path.endsWith('/focus/sessions'),
    );
    expect(completion.body!['completed_at'], endsWith('Z'));
  });

  testWidgets('TaskManagerApp switches between light and dark ThemeMode', (
    tester,
  ) async {
    final state = AppState(
      ApiClient(client: MockClient((_) async => jsonResponse({'tasks': []}))),
      MemoryStore(),
    )
      ..starting = false
      ..readingSession = false;
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      state.dispose();
    });

    await tester.pumpWidget(TaskManagerApp(state: state));
    await tester.pump();
    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode, ThemeMode.system);

    await state.setThemePreference('dark');
    await tester.pump();
    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode, ThemeMode.dark);
  });

  testWidgets('NovaAiSheet preserves a failed message, retries, and confirms the draft', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var missingChatRoute = true;
    final state = AppState(
      ApiClient(
        client: MockClient((request) async {
          if (request.url.path.endsWith('/ai/chat/history')) {
            return jsonResponse({
              'success': true,
              'history': [
                {
                  'id': 1,
                  'role': 'assistant',
                  'message': 'Welcome back from Web!',
                  'action_type': 'general',
                },
              ],
            });
          }
          if (request.url.path.endsWith('/ai/chat')) {
            if (missingChatRoute) {
              return jsonResponse({
                'message': 'The route api/mobile/ai/chat could not be found.',
              }, 404);
            }
            return jsonResponse({
              'success': true,
              'message_id': 2,
              'message': 'I prepared a draft for Launch App.',
              'action_type': 'task_draft',
              'action_data': {
                'draft_id': 'draft-uuid-123',
                'title': 'Launch App',
                'priority': 'high',
                'category': 'Dev',
                'subtasks': [
                  {'id': 's1', 'title': 'Verify tests', 'completed': false},
                ],
              },
            });
          }
          if (request.url.path.endsWith('/ai/drafts/draft-uuid-123/confirm')) {
            return jsonResponse({
              'success': true,
              'action_type': 'task_created',
              'action_data': {
                'task_id': 99,
                'title': 'Launch App',
              },
            });
          }
          return jsonResponse({'tasks': []});
        }),
      )..token = 'token',
      MemoryStore()..values['access_token'] = 'token',
    )
      ..user = AppUser.fromJson(user)
      ..starting = false
      ..readingSession = false;

    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      state.dispose();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: NovaAiSheet(state: state)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Welcome back from Web!'), findsOneWidget);

    final field = find.byType(TextField);
    final send = find.byType(FilledButton).first;
    await tester.enterText(field, 'create task: Launch App');
    await tester.tap(send);
    await tester.pumpAndSettle();

    expect(
      find.text('Nova is unavailable on this server until it is updated.'),
      findsOneWidget,
    );
    expect(
      tester.widget<TextField>(field).controller!.text,
      'create task: Launch App',
    );

    missingChatRoute = false;
    await tester.tap(send);
    await tester.pumpAndSettle();

    expect(tester.widget<TextField>(field).controller!.text, isEmpty);
    expect(find.text('I prepared a draft for Launch App.'), findsOneWidget);
    expect(find.text('Confirm & Create'), findsOneWidget);
    await tester.tap(find.text('Confirm & Create'));
    await tester.pumpAndSettle();

    expect(find.text('Undo'), findsOneWidget);
  });

  testWidgets('TaskEditor AI Breakdown populates subtasks and metadata from API', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final state = AppState(
      ApiClient(
        client: MockClient((request) async {
          if (request.url.path.endsWith('/ai/analyze')) {
            return jsonResponse({
              'success': true,
              'title': 'Deploy PostgreSQL Sync',
              'description': 'Configure pooled DB connection and migrations.',
              'suggested_category': 'Dev',
              'suggested_priority': 'high',
              'summary': '5 focused deployment steps ready.',
              'subtasks': [
                {'id': 'a1', 'title': 'Run migrations', 'completed': false},
                {'id': 'a2', 'title': 'Verify API tests', 'completed': false},
              ],
            });
          }
          return jsonResponse({'tasks': []});
        }),
      )..token = 'token',
      MemoryStore()..values['access_token'] = 'token',
    )
      ..user = AppUser.fromJson(user)
      ..starting = false
      ..readingSession = false;

    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      state.dispose();
    });

    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: TaskEditor(state: state))),
    );
    await tester.pump();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'What needs to get done?'),
      'Deploy PostgreSQL',
    );
    await tester.tap(find.text('AI Breakdown'));
    await tester.pumpAndSettle();

    expect(find.text('5 focused deployment steps ready.'), findsOneWidget);
    expect(find.text('Run migrations'), findsOneWidget);
    expect(find.text('Verify API tests'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

extension _FinderFirstOrNull on Finder {
  Finder? get firstOrNull => evaluate().isEmpty ? null : first;
}
