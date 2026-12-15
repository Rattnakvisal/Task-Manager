import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:task_manager_mobile/src/app.dart';
import 'package:task_manager_mobile/src/features/home/home_shell.dart';
import 'package:task_manager_mobile/src/features/tasks/task_editor.dart';
import 'package:task_manager_mobile/src/models/app_user.dart';
import 'package:task_manager_mobile/src/models/task.dart';
import 'package:task_manager_mobile/src/services/api_client.dart';
import 'package:task_manager_mobile/src/state/app_state.dart';
import 'package:task_manager_mobile/src/widgets/task_card.dart';

import 'app_test.dart' show MemoryStore, jsonResponse, user;

const tasks = [
  Task(
    id: 1,
    title: 'Plan the next release',
    description: 'Review launch notes',
    priority: 'high',
    status: 'pending',
    category: 'Work',
  ),
  Task(
    id: 2,
    title: 'Build the task workspace',
    priority: 'high',
    status: 'in_progress',
    category: 'Work',
  ),
  Task(
    id: 3,
    title: 'Read design notes',
    priority: 'low',
    status: 'completed',
    category: 'Study',
  ),
];

void main() {
  late AppState state;
  var failSave = false;
  Map<String, dynamic>? sent;
  final captureKey = GlobalKey();

  setUpAll(() async {
    const fontPath = String.fromEnvironment('WORKSPACE_PREVIEW_FONT');
    if (fontPath.isNotEmpty) {
      await (FontLoader('WorkspacePreview')..addFont(
            File(fontPath)
                .readAsBytes()
                .then((bytes) => ByteData.sublistView(bytes)),
          ))
          .load();
      await (FontLoader(
        'MaterialIcons',
      )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
      await (FontLoader('packages/cupertino_icons/CupertinoIcons')..addFont(
            rootBundle.load(
              'packages/cupertino_icons/assets/CupertinoIcons.ttf',
            ),
          ))
          .load();
    }
  });

  void createState() {
    failSave = false;
    sent = null;
    state =
        AppState(
            ApiClient(
              client: MockClient((request) async {
                if (request.method == 'PUT' || request.method == 'POST') {
                  if (request.url.path.contains('/tasks')) {
                    sent = jsonDecode(request.body) as Map<String, dynamic>;
                    if (failSave) {
                      return jsonResponse({'message': 'Please retry.'}, 503);
                    }
                    final id = int.tryParse(request.url.pathSegments.last) ?? 4;
                    return jsonResponse({
                      'task': {'id': id, ...sent!},
                    });
                  }
                }
                return jsonResponse({
                  'tasks': tasks
                      .map((t) => {'id': t.id, ...t.toPayload()})
                      .toList(),
                });
              }),
            ),
            MemoryStore(),
          )
          ..user = AppUser.fromJson(user)
          ..starting = false
          ..readingSession = false
          ..hasLoadedTasks = true
          ..tasks = tasks;
  }

  Future<void> open(
    WidgetTester tester, {
    bool dark = false,
    bool khmer = false,
    double width = 390,
    double scale = 1,
  }) async {
    createState();
    tester.view.physicalSize = Size(width, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      state.dispose();
    });
    if (khmer) await state.setLanguage('km');
    var theme = dark ? WorkMindTheme.dark() : WorkMindTheme.light();
    if (const String.fromEnvironment('WORKSPACE_PREVIEW_FONT').isNotEmpty) {
      theme = theme.copyWith(
        textTheme: theme.textTheme.apply(fontFamily: 'WorkspacePreview'),
        primaryTextTheme: theme.primaryTextTheme.apply(
          fontFamily: 'WorkspacePreview',
        ),
      );
    }
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: MediaQuery(
          data: MediaQueryData(
            size: Size(width, 1000),
            textScaler: TextScaler.linear(scale),
          ),
          child: RepaintBoundary(
            key: captureKey,
            child: HomeShell(state: state),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('home-nova-ai-button')), findsNothing);
    expect(find.text('Daily Standup'), findsNothing);
    await tester.tap(
      find.widgetWithText(NavigationDestination, khmer ? 'កិច្ចការ' : 'Tasks'),
    );
    await tester.pumpAndSettle();
  }

  Future<void> capture(WidgetTester tester, String name) async {
    if (!const bool.fromEnvironment('WORKSPACE_PREVIEWS')) return;
    await tester.pumpAndSettle();
    final boundary =
        captureKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await File('previews/$name.png')
          .writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  testWidgets(
    'list and board group high priority tasks by their actual status',
    (tester) async {
      await open(tester);
      expect(find.text('All 3'), findsOneWidget);
      expect(find.text('To do 1'), findsOneWidget);
      expect(find.text('In progress 1'), findsOneWidget);
      expect(find.text('Done 1'), findsOneWidget);
      expect(find.text('High Priority'), findsNothing);
      await capture(tester, 'tasks-workspace-list');
      await tester.tap(find.byKey(const ValueKey('tasks-view-board')));
      await tester.pumpAndSettle();
      await tester.drag(
        find
            .descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable),
            )
            .first,
        const Offset(0, -240),
      );
      await tester.pumpAndSettle();
      expect(find.text('Plan the next release'), findsOneWidget);
      await capture(tester, 'tasks-workspace-board');
      await tester.drag(
        find.byKey(const PageStorageKey('tasks-board')),
        const Offset(-310, 0),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Build the task workspace').hitTestable(),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'search, category and status compose and reset restores all tasks',
    (tester) async {
      await open(tester);
      await tester.enterText(find.byType(TextField), 'launch notes');
      await tester.pumpAndSettle(const Duration(milliseconds: 250));
      expect(find.text('All 1'), findsOneWidget);
      expect(find.text('Plan the next release'), findsOneWidget);
      expect(find.text('Build the task workspace'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('tasks-filter-in_progress')));
      await tester.pumpAndSettle();
      expect(find.text('No matching tasks'), findsOneWidget);
      await tester.tap(find.text('Clear filters'));
      await tester.pumpAndSettle();
      expect(find.text('All 3'), findsOneWidget);
      await tester.tap(find.byTooltip('Filter by category'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Work').last);
      await tester.pumpAndSettle();
      expect(find.text('All 2'), findsOneWidget);
      await tester.tap(find.byTooltip('Sort tasks'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Name').last);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(NavigationDestination, 'Profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(NavigationDestination, 'Tasks'));
      await tester.pumpAndSettle();
      expect(find.text('All 2'), findsOneWidget);
      expect(find.text('Name'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'status updates preserve state on failure and regroup after a saved change',
    (tester) async {
      await open(tester);
      Future<void> chooseStatus() async {
        final card = find.byWidgetPredicate(
          (widget) => widget is TaskCard && widget.task.id == 1,
        );
        final status = find.descendant(of: card, matching: find.text('To do'));
        await tester.ensureVisible(status);
        await tester.tap(status);
        await tester.pumpAndSettle();
        await tester.tap(find.text('In Progress').last);
        await tester.pumpAndSettle();
      }

      failSave = true;
      await chooseStatus();
      expect(state.tasks.firstWhere((t) => t.id == 1).status, 'pending');
      expect(find.text('Please retry.'), findsOneWidget);
      failSave = false;
      await chooseStatus();
      expect(sent!['status'], 'in_progress');
      expect(state.tasks.firstWhere((t) => t.id == 1).status, 'in_progress');
      expect(find.text('To do 0'), findsOneWidget);
      expect(find.text('In progress 2'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('new task inherits active status and category and saves them', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.byTooltip('Filter by category'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Work').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('tasks-filter-in_progress')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('tasks-new-task')));
    await tester.pumpAndSettle();
    final editor = tester.widget<TaskEditor>(find.byType(TaskEditor));
    expect(editor.initialStatus, 'in_progress');
    expect(editor.initialCategory, 'Work');
    expect(editor.initialPriority, 'medium');
    await tester.enterText(
      find.widgetWithText(TextFormField, 'What needs to get done?'),
      'Ship workspace',
    );
    await tester.tap(find.text('Create Task'));
    await tester.pumpAndSettle();
    expect(sent!['title'], 'Ship workspace');
    expect(sent!['status'], 'in_progress');
    expect(sent!['category'], 'Work');
    expect(state.tasks.any((t) => t.title == 'Ship workspace'), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Khmer dark workspace supports narrow screens and large text in both views',
    (tester) async {
      await open(tester, khmer: true, dark: true, width: 320, scale: 1.4);
      expect(find.text('កិច្ចការ'), findsWidgets);
      expect(tester.takeException(), isNull);
      await capture(tester, 'tasks-workspace-khmer-dark');
      await tester.tap(find.byKey(const ValueKey('tasks-view-board')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Plan the next release'),
        150,
        scrollable: find
            .descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.text('Plan the next release'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
