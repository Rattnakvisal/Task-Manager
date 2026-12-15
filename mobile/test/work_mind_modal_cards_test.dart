import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:task_manager_mobile/src/models/app_user.dart';
import 'package:task_manager_mobile/src/models/task.dart';
import 'package:task_manager_mobile/src/features/focus/focus_view.dart';
import 'package:task_manager_mobile/src/features/home/home_shell.dart';
import 'package:task_manager_mobile/src/features/notifications/notifications_page.dart';
import 'package:task_manager_mobile/src/features/tasks/task_detail_screen.dart';
import 'package:task_manager_mobile/src/features/tasks/task_editor.dart';
import 'package:task_manager_mobile/src/services/api_client.dart';
import 'package:task_manager_mobile/src/state/app_state.dart';
import 'package:task_manager_mobile/src/widgets/streak_widgets.dart';
import 'package:task_manager_mobile/src/widgets/sweet_alert.dart';
import 'package:task_manager_mobile/src/widgets/task_card.dart';
import 'package:task_manager_mobile/src/widgets/task_status_widgets.dart';
import 'package:task_manager_mobile/src/widgets/workmind_dropdown.dart';

import 'app_test.dart' show MemoryStore, jsonResponse, user;

AppState _makeState({List<Task> tasks = const []}) =>
    AppState(
        ApiClient(client: MockClient((_) async => jsonResponse({'tasks': []}))),
        MemoryStore(),
      )
      ..user = AppUser.fromJson(user)
      ..starting = false
      ..readingSession = false
      ..hasLoadedTasks = true
      ..tasks = tasks;

void main() {
  testWidgets(
    'status picker uses WorkMindModalCard and priority dropdown opens inline menu',
    (tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    String? pickedStatus;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (ctx) => Center(
              child: ElevatedButton(
                onPressed: () async {
                  pickedStatus = await showTaskStatusPickerSheet(
                    ctx,
                    currentStatus: 'pending',
                  );
                },
                child: const Text('Open Status'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open Status'));
    await tester.pumpAndSettle();
    expect(find.byType(WorkMindModalCard), findsOneWidget);
    expect(find.text('UPDATE STATUS'), findsOneWidget);
    await tester.tap(find.text('In Progress'));
    await tester.pumpAndSettle();
    expect(pickedStatus, 'in_progress');
    expect(find.byType(WorkMindModalCard), findsNothing);

    final state = _makeState();
    addTearDown(state.dispose);
    await tester.pumpWidget(MaterialApp(home: HomeShell(state: state)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tasks').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(CupertinoIcons.slider_horizontal_3));
    await tester.pumpAndSettle();
    expect(find.byType(WorkMindModalCard), findsNothing);
    expect(find.byType(WorkMindDropdownMenu<String>), findsOneWidget);
    expect(find.text('High priority'), findsOneWidget);
    await tester.tap(find.text('High priority'));
    await tester.pumpAndSettle();
    expect(find.byType(WorkMindDropdownMenu<String>), findsNothing);
    expect(find.text('Priority: High'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'TaskDetailScreen and TaskCard delete confirm use WorkMindModalCard',
    (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const task = Task(
        id: 10,
        title: 'Refactor modal UI',
        priority: 'high',
        status: 'pending',
      );
      final state = _makeState(tasks: [task]);
      addTearDown(state.dispose);

      await tester.pumpWidget(
        MaterialApp(home: TaskDetailScreen(state: state, task: task)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Delete task'));
      await tester.pumpAndSettle();
      expect(find.byType(WorkMindModalCard), findsOneWidget);
      expect(find.text('PLEASE CONFIRM'), findsOneWidget);
      expect(find.text('Delete Task?'), findsOneWidget);
      await tester.tap(find.widgetWithText(WorkMindSecondaryButton, 'Cancel'));
      await tester.pumpAndSettle();
      expect(find.byType(WorkMindModalCard), findsNothing);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TaskCard(
              task: task,
              onTap: () {},
              onToggle: () {},
              onDelete: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.byType(WorkMindModalCard), findsOneWidget);
      expect(find.text('PLEASE CONFIRM'), findsOneWidget);
      await tester.tap(find.widgetWithText(WorkMindSecondaryButton, 'Cancel'));
      await tester.pumpAndSettle();
      expect(find.byType(WorkMindModalCard), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('FocusView modals use WorkMindModalCard', (tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final state = _makeState(
      tasks: const [
        Task(
          id: 1,
          title: 'Deep focus session',
          priority: 'high',
          status: 'pending',
        ),
      ],
    );
    addTearDown(state.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: FocusView(state: state)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byTooltip('Adjust Duration'));
    await tester.tap(find.byTooltip('Adjust Duration'));
    await tester.pumpAndSettle();
    expect(find.byType(WorkMindModalCard), findsOneWidget);
    expect(find.text('CUSTOM TIMER'), findsOneWidget);
    expect(find.text('Custom Focus Duration'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(WorkMindModalCard), findsNothing);

    await tester.ensureVisible(find.textContaining('Blocks'));
    await tester.tap(find.textContaining('Blocks'));
    await tester.pumpAndSettle();
    expect(find.byType(WorkMindModalCard), findsOneWidget);
    expect(find.text('DAILY TARGET'), findsOneWidget);
    expect(find.text('Daily Focus Target'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(WorkMindModalCard), findsNothing);

    await tester.ensureVisible(find.text('Change Task'));
    await tester.tap(find.text('Change Task'));
    await tester.pumpAndSettle();
    expect(find.byType(WorkMindModalCard), findsOneWidget);
    expect(find.text('FOCUS TARGET'), findsOneWidget);
    expect(find.text('Select Focus Target'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.byType(WorkMindModalCard), findsNothing);

    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'TaskEditor date picker and Streak modal use WorkMindModalCard while Notifications opens full page on narrow screen',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final state = _makeState();
      addTearDown(state.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 640),
              textScaler: TextScaler.linear(1.3),
            ),
            child: TaskEditor(state: state),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Due Date'));
      await tester.tap(find.text('Due Date'));
      await tester.pumpAndSettle();
      expect(find.byType(WorkMindModalCard), findsOneWidget);
      expect(find.text('SCHEDULE DATE'), findsOneWidget);
      expect(find.text('Pick Due Date'), findsOneWidget);
      await tester.ensureVisible(
        find.widgetWithText(WorkMindSecondaryButton, 'Cancel'),
      );
      await tester.tap(find.widgetWithText(WorkMindSecondaryButton, 'Cancel'));
      await tester.pumpAndSettle();
      expect(find.byType(WorkMindModalCard), findsNothing);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (ctx) => Column(
                children: [
                  ElevatedButton(
                    onPressed: () => Navigator.of(ctx).push<void>(
                      MaterialPageRoute<void>(
                        builder: (_) => NotificationsPage(
                          state: state,
                          onOpenTask: (_) {},
                        ),
                      ),
                    ),
                    child: const Text('Open Alerts'),
                  ),
                  ElevatedButton(
                    onPressed: () =>
                        showStreakCelebrationSheet(ctx, state.streak),
                    child: const Text('Open Streak'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Alerts'));
      await tester.pumpAndSettle();
      expect(find.byType(NotificationsPage), findsOneWidget);
      expect(find.byType(WorkMindModalCard), findsNothing);
      expect(find.text('INBOX & ALERTS'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('notifications-back')));
      await tester.pumpAndSettle();
      expect(find.byType(NotificationsPage), findsNothing);

      await tester.tap(find.text('Open Streak'));
      await tester.pumpAndSettle();
      expect(find.byType(WorkMindModalCard), findsOneWidget);
      expect(find.text('DAILY STREAK'), findsOneWidget);
      await tester.ensureVisible(find.text('Keep It Burning 🔥'));
      await tester.tap(find.text('Keep It Burning 🔥'));
      await tester.pumpAndSettle();
      expect(find.byType(WorkMindModalCard), findsNothing);

      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
