import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:task_manager_mobile/src/models/app_user.dart';
import 'package:task_manager_mobile/src/models/task.dart';
import 'package:task_manager_mobile/src/features/home/home_shell.dart';
import 'package:task_manager_mobile/src/services/api_client.dart';
import 'package:task_manager_mobile/src/services/push_notification_service.dart';
import 'package:task_manager_mobile/src/state/app_state.dart';
import 'package:task_manager_mobile/src/utils/task_helpers.dart';

import 'app_test.dart' show MemoryStore, jsonResponse, user;

class FakePushService implements PushNotificationBridge {
  FakePushService({this.token = 'fake-fcm-token-123'});

  String? token;
  final _alerts = StreamController<RealtimeAlertEvent>.broadcast();
  final _tokens = StreamController<String>.broadcast();
  final List<Map<String, String>> localNotifications = [];
  bool initialized = false;

  @override
  Stream<RealtimeAlertEvent> get onAlert => _alerts.stream;

  @override
  Stream<String> get onTokenRefresh => _tokens.stream;

  @override
  String? get currentToken => token;

  @override
  bool get isInitialized => initialized;

  @override
  Future<void> initialize() async {
    initialized = true;
  }

  @override
  Future<String?> getToken() async => token;

  @override
  Future<void> showLocalNotification({
    required String title,
    required String body,
    Map<String, dynamic>? payload,
  }) async {
    localNotifications.add({'title': title, 'body': body});
  }

  void emitAlert(RealtimeAlertEvent event) {
    _alerts.add(event);
  }

  @override
  Future<void> dispose() async {
    await _alerts.close();
    await _tokens.close();
  }
}

void main() {
  test('sign-in syncs FCM token, task save sends X-FCM-Token, and logout revokes token', () async {
    String? registeredToken;
    String? taskMutationHeaderToken;
    String? logoutBodyToken;

    final push = FakePushService(token: 'android-fcm-abc');
    final state = AppState(
      ApiClient(
        client: MockClient((request) async {
          if (request.url.path.endsWith('/login')) {
            return jsonResponse({'token': 'api-secret', 'user': user});
          }
          if (request.method == 'POST' && request.url.path.endsWith('/device-tokens')) {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            registeredToken = body['token'] as String?;
            return jsonResponse({'success': true, 'fcm_configured': true});
          }
          if (request.method == 'GET' && request.url.path.endsWith('/alerts')) {
            return jsonResponse({
              'success': true,
              'unread_count': 0,
              'unread_reminder_count': 0,
              'notifications': [],
            });
          }
          if (request.method == 'POST' && request.url.path.endsWith('/tasks')) {
            taskMutationHeaderToken = request.headers['X-FCM-Token'];
            return jsonResponse({
              'task': {
                'id': 42,
                'title': 'Check FCM',
                'priority': 'high',
                'status': 'pending',
              },
            }, 201);
          }
          if (request.method == 'POST' && request.url.path.endsWith('/logout')) {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            logoutBodyToken = body['fcm_token'] as String?;
            return jsonResponse({'message': 'Signed out'});
          }
          return jsonResponse({'tasks': []});
        }),
      ),
      MemoryStore(),
      pushNotifications: push,
      enableRealtimePolling: true,
    );

    await state.authenticate(email: 'visal@example.com', password: 'Password1!');
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(registeredToken, 'android-fcm-abc');
    expect(state.fcmConfigured, isTrue);

    await state.saveTask({
      'title': 'Check FCM',
      'priority': 'high',
      'status': 'pending',
    });
    expect(taskMutationHeaderToken, 'android-fcm-abc');

    await state.logout();
    expect(logoutBodyToken, 'android-fcm-abc');
    expect(state.user, isNull);
    state.dispose();
  });

  testWidgets('foreground push shows a banner and the inbox filters stored notifications', (tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var markedAllRead = false;
    final today = dateOnly(DateTime.now());
    final push = FakePushService(token: 'fcm-live-1');

    final state = AppState(
      ApiClient(
        client: MockClient((request) async {
          if (request.url.path.endsWith('/tasks')) {
            return jsonResponse({
              'tasks': [
                {
                  'id': 9,
                  'title': 'Prepare presentation',
                  'priority': 'high',
                  'status': 'pending',
                  'end_date': apiDate(today),
                },
              ],
            });
          }
          if (request.url.path.endsWith('/alerts')) {
            return jsonResponse({
              'success': true,
              'fcm_configured': false,
              'unread_count': markedAllRead ? 0 : 1,
              'unread_reminder_count': markedAllRead ? 0 : 1,
              'reminders': [
                {
                  'task_id': 9,
                  'title': 'Presentation deadline',
                  'end_date': apiDate(today),
                  'read': markedAllRead,
                },
              ],
              'notifications': [
                {
                  'notification_id': 'notif-1',
                  'event': 'task_created',
                  'task_id': 9,
                  'title': 'Prepare presentation',
                  'message': 'New High priority task created',
                  'source': 'web',
                  'read': markedAllRead,
                  'time_ago': 'just now',
                },
              ],
            });
          }
          if (request.method == 'PATCH' && request.url.path.endsWith('/alerts/read-all')) {
            markedAllRead = true;
            return jsonResponse({'success': true, 'unread_count': 0});
          }
          return jsonResponse({'success': true});
        }),
      ),
      MemoryStore(),
      pushNotifications: push,
    );
    state.api.token = 'test-token';
    state.user = AppUser.fromJson(user);
    state.starting = false;
    state.readingSession = false;
    state.hasLoadedTasks = true;

    await tester.pumpWidget(MaterialApp(home: HomeShell(state: state)));
    await tester.pumpAndSettle();
    await state.loadAlerts();
    await tester.pump();

    // Foreground push arrives -> floating SnackBar banner appears!
    push.emitAlert(const RealtimeAlertEvent(
      title: 'New Task: Prepare presentation',
      body: 'Created from Web',
      event: 'task_created',
      taskId: 9,
      notificationId: 'notif-live',
      source: 'web',
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('New Task: Prepare presentation'), findsOneWidget);
    expect(find.widgetWithText(SnackBarAction, 'View'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('home-notification-bell')));
    await tester.pumpAndSettle();

    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('Due soon'), findsOneWidget);
    expect(find.text('Activity history'), findsOneWidget);
    expect(find.text('Presentation deadline'), findsOneWidget);
    expect(find.text('Test Alert'), findsNothing);

    await tester.tap(find.text('Unread (2)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mark all read'));
    await tester.pumpAndSettle();
    expect(markedAllRead, isTrue);
    expect(find.text('You’re all caught up'), findsOneWidget);
    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
    expect(find.text('Presentation deadline'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    state.dispose();
  });

  test('inbox loads older alerts and restores read history only for the same account', () async {
    final store = MemoryStore();
    await store.write('access_token', 'saved-token');
    var available = true;
    var account = user;
    final today = apiDate(dateOnly(DateTime.now()));
    final reminders = [
      {'task_id': 3, 'title': 'Current deadline', 'end_date': today, 'read': false},
    ];
    AppState createState() => AppState(
      ApiClient(client: MockClient((request) async {
        if (request.url.path.endsWith('/me')) return jsonResponse({'user': account});
        if (request.method == 'PATCH') {
          return jsonResponse({'unread_count': 0, 'unread_reminder_count': 0});
        }
        if (!available) return jsonResponse({'message': 'Unavailable'}, 503);
        final isFirst = request.url.queryParameters['cursor'] == null;
        return jsonResponse({
          'notifications': [
            {
              'notification_id': isFirst ? 'new' : 'older',
              'title': isFirst ? 'New alert' : 'Older alert',
              'read': false,
            },
          ],
          'reminders': reminders,
          'next_cursor': isFirst ? 'older-page' : null,
          'unread_count': 2,
          'unread_reminder_count': 1,
        });
      })),
      store,
    );

    final first = createState();
    await first.initialize();
    await first.loadAlerts();
    expect(first.hasOlderAlerts, isTrue);
    await first.loadOlderAlerts();
    expect(first.alerts.map((alert) => alert.title), ['New alert', 'Older alert']);
    expect(await first.markAllAlertsRead(), isTrue);
    first.dispose();

    available = false;
    final restored = createState();
    await restored.initialize();
    await restored.loadAlerts();
    expect(restored.inboxError, isNotNull);
    expect(restored.alerts.map((alert) => alert.title), ['New alert', 'Older alert']);
    expect(restored.alerts.every((alert) => alert.read), isTrue);
    expect(restored.reminders.single.read, isTrue);
    restored.dispose();

    account = {...user, 'id': 88};
    final differentAccount = createState();
    await differentAccount.initialize();
    await differentAccount.loadAlerts();
    expect(differentAccount.alerts, isEmpty);
    expect(differentAccount.reminders, isEmpty);
    differentAccount.dispose();
  });

  testWidgets('a startup notification tap opens TaskEditor and marks the alert as read', (tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var markedReadId = '';
    final push = FakePushService();

    final state = AppState(
      ApiClient(
        client: MockClient((request) async {
          if (request.url.path.endsWith('/tasks')) {
            return jsonResponse({
              'tasks': [
                {
                  'id': 77,
                  'title': 'Fix production alert',
                  'priority': 'high',
                  'status': 'in_progress',
                },
              ],
            });
          }
          if (request.method == 'PATCH' && request.url.path.contains('/alerts/')) {
            markedReadId = request.url.path;
            return jsonResponse({'success': true, 'unread_count': 0});
          }
          return jsonResponse({'notifications': []});
        }),
      ),
      MemoryStore(),
      pushNotifications: push,
    );
    state.api.token = 'test-token';
    state.user = AppUser.fromJson(user);
    state.starting = false;
    state.readingSession = false;
    state.tasks = const [
      Task(
        id: 77,
        title: 'Fix production alert',
        priority: 'high',
        status: 'in_progress',
      ),
    ];

    push.emitAlert(const RealtimeAlertEvent(
      title: 'Task Updated',
      body: 'Fix production alert',
      event: 'task_updated',
      taskId: 77,
      notificationId: 'uuid-77',
      tapped: true,
    ));
    await tester.pump();
    await tester.pumpWidget(MaterialApp(home: HomeShell(state: state)));
    await tester.pumpAndSettle();

    expect(markedReadId, contains('/alerts/uuid-77/read'));
    expect(find.text('Fix production alert'), findsWidgets);

    await tester.pumpWidget(const SizedBox());
    state.dispose();
  });

  test('foreground realtime sync detects new web alerts and triggers local notification', () async {
    var pollCount = 0;
    final push = FakePushService(token: 'fcm-sync-1');
    final state = AppState(
      ApiClient(
        client: MockClient((request) async {
          if (request.url.path.endsWith('/alerts')) {
            pollCount++;
            return jsonResponse({
              'success': true,
              'unread_count': 1,
              'unread_reminder_count': 0,
              'notifications': pollCount == 1
                  ? []
                  : [
                      {
                        'notification_id': 'web-alert-99',
                        'event': 'task_created',
                        'task_id': 99,
                        'title': 'Synced from Web',
                        'message': 'New High priority task created',
                        'source': 'web',
                        'read': false,
                      },
                    ],
            });
          }
          return jsonResponse({'tasks': []});
        }),
      ),
      MemoryStore(),
      pushNotifications: push,
      enableRealtimePolling: true,
    )
      ..api.token = 'test-token'
      ..user = AppUser.fromJson(user);

    final events = <RealtimeAlertEvent>[];
    final sub = state.incomingAlerts.listen(events.add);

    await state.loadAlerts(detectNew: true);
    expect(events, isEmpty);

    await state.loadAlerts(detectNew: true);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(events, hasLength(1));
    expect(events.single.title, 'Synced from Web');
    expect(push.localNotifications, hasLength(1));
    expect(push.localNotifications.single['title'], 'Synced from Web');

    push.emitAlert(const RealtimeAlertEvent(
      title: 'Synced from Web',
      body: 'New High priority task created',
      notificationId: 'web-alert-99',
    ));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(events, hasLength(1));
    expect(push.localNotifications, hasLength(1));

    await sub.cancel();
    state.dispose();
  });
}
