import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:task_manager_mobile/src/app.dart';
import 'package:task_manager_mobile/src/models/app_user.dart';
import 'package:task_manager_mobile/src/models/task.dart';
import 'package:task_manager_mobile/src/features/home/home_shell.dart';
import 'package:task_manager_mobile/src/services/api_client.dart';
import 'package:task_manager_mobile/src/state/app_state.dart';
import 'package:task_manager_mobile/src/widgets/motion.dart';
import 'package:task_manager_mobile/src/widgets/task_card.dart';

import 'app_test.dart' show MemoryStore, user;

void main() {
  testWidgets(
    'long lists build visible cards and retain search across tab changes',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final state = AppState(
        ApiClient(
          client: MockClient(
            (r) async => http.Response(
              jsonEncode(
                r.url.path.endsWith('/me')
                    ? {'user': user}
                    : {
                        'tasks': List.generate(
                          500,
                          (i) => {
                            'id': i + 1,
                            'title': 'Task $i',
                            'priority': 'medium',
                            'status': 'pending',
                          },
                        ),
                      },
              ),
              200,
            ),
          ),
        ),
        MemoryStore()..values['access_token'] = 'saved',
      );
      await tester.pumpWidget(TaskManagerApp(state: state));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tasks'));
      await tester.pumpAndSettle();
      expect(find.byType(TaskCard).evaluate().length, lessThan(20));
      expect(find.text('Task 499'), findsNothing);
      await tester.enterText(find.byType(TextField), 'Task 499');
      await tester.pumpAndSettle(const Duration(milliseconds: 200));
      expect(
        find.descendant(
          of: find.byType(TaskCard),
          matching: find.text('Task 499'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tasks'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller?.text,
        'Task 499',
      );
      expect(
        find.descendant(
          of: find.byType(TaskCard),
          matching: find.text('Task 499'),
        ),
        findsOneWidget,
      );
      // Repeated tab changes while transitions are in flight must stay safe.
      for (final label in ['Calendar', 'Home', 'Tasks', 'Profile']) {
        await tester.tap(find.widgetWithText(NavigationDestination, label));
        await tester.pump(const Duration(milliseconds: 30));
      }
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      state.dispose();
    },
  );

  testWidgets(
    'custom animations honor reduced motion and block outgoing taps',
    (tester) async {
      final selected = ValueNotifier(false);
      var oldTaps = 0;
      var reduceMotion = false;
      Widget app() => MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduceMotion),
          child: Scaffold(
            body: ValueListenableBuilder<bool>(
              valueListenable: selected,
              builder: (context, value, _) => MotionSwitcher(
                child: TextButton(
                  key: ValueKey(value),
                  onPressed: value ? () {} : () => oldTaps++,
                  child: Text(value ? 'New' : 'Old'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpWidget(app());
      selected.value = true;
      await tester.pump();
      final oldButton = find.byKey(const ValueKey(false));
      expect(
        find.ancestor(of: oldButton, matching: find.byType(IgnorePointer)),
        findsWidgets,
      );
      reduceMotion = true;
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      expect(
        tester.widget<AnimatedSwitcher>(find.byType(AnimatedSwitcher)).duration,
        Duration.zero,
      );
      expect(find.text('Old'), findsNothing);
      expect(oldTaps, 0);
      await tester.pumpWidget(const SizedBox());
      selected.dispose();
    },
  );

  testWidgets(
    'Home dashboard quick dock filters high priority and survives narrow dark layout',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final seededTasks = [
        {
          'id': 1,
          'title': 'Critical Release Fix',
          'priority': 'high',
          'status': 'in_progress',
          'category': 'Work',
        },
        {
          'id': 2,
          'title': 'Backlog Cleanup',
          'priority': 'low',
          'status': 'pending',
          'category': 'Personal',
        },
      ];

      final state = AppState(
        ApiClient(
          client: MockClient((r) async {
            if (r.url.path.endsWith('/alerts')) {
              return http.Response(
                jsonEncode({'notifications': [], 'unread_count': 0}),
                200,
              );
            }
            if (r.url.path.endsWith('/me')) {
              return http.Response(jsonEncode({'user': user}), 200);
            }
            return http.Response(jsonEncode({'tasks': seededTasks}), 200);
          }),
        ),
        MemoryStore(),
      )
        ..user = AppUser.fromJson(user)
        ..starting = false
        ..readingSession = false
        ..hasLoadedTasks = true
        ..tasks = seededTasks.map(Task.fromJson).toList();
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
            child: HomeShell(state: state),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('High Priority'), findsOneWidget);
      expect(find.text('Focus 25m'), findsOneWidget);
      await tester.ensureVisible(find.text('High Priority'));
      await tester.tap(find.text('High Priority'));
      await tester.pumpAndSettle();

      expect(find.text('WORKSPACE · ALL TASKS'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Critical Release Fix'),
        180,
        scrollable: find
            .descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();

      expect(find.text('Critical Release Fix'), findsOneWidget);
      expect(find.text('Backlog Cleanup'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
