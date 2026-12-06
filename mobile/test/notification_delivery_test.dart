import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:task_manager_mobile/src/models/app_user.dart';
import 'package:task_manager_mobile/src/features/home/home_shell.dart';
import 'package:task_manager_mobile/src/services/api_client.dart';
import 'package:task_manager_mobile/src/services/push_notification_service.dart';
import 'package:task_manager_mobile/src/state/app_state.dart';

import 'app_test.dart' show MemoryStore, jsonResponse, user;
import 'realtime_alerts_test.dart' show FakePushService;

void main() {
  testWidgets(
    'local alerts initialize and request permission without Firebase',
    (tester) async {
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      const channel = MethodChannel(
        'dexterous.com/flutter/local_notifications',
      );
      final methods = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
        call,
      ) async {
        methods.add(call.method);
        if (call.method == 'getNotificationAppLaunchDetails') {
          return {'notificationLaunchedApp': false};
        }
        return true;
      });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          null,
        ),
      );
      final push = FirebasePushNotificationService();
      await push.showLocalNotification(
        title: 'Due today',
        body: 'Finish your task',
      );
      expect(
        methods,
        containsAllInOrder([
          'initialize',
          'createNotificationChannel',
          'requestNotificationsPermission',
          'show',
        ]),
      );
      await push.dispose();
    },
  );

  test(
    'sync creates and presents due reminders once while continuing to poll',
    () async {
      var reminderRequests = 0;
      var inboxRequests = 0;
      final push = FakePushService();
      final state =
          AppState(
              ApiClient(
                client: MockClient((request) async {
                  if (request.url.path.endsWith('/sync-reminders')) {
                    reminderRequests++;
                    return jsonResponse({'reminders_sent': 1});
                  }
                  if (request.url.path.endsWith('/alerts')) {
                    inboxRequests++;
                    return jsonResponse({
                      'notifications': [
                        if (reminderRequests > 0)
                          {
                            'notification_id': 'due-1',
                            'event': 'task_reminder',
                            'source': 'system',
                            'title': 'Due today',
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
            ..api.token = 'token'
            ..user = AppUser.fromJson(user);
      await Future.wait([state.syncAlerts(), state.syncAlerts()]);
      await Future<void>.delayed(Duration.zero);
      expect(reminderRequests, 1);
      expect(inboxRequests, 2);
      expect(push.localNotifications.single['title'], 'Due today');
      await state.syncAlerts();
      expect(reminderRequests, 1);
      expect(inboxRequests, 3);
      expect(push.localNotifications, hasLength(1));
      state.dispose();
    },
  );

  test(
    'reminder failure still refreshes history and retries on the next sync',
    () async {
      var reminderRequests = 0;
      final state =
          AppState(
              ApiClient(
                client: MockClient((request) async {
                  if (request.url.path.endsWith('/sync-reminders')) {
                    reminderRequests++;
                    return jsonResponse({'message': 'Unavailable'}, 503);
                  }
                  return jsonResponse({
                    'notifications': [
                      {
                        'notification_id': 'history-1',
                        'title': 'Saved alert',
                        'read': false,
                      },
                    ],
                  });
                }),
              ),
              MemoryStore(),
            )
            ..api.token = 'token'
            ..user = AppUser.fromJson(user);
      await state.syncAlerts();
      expect(state.alerts.single.title, 'Saved alert');
      expect(state.inboxError, isNull);
      await state.syncAlerts();
      expect(reminderRequests, 2);
      state.dispose();
    },
  );

  testWidgets('resuming after thirty seconds presents new alerts', (
    tester,
  ) async {
    var hasNewAlert = false;
    final push = FakePushService();
    final state =
        AppState(
            ApiClient(
              client: MockClient((request) async {
                if (request.url.path.endsWith('/alerts')) {
                  return jsonResponse({
                    'notifications': [
                      if (hasNewAlert)
                        {
                          'notification_id': 'resume-1',
                          'title': 'Arrived while away',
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
          ..api.token = 'token'
          ..user = AppUser.fromJson(user)
          ..starting = false
          ..readingSession = false
          ..hasLoadedTasks = true;
    await state.loadAlerts();
    await tester.pumpWidget(MaterialApp(home: HomeShell(state: state)));
    await tester.pumpAndSettle();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump(const Duration(seconds: 31));
    hasNewAlert = true;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(push.localNotifications.single['title'], 'Arrived while away');
    expect(find.text('Arrived while away'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    state.dispose();
  });
}
