import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:task_manager_mobile/src/models/app_user.dart';
import 'package:task_manager_mobile/src/models/task.dart';
import 'package:task_manager_mobile/src/features/tasks/task_editor.dart';
import 'package:task_manager_mobile/src/features/home/home_shell.dart';
import 'package:task_manager_mobile/src/services/api_client.dart';
import 'package:task_manager_mobile/src/state/app_state.dart';
import 'package:task_manager_mobile/src/widgets/task_card.dart';
import 'package:task_manager_mobile/src/widgets/task_status_widgets.dart';

import 'app_test.dart' show MemoryStore, jsonResponse, user;

void main() {
  const task = Task(
    id: 1,
    title: 'Keep this task',
    priority: 'low',
    status: 'pending',
  );

  testWidgets('failed checklist updates show a retry message and preserve task state', (tester) async {
    tester.view.physicalSize = const Size(420, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final payload = {
      'id': 1, 'title': 'Keep this task', 'priority': 'low', 'status': 'pending',
      'subtasks': [{'title': 'Retry this step', 'completed': false}],
    };
    final state = AppState(ApiClient(client: MockClient((request) async {
      if (request.method == 'GET') return jsonResponse({'tasks': [payload]});
      return jsonResponse({'message': 'Please retry.'}, 503);
    })), MemoryStore())
      ..user = AppUser.fromJson(user)
      ..starting = false
      ..hasLoadedTasks = true
      ..tasks = [Task.fromJson(payload)];
    addTearDown(state.dispose);
    await tester.pumpWidget(MaterialApp(home: HomeShell(state: state)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tasks').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Retry this step'));
    await tester.tap(find.text('Retry this step'));
    await tester.pumpAndSettle();
    expect(find.text('Please retry.'), findsOneWidget);
    expect(state.tasks.single.subtasks.single['completed'], isFalse);
    expect(state.isTaskBusy(1), isFalse);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'swipe delete keeps the card until the parent confirms and deletes it',
    (tester) async {
      var deleteRequests = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListView(
              children: [
                TaskCard(
                  task: task,
                  onTap: () {},
                  onToggle: () {},
                  onDelete: () => deleteRequests++,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.drag(find.byType(TaskCard), const Offset(-750, 0));
      await tester.pumpAndSettle();
      expect(deleteRequests, 1);
      expect(find.text('Keep this task'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('busy tasks reject swipe actions while a write is pending', (
    tester,
  ) async {
    var requests = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [
              TaskCard(
                task: task,
                busy: true,
                onTap: () {},
                onToggle: () => requests++,
                onDelete: () => requests++,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.drag(find.byType(TaskCard), const Offset(-750, 0));
    await tester.pump(const Duration(milliseconds: 500));
    expect(requests, 0);
    expect(find.text('Keep this task'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'editor reopens a task when an existing micro-step is unchecked',
    (tester) async {
      tester.view.physicalSize = const Size(420, 1100);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final state = AppState(ApiClient(), MemoryStore())
        ..user = AppUser.fromJson(user);
      addTearDown(state.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: TaskEditor(
            state: state,
            task: task.copyWith(
              status: 'completed',
              subtasks: [
                {
                  'title': 'Release step',
                  'completed': true,
                  'points': [
                    {'title': 'Build release APK', 'completed': true},
                  ],
                },
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Build release APK'));
      await tester.tap(find.text('Build release APK'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<AnimatedTaskStatusSelector>(
              find.byType(AnimatedTaskStatusSelector),
            )
            .selectedStatus,
        'in_progress',
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
