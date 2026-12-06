import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:task_manager_mobile/src/models/app_user.dart';
import 'package:task_manager_mobile/src/models/task.dart';
import 'package:task_manager_mobile/src/features/analytics/analytics_view.dart';
import 'package:task_manager_mobile/src/features/auth/auth_screen.dart';
import 'package:task_manager_mobile/src/features/profile/edit_profile_page.dart';
import 'package:task_manager_mobile/src/features/focus/focus_view.dart';
import 'package:task_manager_mobile/src/features/home/home_shell.dart';
import 'package:task_manager_mobile/src/features/notifications/notifications_page.dart';
import 'package:task_manager_mobile/src/features/onboarding/onboarding_screen.dart';
import 'package:task_manager_mobile/src/features/tasks/task_detail_screen.dart';
import 'package:task_manager_mobile/src/features/tasks/task_editor.dart';
import 'package:task_manager_mobile/src/features/onboarding/workspace_onboarding_screen.dart';
import 'package:task_manager_mobile/src/services/api_client.dart';
import 'package:task_manager_mobile/src/state/app_state.dart';
import 'package:task_manager_mobile/src/theme/workmind_theme.dart';
import 'package:task_manager_mobile/src/widgets/sweet_alert.dart';
import 'package:task_manager_mobile/src/widgets/task_status_widgets.dart';

import 'app_test.dart' show MemoryStore, jsonResponse, user;

AppState _makeSignedInState({List<Task> tasks = const []}) =>
    AppState(
        ApiClient(client: MockClient((_) async => jsonResponse({'tasks': []}))),
        MemoryStore(),
      )
      ..user = AppUser.fromJson(user)
      ..starting = false
      ..readingSession = false
      ..hasLoadedTasks = true
      ..tasks = tasks;

List<Task> _sampleTasks() => [
  Task(
    id: 101,
    title: 'Design dark mode surface hierarchy',
    description: 'Ensure obsidian slate contrast across all cards and inputs.',
    priority: 'high',
    status: 'in_progress',
    category: 'Work',
    dueDate: DateTime.now(),
    subtasks: const [
      {
        'id': 's1',
        'title': 'Define WorkMindColors tokens',
        'completed': true,
        'points': [
          {'title': 'Add surface & border tokens', 'completed': true},
        ],
      },
      {
        'id': 's2',
        'title': 'Apply theme to TaskEditor & Profile',
        'completed': false,
        'points': <Map<String, dynamic>>[],
      },
    ],
    tags: const ['design', 'mobile'],
    isPinned: true,
  ),
  Task(
    id: 102,
    title: 'Review weekly productivity insights',
    priority: 'low',
    status: 'completed',
    category: 'Personal',
    dueDate: DateTime.now().add(const Duration(days: 2)),
  ),
];

void main() {
  test(
    'WorkMindTheme exposes contrasting Light and Dark tokens and status styles',
    () {
      final light = WorkMindTheme.light();
      final dark = WorkMindTheme.dark();

      final lightWm = light.extension<WorkMindColors>()!;
      final darkWm = dark.extension<WorkMindColors>()!;

      expect(light.brightness, Brightness.light);
      expect(dark.brightness, Brightness.dark);
      expect(lightWm.isDark, isFalse);
      expect(darkWm.isDark, isTrue);

      // Contrast checks: textPrimary vs elevated card and primary scaffold
      expect(
        lightWm.textPrimary.computeLuminance(),
        lessThan(lightWm.bgElevated.computeLuminance()),
      );
      expect(
        darkWm.textPrimary.computeLuminance(),
        greaterThan(darkWm.bgElevated.computeLuminance()),
      );
      expect(
        darkWm.bgElevated.computeLuminance(),
        greaterThan(darkWm.bgPrimary.computeLuminance()),
      );

      // Priority, category & status helpers return valid distinct styles
      for (final p in ['high', 'medium', 'low']) {
        expect(lightWm.priorityFg(p), isNot(lightWm.priorityBg(p)));
        expect(darkWm.priorityFg(p), isNot(darkWm.priorityBg(p)));
      }
      for (final st in ['pending', 'in_progress', 'completed']) {
        final ls = TaskStatusStyle.themed(st, lightWm);
        final ds = TaskStatusStyle.themed(st, darkWm);
        expect(ls.color, isNot(ls.bgColor));
        expect(ds.color, isNot(ds.bgColor));
      }
    },
  );

  testWidgets('ProfileView opens visual theme modal and switches theme modes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final state = _makeSignedInState(tasks: _sampleTasks());
    addTearDown(state.dispose);

    await tester.pumpWidget(
      AnimatedBuilder(
        animation: state,
        builder: (context, _) => MaterialApp(
          theme: WorkMindTheme.light(),
          darkTheme: WorkMindTheme.dark(),
          themeMode: state.flutterThemeMode,
          home: HomeShell(state: state),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Navigate to Profile tab
    await tester.tap(find.widgetWithText(NavigationDestination, 'Profile'));
    await tester.pumpAndSettle();

    // Open visual Theme Picker modal
    await tester.tap(find.byKey(const ValueKey('profile-theme-toggle')));
    await tester.pumpAndSettle();

    expect(find.byType(WorkMindModalCard), findsOneWidget);
    expect(find.byKey(const ValueKey('theme-option-light')), findsOneWidget);
    expect(find.byKey(const ValueKey('theme-option-dark')), findsOneWidget);
    expect(find.byKey(const ValueKey('theme-option-system')), findsOneWidget);

    // Select Dark Mode
    await tester.tap(find.byKey(const ValueKey('theme-option-dark')));
    await tester.pumpAndSettle();
    expect(state.flutterThemeMode, ThemeMode.dark);
    expect(find.byType(WorkMindModalCard), findsNothing);

    final darkContext = tester.element(find.byType(HomeShell));
    expect(darkContext.isDark, isTrue);
    expect(darkContext.wm.bgPrimary, WorkMindColors.dark.bgPrimary);

    // Re-open and switch back to Light Mode
    await tester.tap(find.byKey(const ValueKey('profile-theme-toggle')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('theme-option-light')));
    await tester.pumpAndSettle();
    expect(state.flutterThemeMode, ThemeMode.light);

    final lightContext = tester.element(find.byType(HomeShell));
    expect(lightContext.isDark, isFalse);
    expect(lightContext.wm.bgPrimary, WorkMindColors.light.bgPrimary);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Major app screens render cleanly in both Light and Dark themes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final tasks = _sampleTasks();
    final state = _makeSignedInState(tasks: tasks);
    addTearDown(state.dispose);

    final themePairs = <(String, ThemeData, bool)>[
      ('Light', WorkMindTheme.light(), false),
      ('Dark', WorkMindTheme.dark(), true),
    ];

    for (final (label, themeData, expectDark) in themePairs) {
      Future<void> pumpThemed(Widget child) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: themeData,
            home: child,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        final ctx = tester.element(find.byWidget(child));
        expect(
          ctx.isDark,
          expectDark,
          reason: '$label theme mismatch on ${child.runtimeType}',
        );
      }

      await pumpThemed(HomeShell(state: state));
      await pumpThemed(Scaffold(body: SingleChildScrollView(child: AnalyticsView(state: state))));
      await pumpThemed(
        Scaffold(body: SingleChildScrollView(child: FocusView(state: state))),
      );
      await pumpThemed(TaskEditor(state: state, task: tasks.first));
      await pumpThemed(TaskDetailScreen(state: state, task: tasks.first));
      await pumpThemed(
        NotificationsPage(state: state, onOpenTask: (_) {}),
      );
      await pumpThemed(EditProfilePage(state: state));
      await pumpThemed(AuthScreen(state: state));
      await pumpThemed(
        OnboardingScreen(onGetStarted: () {}, onSignIn: () {}),
      );
      await pumpThemed(
        WorkspaceOnboardingScreen(state: state, allowDismiss: true),
      );
    }

    await tester.pumpWidget(const SizedBox());
  });
}
