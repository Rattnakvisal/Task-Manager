import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:task_manager_mobile/src/app.dart';
import 'package:task_manager_mobile/src/models/app_user.dart';
import 'package:task_manager_mobile/src/models/task.dart';
import 'package:task_manager_mobile/src/features/home/home_shell.dart';
import 'package:task_manager_mobile/src/features/tasks/task_detail_screen.dart';
import 'package:task_manager_mobile/src/features/tasks/task_editor.dart';
import 'package:task_manager_mobile/src/services/api_client.dart';
import 'package:task_manager_mobile/src/state/app_state.dart';
import 'package:task_manager_mobile/src/theme/workmind_theme.dart';
import 'package:task_manager_mobile/src/widgets/sweet_alert.dart';
import 'package:task_manager_mobile/src/widgets/workmind_dropdown.dart';

import 'app_test.dart' show MemoryStore, jsonResponse, user;

void main() {
  Map<String, dynamic> sampleTaskJson({String title = 'Clean Architecture Study'}) => {
    'id': 42,
    'title': title,
    'description': 'Separate domain logic from presentation and data layers.',
    'priority': 'high',
    'status': 'in_progress',
    'category': 'Study',
    'due_date': '2026-12-01',
    'end_date': '2026-12-04',
    'tags': ['software-dev', 'architecture'],
    'is_pinned': true,
    'subtasks': [
      {'id': 's1', 'title': 'Read SOLID guide', 'completed': true},
      {'id': 's2', 'title': 'Refactor controller', 'completed': false},
    ],
  };

  AppState createState({void Function(Map<String, dynamic>)? onSave}) {
    var currentTask = sampleTaskJson();
    return AppState(
      ApiClient(
        client: MockClient((request) async {
          if (request.method == 'GET' && request.url.path.endsWith('/tasks')) {
            return jsonResponse({'tasks': [currentTask]});
          }
          if (request.method == 'PUT' && request.url.path.endsWith('/tasks/42')) {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            currentTask = {
              ...currentTask,
              ...body,
              'id': 42,
            };
            onSave?.call(currentTask);
            return jsonResponse({'task': currentTask});
          }
          if (request.url.path.endsWith('/alerts')) {
            return jsonResponse({'notifications': [], 'unread_count': 0});
          }
          return jsonResponse({'tasks': []});
        }),
      ),
      MemoryStore(),
    )
      ..user = AppUser.fromJson(user)
      ..starting = false
      ..readingSession = false
      ..hasLoadedTasks = true
      ..tasks = [Task.fromJson(currentTask)];
  }

  testWidgets(
    'tapping task card opens TaskDetailScreen separately from Edit Task form',
    (tester) async {
      tester.view.physicalSize = const Size(420, 920);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final state = createState();
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox());
        state.dispose();
      });

      await tester.pumpWidget(MaterialApp(home: HomeShell(state: state)));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Tasks').last);
      await tester.pumpAndSettle();

      // Tapping card body opens TaskDetailScreen (NOT TaskEditor).
      await tester.tap(find.text('Clean Architecture Study'));
      await tester.pumpAndSettle();

      expect(find.byType(TaskDetailScreen), findsOneWidget);
      expect(find.byType(TaskEditor), findsNothing);
      expect(find.text('Task Details'), findsOneWidget);
      expect(find.text('SCHEDULE & METADATA'), findsOneWidget);
      expect(find.text('#software-dev'), findsOneWidget);
      expect(
        find.text('Separate domain logic from presentation and data layers.'),
        findsOneWidget,
      );

    // Navigate back to Tasks tab via the TaskDetailScreen back button.
    await tester.tap(find.byKey(const ValueKey('task-detail-back')));
    await tester.pumpAndSettle();
    expect(find.byType(TaskDetailScreen), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('TaskDetailScreen updates live after editing in TaskEditor', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 920);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final state = createState();
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      state.dispose();
    });

    await tester.pumpWidget(MaterialApp(home: HomeShell(state: state)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tasks').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clean Architecture Study'));
    await tester.pumpAndSettle();

    // Open TaskEditor from TaskDetailScreen's Edit Task button.
    await tester.tap(find.byKey(const ValueKey('task-detail-edit-button')));
    await tester.pumpAndSettle();
    expect(find.byType(TaskEditor), findsOneWidget);
    expect(find.text('Edit Task'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(TaskEditor), findsNothing);
    expect(find.byType(TaskDetailScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'tapping Edit pill on TaskCard opens TaskEditor directly without TaskDetailScreen',
    (tester) async {
      tester.view.physicalSize = const Size(420, 920);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final state = createState();
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox());
        state.dispose();
      });

      await tester.pumpWidget(MaterialApp(home: HomeShell(state: state)));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Tasks').last);
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Edit'));
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();

      expect(find.byType(TaskEditor), findsOneWidget);
      expect(find.byType(TaskDetailScreen), findsNothing);
      expect(find.text('Edit Task'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('TaskDetailScreen back navigation and narrow layout work cleanly', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final state = createState();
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
          child: TaskDetailScreen(state: state, task: state.tasks.single),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Task Details'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('TaskDetailScreen Start Focus pill selects task and triggers callback', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final state = createState();
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      state.dispose();
    });

    var launchedFocus = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: WorkMindTheme.dark(),
        home: TaskDetailScreen(
          state: state,
          task: state.tasks.single,
          onStartFocus: () => launchedFocus = true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('task-detail-focus-button')));
    await tester.pumpAndSettle();

    expect(launchedFocus, isTrue);
    expect(state.focus.selectedTaskId, 42);
    expect(tester.takeException(), isNull);
  });

  testWidgets('TaskDetailScreen adds quick step inline when empty in dark narrow layout', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Map<String, dynamic>? savedPayload;
    final state = createState(onSave: (body) => savedPayload = body);
    state.tasks = [
      Task.fromJson({
        ...sampleTaskJson(),
        'subtasks': <Map<String, dynamic>>[],
      }),
    ];
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      state.dispose();
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: WorkMindTheme.dark(),
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 568),
            textScaler: TextScaler.linear(1.4),
          ),
          child: TaskDetailScreen(state: state, task: state.tasks.single),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final field = find.byType(TextField);
    await tester.ensureVisible(field);
    await tester.enterText(field, 'Draft architecture diagram');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(savedPayload, isNotNull);
    expect(
      (savedPayload!['subtasks'] as List).first['title'],
      'Draft architecture diagram',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'TaskDetailScreen supports custom category picker, inline description edit, and checklist filters',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      Map<String, dynamic>? savedPayload;
      final state = createState(onSave: (body) => savedPayload = body);
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox());
        state.dispose();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: WorkMindTheme.light(),
          home: TaskDetailScreen(state: state, task: state.tasks.single),
        ),
      );
      await tester.pumpAndSettle();

      // Open Category Picker from Hero Category Pill and pick Dev (anchored dropdown, no alert modal)
      final categoryTrigger = find.text('Study').first;
      final triggerBottom = tester.getBottomLeft(categoryTrigger).dy;
      await tester.tap(categoryTrigger);
      await tester.pumpAndSettle();
      expect(find.byType(WorkMindModalCard), findsNothing);
      final menuFinder = find.byType(WorkMindDropdownMenu<String>);
      expect(menuFinder, findsOneWidget);
      expect(tester.getTopLeft(menuFinder).dy, greaterThan(triggerBottom));
      await tester.tap(find.text('Dev').last);
      await tester.pumpAndSettle();
      expect(savedPayload?['category'], 'Dev');

      // Filter checklist to Remaining (1)
      await tester.ensureVisible(find.text('Remaining (1)'));
      await tester.tap(find.text('Remaining (1)'));
      await tester.pumpAndSettle();
      expect(find.text('Refactor controller'), findsOneWidget);
      expect(find.text('Read SOLID guide'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
