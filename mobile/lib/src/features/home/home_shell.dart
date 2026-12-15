import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../app.dart';
import '../../models/task.dart';
import '../../services/api_exception.dart';
import '../../services/push_notification_service.dart';
import '../../state/app_state.dart';
import '../../state/streak_manager.dart';
import '../../utils/app_strings.dart';
import '../../utils/task_helpers.dart';
import '../../widgets/animated_taskbar.dart';
import '../../widgets/hero_slideshow.dart';
import '../../widgets/motion.dart';
import '../../widgets/streak_widgets.dart';
import '../../widgets/sweet_alert.dart';
import '../../widgets/task_card.dart';
import '../../widgets/task_status_widgets.dart';
import '../../widgets/workmind_dropdown.dart';
import '../../widgets/workspace_home_header.dart';
import '../../widgets/workspace_page_header.dart';

import '../focus/focus_view.dart';
import '../notifications/notifications_page.dart';
import '../nova/nova_ai_sheet.dart';
import '../profile/profile_view.dart';
import '../tasks/task_detail_screen.dart';
import '../tasks/task_editor.dart';

part 'home_calendar.dart';
part 'home_overview.dart';
part 'home_progress.dart';
part 'home_task_list.dart';
part 'home_today_plan.dart';
part 'home_upcoming_tasks.dart';
part 'home_widgets.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.state});
  final AppState state;
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  void _updateView(VoidCallback update) => setState(update);

  int _tab = 0;
  String _query = '', _status = 'all', _priority = 'all';
  String _taskView = 'list', _taskSort = 'due';
  String? _taskCategory;
  String? _error;
  bool _requestedInitialTasks = false;
  bool _pullRefreshTriggered = false;
  final _search = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final Set<String> _collapsedSections = {};
  Timer? _searchDebounce;
  StreamSubscription<RealtimeAlertEvent>? _alertSub;
  DateTime? _lastRefresh;
  DateTime _selectedDay = dateOnly(DateTime.now());
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  AppState get state => widget.state;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _attachRealtimeListeners();
  }

  void _attachRealtimeListeners() {
    _alertSub?.cancel();
    _alertSub = state.incomingAlerts.listen(_onRealtimeAlert);
    state.startRealtimeSync();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (state.consumeOnboardingWelcome()) {
        final messenger = ScaffoldMessenger.maybeOf(context);
        messenger?.showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 4),
            backgroundColor: const Color(0xFF059669),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            content: Text(
              state.isKhmer
                  ? 'សូមស្វាគមន៍មកកាន់ WorkMind! ប្រវត្តិរូប និង Nova AI របស់អ្នកត្រូវបានរៀបចំរួចរាល់។'
                  : 'Welcome to WorkMind! Your profile and Nova AI are ready.',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        );
      }
      final pending = state.takePendingTapAlert();
      if (pending != null) {
        unawaited(_onRealtimeAlert(pending));
      }
    });
  }

  @override
  void didUpdateWidget(covariant HomeShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state != widget.state) {
      oldWidget.state.stopRealtimeSync();
      _attachRealtimeListeners();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _searchDebounce?.cancel();
    _alertSub?.cancel();
    state.stopRealtimeSync();
    _search.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycle) {
    if (lifecycle == AppLifecycleState.resumed) {
      state.startRealtimeSync();
      unawaited(state.syncDeviceToken());
      if (state.user != null &&
          (_lastRefresh == null ||
              DateTime.now().difference(_lastRefresh!) >
                  const Duration(seconds: 30))) {
        _refresh();
      } else if (state.user != null && state.enableRealtimePolling) {
        unawaited(state.syncAlerts());
      }
    } else if (lifecycle == AppLifecycleState.paused ||
        lifecycle == AppLifecycleState.detached) {
      state.stopRealtimeSync();
    }
  }

  Future<void> _onRealtimeAlert(RealtimeAlertEvent event) async {
    if (!mounted) return;
    if (event.tapped) {
      if (event.notificationId.isNotEmpty) {
        unawaited(state.markAlertRead(event.notificationId));
      }
      await _openAlertTarget(event.taskId);
      return;
    }

    if (!MediaQuery.disableAnimationsOf(context)) {
      unawaited(HapticFeedback.mediumImpact());
    }
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 5),
        backgroundColor: const Color(0xFF1E1B4B),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        content: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                CupertinoIcons.bell_fill,
                color: Colors.white,
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  if (event.body.trim().isNotEmpty)
                    Text(
                      event.body,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        action: SnackBarAction(
          label: event.taskId != null ? 'View' : 'Alerts',
          textColor: const Color(0xFFA5B4FC),
          onPressed: () {
            if (event.notificationId.isNotEmpty) {
              unawaited(state.markAlertRead(event.notificationId));
            }
            if (event.taskId != null) {
              unawaited(_openAlertTarget(event.taskId));
            } else {
              _showReminders();
            }
          },
        ),
      ),
    );
  }

  Future<void> _openAlertTarget(int? taskId) async {
    if (!mounted) return;
    if (taskId == null) {
      _showReminders();
      return;
    }
    var match = state.tasks.where((t) => t.id == taskId).firstOrNull;
    if (match == null) {
      try {
        await state.refresh();
      } catch (_) {}
      if (!mounted) return;
      match = state.tasks.where((t) => t.id == taskId).firstOrNull;
    }
    if (match != null) {
      _viewDetail(match);
    } else {
      _message('This task is no longer available.');
    }
  }

  void _selectTab(int value) {
    if (_tab == value) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _tab = value);
  }

  void _openTasksFiltered({String status = 'all', String priority = 'all'}) {
    FocusManager.instance.primaryFocus?.unfocus();
    HapticFeedback.selectionClick();
    _searchDebounce?.cancel();
    _search.clear();
    setState(() {
      _query = '';
      _taskCategory = null;
      _status = status;
      _priority = priority;
      _tab = 1;
    });
  }

  void _openCalendarForDate(DateTime? date) {
    FocusManager.instance.primaryFocus?.unfocus();
    HapticFeedback.selectionClick();
    setState(() {
      final targetDate = date != null
          ? dateOnly(date)
          : dateOnly(DateTime.now());
      _selectedDay = targetDate;
      _month = DateTime(targetDate.year, targetDate.month, 1);
      _tab = 2; // Jump directly to Calendar tab (index 2)
    });
  }

  void _searchTasks(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 180), () {
      if (mounted) setState(() => _query = value.trim().toLowerCase());
    });
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    setState(() => _error = null);
    try {
      if (state.user == null) {
        await state.initialize();
      } else {
        await Future.wait([
          state.refresh(),
          state.streak.checkIn(userId: state.user?.id),
        ]);
        if (state.enableRealtimePolling) {
          unawaited(state.syncAlerts());
        }
      }
      _lastRefresh = DateTime.now();
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = e is ApiException
              ? e.message
              : 'Could not load tasks. Please try again.',
        );
      }
    }
  }

  Future<void> _toggle(Task task) async {
    if (state.isTaskBusy(task.id)) return;

    final willComplete = !task.completed;
    final confirmed = await SweetAlert.confirm(
      context,
      title: willComplete ? 'Mark as Done?' : 'Reopen Task?',
      message: willComplete
          ? 'Do you want to mark "${task.title}" as completed?'
          : 'Do you want to reopen "${task.title}" and set it to In Progress?',
      confirmText: willComplete ? 'Yes, Done!' : 'Yes, Reopen',
      cancelText: 'Cancel',
      confirmColor: willComplete
          ? const Color(0xFF10B981)
          : const Color(0xFF6366F1),
      icon: willComplete
          ? Icons.check_circle_outline_rounded
          : Icons.restart_alt_rounded,
    );

    if (!confirmed || !mounted) return;

    try {
      await state.toggleTask(task);
      if (mounted) {
        if (!MediaQuery.disableAnimationsOf(context)) {
          HapticFeedback.selectionClick();
        }
        if (willComplete) {
          final count = state.streak.streakCount;
          SweetAlert.success(
            context,
            title: '🎉 Great Job!',
            message: state.streak.streakIncreasedToday
                ? 'Task completed! Daily streak extended to $count ${count == 1 ? "Day" : "Days"}! 🔥'
                : 'Task "${task.title}" marked as completed successfully!',
            confirmText: 'Awesome!',
            autoCloseDuration: const Duration(milliseconds: 2400),
          );
        } else {
          SweetAlert.success(
            context,
            title: 'Task Reopened',
            message: 'Task "${task.title}" is now back in progress.',
            confirmText: 'OK',
            autoCloseDuration: const Duration(milliseconds: 1800),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        _message(e is ApiException ? e.message : 'Could not update task.');
      }
    }
  }

  Future<void> _deleteTask(Task task) async {
    if (state.isTaskBusy(task.id)) return;
    final confirmed = await SweetAlert.danger(
      context,
      title: 'Delete Task?',
      message: 'Are you sure you want to delete "${task.title}"?',
      confirmText: 'Yes, Delete',
      cancelText: 'Cancel',
    );
    if (!confirmed || !mounted) return;

    try {
      await state.deleteTask(task.id);
      if (mounted) {
        SweetAlert.success(
          context,
          title: 'Task Deleted',
          message: 'The task has been permanently deleted.',
          confirmText: 'OK',
          autoCloseDuration: const Duration(milliseconds: 1800),
        );
      }
    } catch (e) {
      if (mounted) {
        _message(e is ApiException ? e.message : 'Could not delete task.');
      }
    }
  }

  void _startFocusForTask(Task task) {
    if (state.isTaskBusy(task.id)) return;
    HapticFeedback.mediumImpact();
    state.focus.selectTask(task.id);
    _selectTab(3);
  }

  Future<void> _updateTask(Future<void> Function() action) async {
    try {
      await action();
    } catch (error) {
      if (mounted) {
        _message(
          error is ApiException
              ? error.message
              : 'Could not update task. Please try again.',
        );
      }
    }
  }

  void _message(String value) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(value)));
  void _viewDetail(Task task) {
    if (state.isTaskBusy(task.id)) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TaskDetailScreen(
          state: state,
          task: task,
          onStartFocus: () {
            state.focus.selectTask(task.id);
            Navigator.of(context).pop();
            _selectTab(3);
          },
        ),
      ),
    );
  }

  void _edit([Task? task]) {
    if (task != null && state.isTaskBusy(task.id)) return;
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => TaskEditor(state: state, task: task),
      ),
    );
  }

  List<Task> _sorted(Iterable<Task> tasks) => tasks.toList()
    ..sort((a, b) {
      if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
      if (a.completed != b.completed) return a.completed ? 1 : -1;
      return (a.dueDate ?? DateTime(9999)).compareTo(
        b.dueDate ?? DateTime(9999),
      );
    });

  Widget _cards(
    List<Task> tasks, {
    String emptyTitle = 'Nothing here yet',
    String emptyMessage = 'Add a task and take the next small step.',
  }) {
    if (tasks.isEmpty) {
      return SliverToBoxAdapter(
        child: EmptyTasks(
          title: emptyTitle,
          message: emptyMessage,
          onAdd: () => _edit(),
        ),
      );
    }
    final indices = {for (var i = 0; i < tasks.length; i++) tasks[i].id: i};
    return SliverList.builder(
      itemCount: tasks.length,
      findChildIndexCallback: (key) {
        if (key is! ValueKey<int>) return null;
        return indices[key.value];
      },
      itemBuilder: (context, index) {
        final task = tasks[index];
        return TaskEntrance(
          key: ValueKey(task.id),
          index: index,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: TaskCard(
              task: task,
              busy: state.isTaskBusy(task.id),
              onTap: () => _viewDetail(task),
              onEdit: () => _edit(task),
              onToggle: () => _toggle(task),
              onDelete: () => _deleteTask(task),
              onToggleSubtask: (index) =>
                  _updateTask(() => state.toggleSubtask(task, index)),
              onStatusChange: (newStatus) =>
                  _updateTask(() => state.updateTaskStatus(task, newStatus)),
              onAddSubtask: (title) =>
                  _updateTask(() => state.addSubtask(task, title)),
              onToggleSubPoint: (stepIdx, ptIdx) =>
                  _updateTask(() => state.toggleSubPoint(task, stepIdx, ptIdx)),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: state,
    builder: (context, _) {
      if (state.user == null && !state.starting && state.startupError == null) {
        return const SizedBox.shrink();
      }
      if (state.starting) _requestedInitialTasks = false;
      if (state.user != null &&
          !state.starting &&
          state.startupError == null &&
          !_requestedInitialTasks) {
        _requestedInitialTasks = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _refresh();
        });
      }
      final sessionReady =
          state.user != null && !state.starting && state.startupError == null;
      final visibleError = state.startupError ?? _error;
      return Scaffold(
        body: Stack(
          children: [
            // Soft atmospheric ambient glow at the top right
            Positioned(
              top: -60,
              right: -50,
              child: IgnorePointer(
                child: Container(
                  width: 300,
                  height: 300,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        const Color(0xFF7047F5).withValues(alpha: 0.14),
                        const Color(0xFF5B4DFF).withValues(alpha: 0.06),
                        Colors.transparent,
                      ],
                      stops: const [0.0, 0.55, 1.0],
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Column(
                children: [
                  MotionSwitcher(
                    child: visibleError == null || _tab == 3
                        ? const SizedBox.shrink(key: ValueKey('no-error'))
                        : MaterialBanner(
                            key: ValueKey(visibleError),
                            content: Text(visibleError),
                            leading: const Icon(Icons.cloud_off_outlined),
                            actions: [
                              TextButton(
                                onPressed: state.startupError != null
                                    ? state.initialize
                                    : _refresh,
                                child: const Text('Retry'),
                              ),
                              if (state.startupError != null)
                                TextButton(
                                  onPressed: state.clearSession,
                                  child: const Text('Sign in'),
                                ),
                            ],
                          ),
                  ),
                  Expanded(
                    child: IndexedStack(
                      index: _tab == 3 ? 1 : 0,
                      children: [
                        NotificationListener<ScrollNotification>(
                          onNotification: (notification) {
                            if (notification.depth != 0) return false;
                            if (notification is ScrollUpdateNotification &&
                                notification.metrics.axis == Axis.vertical &&
                                notification.metrics.pixels <= -64 &&
                                !_pullRefreshTriggered &&
                                !state.busy) {
                              _pullRefreshTriggered = true;
                              HapticFeedback.mediumImpact();
                              final action = sessionReady
                                  ? _refresh()
                                  : state.initialize();
                              action.whenComplete(() {
                                if (mounted) _pullRefreshTriggered = false;
                              });
                            } else if (notification is ScrollEndNotification &&
                                !state.busy) {
                              _pullRefreshTriggered = false;
                            }
                            return false;
                          },
                          child: MotionSwitcher(
                            child: CustomScrollView(
                              key: PageStorageKey(
                                'tab-$_tab-${state.hasLoadedTasks || state.tasks.isNotEmpty || _tab == 4}',
                              ),
                              physics: const BouncingScrollPhysics(
                                parent: AlwaysScrollableScrollPhysics(),
                              ),
                              slivers: [
                                SliverPadding(
                                  padding: EdgeInsets.fromLTRB(
                                    (MediaQuery.sizeOf(context).width - 640)
                                            .clamp(32, double.infinity) /
                                        2,
                                    12,
                                    (MediaQuery.sizeOf(context).width - 640)
                                            .clamp(32, double.infinity) /
                                        2,
                                    100,
                                  ),
                                  sliver: SliverMainAxisGroup(
                                    slivers: !sessionReady
                                        ? _homeLoading()
                                        : !state.hasLoadedTasks &&
                                              state.tasks.isEmpty &&
                                              _tab != 4 &&
                                              _tab != 3 &&
                                              _tab != 0
                                        ? [
                                            SliverToBoxAdapter(
                                              child: state.busy
                                                  ? const TaskLoadingPlaceholder()
                                                  : const EmptyTasks(
                                                      title: 'Let’s reconnect',
                                                      message: 'Pull down or tap Retry to load your tasks.',
                                                    ),
                                            ),
                                          ]
                                        : switch (_tab) {
                                            0 => _home(),
                                            1 => _tasks(),
                                            2 => _calendar(),
                                            3 => const <Widget>[],
                                            _ => [
                                              SliverToBoxAdapter(
                                                child: _profile(),
                                              ),
                                            ],
                                          },
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        SingleChildScrollView(
                          key: const PageStorageKey('focus-scroll'),
                          padding: const EdgeInsets.only(top: 4, bottom: 24),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 640),
                              child: FocusView(state: state),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        floatingActionButton: ExcludeSemantics(
          excluding: !sessionReady || _tab == 4 || _tab == 3,
          child: IgnorePointer(
            ignoring: !sessionReady || _tab == 4 || _tab == 3,
            child: AnimatedScale(
              scale: !sessionReady || _tab == 4 || _tab == 3 ? 0 : 1,
              duration: motionDuration(context),
              curve: Curves.easeOutCubic,
              child: PulsingGlowFAB(
                child: BouncingInteractive(
                  onTap: () => _tab == 1 ? _newWorkspaceTask() : _edit(),
                  scaleFactor: 0.92,
                  child: Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(19),
                      gradient: const LinearGradient(
                        colors: [Color(0xFF6A57FF), Color(0xFF5B4DFF)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: brandPurple.withValues(alpha: 0.45),
                          blurRadius: 18,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: const Center(
                      child: Icon(
                        CupertinoIcons.add,
                        size: 28,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        bottomNavigationBar: AnimatedTaskbar(
          selectedIndex: _tab,
          onItemSelected: (value) {
            if (sessionReady) _selectTab(value);
          },
          items: [
            TaskbarItem(
              icon: CupertinoIcons.house,
              selectedIcon: CupertinoIcons.house_fill,
              label: wmText(state.isKhmer, 'Home', 'ទំព័រដើម'),
            ),
            TaskbarItem(
              icon: CupertinoIcons.checkmark_square,
              selectedIcon: CupertinoIcons.checkmark_square_fill,
              label: wmText(state.isKhmer, 'Tasks', 'កិច្ចការ'),
              badge:
                  state.tasks.any(
                    (t) => !t.completed && (t.priority == 'high' || t.overdue),
                  )
                  ? '${state.tasks.where((t) => !t.completed && (t.priority == 'high' || t.overdue)).length}'
                  : null,
            ),
            TaskbarItem(
              icon: CupertinoIcons.calendar,
              selectedIcon: CupertinoIcons.calendar_today,
              label: wmText(state.isKhmer, 'Calendar', 'ប្រតិទិន'),
            ),
            TaskbarItem(
              icon: CupertinoIcons.timer,
              selectedIcon: CupertinoIcons.timer_fill,
              label: wmText(state.isKhmer, 'Focus', 'ផ្តោត'),
            ),
            TaskbarItem(
              icon: CupertinoIcons.person,
              selectedIcon: CupertinoIcons.person_fill,
              label: wmText(state.isKhmer, 'Profile', 'ប្រវត្តិរូប'),
            ),
          ],
        ),
      );
    },
  );

  Widget _profile() => ProfileView(
    state: state,
    onOpenFocus: () => _selectTab(3),
    onOpenNotifications: _showReminders,
  );

  void _showReminders() {
    unawaited(state.loadAlerts());
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => NotificationsPage(
          state: state,
          onOpenTask: (taskId) => unawaited(_openAlertTarget(taskId)),
        ),
      ),
    );
  }
}
