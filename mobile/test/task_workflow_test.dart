import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:task_manager_mobile/src/models/app_user.dart';
import 'package:task_manager_mobile/src/models/task.dart';
import 'package:task_manager_mobile/src/services/api_client.dart';
import 'package:task_manager_mobile/src/services/api_exception.dart';
import 'package:task_manager_mobile/src/state/app_state.dart';

import 'app_test.dart' show MemoryStore, jsonResponse, user;

class CountingStore extends MemoryStore {
  int streakWrites = 0;
  @override
  Future<void> write(String key, String value) async {
    if (key.startsWith('daily_streak')) streakWrites++;
    await super.write(key, value);
  }
}

void main() {
  late AppState state;
  late CountingStore store;
  late DateTime now;
  var failSave = false;
  Map<String, dynamic>? sent;
  const completedTask = Task(
    id: 7,
    title: 'Release',
    priority: 'high',
    status: 'completed',
    subtasks: [
      {
        'title': 'Verify',
        'completed': true,
        'points': [
          {'title': 'Build', 'completed': true},
          {'title': 'Test', 'completed': true},
        ],
      },
    ],
  );

  setUp(() {
    now = DateTime(2026, 11, 26, 12);
    failSave = false;
    sent = null;
    store = CountingStore();
    state = AppState(
      ApiClient(
        client: MockClient((request) async {
          if (request.url.path.endsWith('/me')) {
            return jsonResponse({'user': user});
          }
          if (request.method == 'GET') {
            return jsonResponse({
              'tasks': [
                {
                  'id': 1,
                  'title': 'Scheduled in the future',
                  'priority': 'low',
                  'status': 'completed',
                  'due_date': '2026-12-01',
                  'end_date': '2026-12-10',
                },
              ],
            });
          }
          if (failSave) return jsonResponse({'message': 'Please retry.'}, 503);
          sent = jsonDecode(request.body) as Map<String, dynamic>;
          return jsonResponse({
            'task': {'id': 7, ...sent!},
          });
        }),
      ),
      store,
      now: () => now,
    )..user = AppUser.fromJson(user);
  });
  tearDown(() => state.dispose());

  test('refresh never treats a completed tasks deadline as activity', () async {
    await state.streak.checkIn(userId: 1);
    await state.refresh();
    expect(state.tasks.single.completed, isTrue);
    expect(state.streak.activeDates, isEmpty);
    expect(store.streakWrites, 0);
  });

  test('successful completion records activity once and logout clears visible history', () async {
    state.tasks = [completedTask.copyWith(status: 'pending')];
    await state.toggleTask(state.tasks.single);
    expect(state.tasks.single.status, 'completed');
    expect(state.streak.streakIncreasedToday, isTrue);
    expect(store.streakWrites, 1);
    expect(store.values['daily_streak_v2_user_1'], isNotNull);
    expect(store.values['daily_streak_v2_device'], isNull);
    await state.clearSession();
    expect(state.streak.currentStreak, 0);
    expect(state.streak.activeDates, isEmpty);
    expect(store.values['daily_streak_v2_user_1'], isNotNull);
  });

  test(
    'failed task updates preserve the task and do not earn activity',
    () async {
      state.tasks = [completedTask];
      failSave = true;
      await expectLater(
        state.toggleSubPoint(completedTask, 0, 0),
        throwsA(isA<ApiException>()),
      );
      expect(state.tasks.single.status, 'completed');
      expect(state.tasks.single.subtasks.single['completed'], isTrue);
      expect(state.streak.currentStreak, 0);
      expect(state.isTaskBusy(7), isFalse);
      expect(store.streakWrites, 0);
    },
  );

  test(
    'unchecking a micro-step reopens its parent and completed task',
    () async {
      state.tasks = [completedTask];
      await state.toggleSubPoint(completedTask, 0, 0);
      expect(state.tasks.single.status, 'in_progress');
      expect(state.tasks.single.subtasks.single['completed'], isFalse);
      final points = state.tasks.single.subtasks.single['points'] as List;
      expect(points[0]['completed'], isFalse);
      expect(points[1]['completed'], isTrue);
      expect(
        (completedTask.subtasks.single['points'] as List)[0]['completed'],
        isTrue,
      );
      await state.toggleSubPoint(completedTask, 0, 0); // Uses current state.
      expect(state.tasks.single.status, 'completed');
      expect(state.tasks.single.subtasks.single['completed'], isTrue);
    },
  );

  test('toggling a checklist parent updates all its micro-steps', () async {
    state.tasks = [completedTask];
    await state.toggleSubtask(completedTask, 0);
    expect(state.tasks.single.status, 'in_progress');
    var points = state.tasks.single.subtasks.single['points'] as List;
    expect(points.every((point) => point['completed'] == false), isTrue);
    await state.toggleSubtask(completedTask, 0);
    expect(state.tasks.single.status, 'completed');
    points = state.tasks.single.subtasks.single['points'] as List;
    expect(points.every((point) => point['completed'] == true), isTrue);
  });

  test(
    'adding an unfinished checklist step reopens a completed task',
    () async {
      state.tasks = [completedTask];
      await state.addSubtask(completedTask, 'Publish');
      expect(state.tasks.single.status, 'in_progress');
      expect(state.tasks.single.subtasks.last['title'], 'Publish');
      expect(state.tasks.single.subtasks.last['completed'], isFalse);
    },
  );

  test('adding a micro-step reopens its completed parent and task', () async {
    state.tasks = [completedTask];
    await state.addSubPoint(completedTask, 0, 'Deploy');
    expect(state.tasks.single.status, 'in_progress');
    expect(state.tasks.single.subtasks.single['completed'], isFalse);
    expect(
      (state.tasks.single.subtasks.single['points'] as List).last['title'],
      'Deploy',
    );
  });

  test(
    'completing focus work earns a day, completing a break does not',
    () async {
      store.values['access_token'] = 'saved';
      await state.initialize();
      expect(state.streak.currentStreak, 0);
      state.focus.timer.setMode('short_break');
      state.focus.timer.start();
      now = now.add(const Duration(minutes: 5));
      state.focus.timer.sync();
      await state.streak.checkIn(userId: 1);
      expect(state.streak.currentStreak, 0);
      state.focus.timer.setMode('work');
      state.focus.timer.start();
      now = now.add(const Duration(minutes: 25));
      state.focus.timer.sync();
      await state.streak.checkIn(userId: 1);
      expect(state.streak.currentStreak, 1);
      expect(store.streakWrites, 1);
      state.focus.timer.sync();
      await state.streak.checkIn(userId: 1);
      expect(store.streakWrites, 1);
      await state.focus.flushed;
    },
  );
}
