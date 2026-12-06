import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../app.dart';
import '../models/task.dart';
import '../services/api_exception.dart';
import '../services/push_notification_service.dart';
import '../state/app_state.dart';
import '../state/streak_manager.dart';
import '../utils/app_strings.dart';
import '../utils/task_helpers.dart';
import '../widgets/animated_taskbar.dart';
import '../widgets/hero_slideshow.dart';
import '../widgets/motion.dart';
import '../widgets/streak_widgets.dart';
import '../widgets/sweet_alert.dart';
import '../widgets/task_card.dart';
import '../widgets/task_clipboard_graphic.dart';
import '../widgets/task_status_widgets.dart';
import '../widgets/workspace_home_header.dart';
import '../widgets/workspace_page_header.dart';

import 'focus_view.dart';
import 'notifications_page.dart';
import 'nova_ai_sheet.dart';
import 'profile_view.dart';
import 'task_detail_screen.dart';
import 'task_editor.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.state});
  final AppState state;
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  int _tab = 0;
  String _query = '', _status = 'all', _priority = 'all';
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

  void _openTasksFiltered({
    String status = 'all',
    String priority = 'all',
  }) {
    FocusManager.instance.primaryFocus?.unfocus();
    HapticFeedback.selectionClick();
    setState(() {
      _status = status;
      _priority = priority;
      _tab = 1;
    });
  }

  void _openCalendarForDate(DateTime? date) {
    FocusManager.instance.primaryFocus?.unfocus();
    HapticFeedback.selectionClick();
    setState(() {
      final targetDate =
          date != null ? dateOnly(date) : dateOnly(DateTime.now());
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
      confirmColor: willComplete ? const Color(0xFF10B981) : const Color(0xFF6366F1),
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
      if (state.user != null && !state.starting &&
          state.startupError == null && !_requestedInitialTasks) {
        _requestedInitialTasks = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _refresh();
        });
      }
      final sessionReady = state.user != null && !state.starting && state.startupError == null;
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
                                onPressed: state.startupError != null ? state.initialize : _refresh,
                                child: const Text('Retry'),
                              ),
                              if (state.startupError != null)
                                TextButton(onPressed: state.clearSession, child: const Text('Sign in')),
                            ],
                          ),
                  ),
                  Expanded(
                    child: IndexedStack(
                      index: _tab == 3 ? 1 : 0,
                      children: [
                        NotificationListener<ScrollNotification>(
                          onNotification: (notification) {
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
                                    (MediaQuery.sizeOf(context).width - 640).clamp(
                                          32,
                                          double.infinity,
                                        ) /
                                        2,
                                    12,
                                    (MediaQuery.sizeOf(context).width - 640).clamp(
                                          32,
                                          double.infinity,
                                        ) /
                                        2,
                                    100,
                                  ),
                                  sliver: SliverMainAxisGroup(
                                    slivers:
                                        !sessionReady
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
                                                              message:
                                                                  'Pull down or tap Retry to load your tasks.',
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
                  onTap: () => _edit(),
                  scaleFactor: 0.92,
                  child: Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(19),
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFF6A57FF),
                          Color(0xFF5B4DFF),
                        ],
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
                      child: Icon(CupertinoIcons.add, size: 28, color: Colors.white),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        bottomNavigationBar: AnimatedTaskbar(
          selectedIndex: _tab,
          onItemSelected: (value) { if (sessionReady) _selectTab(value); },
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
              badge: state.tasks.any(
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

  List<Widget> _homeLoading() => [
    SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 6),
          WorkspacePageHeader(
            eyebrow: 'WORKSPACE',
            title: 'Home',
            subtitle: state.startupError != null || _error != null
                ? 'Your workspace will appear when reconnected.'
                : 'Loading your tasks and schedule…',
          ),
          const SizedBox(height: 20),
          if (state.starting || state.busy)
            const HomeBodySkeleton()
          else
            const EmptyTasks(
              title: 'Let’s reconnect',
              message: 'Pull down or tap Retry to load your workspace.',
            ),
        ],
      ),
    ),
  ];

  List<Widget> _home() {
    final total = state.tasks.length;
    final completed = state.tasks.where((t) => t.completed).length;
    final inProgressCount =
        state.tasks.where((t) => t.status == 'in_progress').length;
    final pendingCount = state.tasks.where((t) => t.status == 'pending').length;
    final progressRatio = total > 0 ? (completed / total).clamp(0.0, 1.0) : 0.0;

    return [
      SliverToBoxAdapter(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 6),
            // 1. Header: Avatar + "Hello, Chun 👋" + "Plan · Organize · Get Things Done" + Bell
            StaggeredSectionEntrance(
              index: 0,
              child: WorkspaceHomeHeader(
                state: state,
                bellKey: const ValueKey('home-notification-bell'),
                onOpenNova: () => showNovaAiSheet(
                  context,
                  state: state,
                  onOpenTask: _viewDetail,
                ),
                onOpenNotifications: _showReminders,
              ),
            ),
            const SizedBox(height: 14),

            if (state.busy)
              const HomeBodySkeleton()
            else ...[
              // 1.5 Quick Action & Focus Pulse Dock
              StaggeredSectionEntrance(
                index: 0,
                child: _buildQuickActionDock(state.tasks),
              ),
              const SizedBox(height: 14),

              // 2. Hero Slideshow / Carousel (Interactive, Auto-playing & Swipeable)
              StaggeredSectionEntrance(
                index: 1,
                child: HomeHeroSlideshow(
                  total: total,
                  completed: completed,
                  streak: state.streak,
                  onOpenTasks: () => _selectTab(1),
                  onOpenFocus: () => _selectTab(3),
                  onOpenStreak: () =>
                      showStreakCelebrationSheet(context, state.streak),
                ),
              ),
              const SizedBox(height: 14),

              // 2.5 Nova AI & Daily Standup Card (Synced with Web)
              StaggeredSectionEntrance(
                index: 1,
                child: _buildNovaAssistantCard(),
              ),
              const SizedBox(height: 16),

              // 3. "Today's Plan" Timeline Card with connecting line & status badges
              StaggeredSectionEntrance(
                index: 2,
                child: _buildTodaysPlanCard(state.tasks),
              ),
              const SizedBox(height: 16),

              // 4. Middle Row: "My Progress" (Donut Chart) + "Streak" (Live Animated Daily Streak)
              StaggeredSectionEntrance(
                index: 3,
                child: _buildMockupProgressAndStreakRow(
                  total: total,
                  completed: completed,
                  inProgress: inProgressCount,
                  pending: pendingCount,
                  progressRatio: progressRatio,
                  streak: state.streak,
                ),
              ),
              const SizedBox(height: 16),

              // 6. "Upcoming Tasks" Card with bullet dots & category tags
              StaggeredSectionEntrance(
                index: 4,
                child: _buildUpcomingTasksCard(state.tasks),
              ),
            ],
            const SizedBox(height: 28),
          ],
        ),
      ),
    ];
  }

  Widget _buildQuickActionDock(List<Task> tasks) {
    final wm = context.wm;
    final isKm = state.isKhmer;
    final today = dateOnly(DateTime.now());
    final dueTodayCount =
        tasks.where((t) => !t.completed && t.dueDate == today).length;
    final highPriorityCount =
        tasks.where((t) => !t.completed && t.priority == 'high').length;
    final inProgressCount =
        tasks.where((t) => t.status == 'in_progress').length;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: [
          _QuickDockChip(
            icon: CupertinoIcons.add_circled_solid,
            label: wmText(isKm, 'New Task', 'បន្ថែមកិច្ចការ'),
            fg: Colors.white,
            bg: wm.brand,
            border: wm.brand,
            onTap: () => _edit(),
          ),
          const SizedBox(width: 8),
          _QuickDockChip(
            icon: CupertinoIcons.flame_fill,
            label: wmText(isKm, 'High Priority', 'អាទិភាពខ្ពស់'),
            badge: highPriorityCount > 0 ? '$highPriorityCount' : null,
            fg: wm.dangerFg,
            bg: wm.dangerBg,
            border: wm.dangerBorder,
            onTap: () => _openTasksFiltered(priority: 'high'),
          ),
          const SizedBox(width: 8),
          _QuickDockChip(
            icon: CupertinoIcons.bolt_fill,
            label: wmText(isKm, 'In Progress', 'កំពុងធ្វើ'),
            badge: inProgressCount > 0 ? '$inProgressCount' : null,
            fg: wm.violetFg,
            bg: wm.violetBg,
            border: wm.violetBorder,
            onTap: () => _openTasksFiltered(status: 'in_progress'),
          ),
          const SizedBox(width: 8),
          _QuickDockChip(
            icon: CupertinoIcons.calendar_today,
            label: wmText(isKm, 'Today', 'ថ្ងៃនេះ'),
            badge: dueTodayCount > 0 ? '$dueTodayCount' : null,
            fg: wm.brandForeground,
            bg: wm.brandSoftBg,
            border: wm.brandSoftBorder,
            onTap: () => _openCalendarForDate(today),
          ),
          const SizedBox(width: 8),
          _QuickDockChip(
            icon: CupertinoIcons.timer_fill,
            label: wmText(isKm, 'Focus 25m', 'ផ្តោត 25នាទី'),
            fg: wm.infoFg,
            bg: wm.infoBg,
            border: wm.infoBorder,
            onTap: () => _selectTab(3),
          ),
        ],
      ),
    );
  }

  Widget _buildNovaAssistantCard() {
    final isKm = state.isKhmer;
    final brief = state.standupBrief;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      key: const ValueKey('home-nova-ai-card'),
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? const [Color(0xFF1E1B4B), Color(0xFF312E81), Color(0xFF3B2F87)]
              : const [Color(0xFF1E1B4B), Color(0xFF312E81), Color(0xFF4338CA)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: const Color(0xFF818CF8).withValues(alpha: isDark ? 0.34 : 0.24),
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4F46E5).withValues(alpha: isDark ? 0.28 : 0.22),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.2),
                    width: 0.8,
                  ),
                ),
                child: const Icon(
                  CupertinoIcons.sparkles,
                  color: Color(0xFFC4B5FD),
                  size: 19,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            wmText(isKm, 'Nova AI Copilot', 'ជំនួយការ Nova AI'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            'AI',
                            style: TextStyle(
                              color: Color(0xFFE0E7FF),
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      wmText(
                        isKm,
                        'Synced chat, Magic Breakdown & Daily Standup',
                        'ជជែក AI បំបែកកិច្ចការ និងសង្ខេបប្រចាំថ្ងៃ',
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.76),
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (brief != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    brief.headline,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (brief.focusAdvice.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      brief.focusAdvice,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 11.5,
                        height: 1.35,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: () => showNovaAiSheet(
                  context,
                  state: state,
                  onOpenTask: _viewDetail,
                ),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 38),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF312E81),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(CupertinoIcons.chat_bubble_2_fill, size: 15),
                label: Text(
                  wmText(isKm, 'Ask Nova', 'សួរ Nova'),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: state.loadingStandup
                    ? null
                    : () => unawaited(state.loadStandupBrief()),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 38),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  foregroundColor: Colors.white,
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.28)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: state.loadingStandup
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(CupertinoIcons.sun_max_fill, size: 15),
                label: Text(
                  wmText(isKm, 'Daily Standup', 'សង្ខេបថ្ងៃនេះ'),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // 3. "Today's Plan" Timeline Card
  Widget _buildTodaysPlanCard(List<Task> tasks) {
    final wm = context.wm;
    final today = dateOnly(DateTime.now());
    final todayTasks = tasks.where((t) => t.dueDate == today).toList();
    final planTasks =
        todayTasks.isNotEmpty ? todayTasks.take(3).toList() : tasks.take(3).toList();
    final donePlanCount = planTasks.where((t) => t.completed).length;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: wm.cardDecoration(radius: 24, borderWidth: 1.2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: wm.brandSoftBg,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: wm.brandSoftBorder, width: 0.8),
                ),
                child: Icon(
                  CupertinoIcons.calendar_today,
                  color: wm.brandForeground,
                  size: 19,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Today's Plan",
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: wm.textPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      planTasks.isEmpty
                          ? 'No tasks scheduled yet'
                          : '${planTasks.length} scheduled · $donePlanCount completed',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: wm.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => _selectTab(1),
                style: TextButton.styleFrom(
                  foregroundColor: wm.brandForeground,
                  backgroundColor: wm.brandSoftBg,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'View All',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                    SizedBox(width: 3),
                    Icon(CupertinoIcons.chevron_right, size: 12),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Timeline items
          if (state.busy)
            const TaskLoadingPlaceholder(itemCount: 2)
          else if (planTasks.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Center(
                child: Column(
                  children: [
                    Text(
                      'No tasks scheduled for today',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: wm.textMuted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: () => _edit(),
                      icon: const Icon(CupertinoIcons.add, size: 16),
                      label: const Text('Add Task to Today'),
                      style: TextButton.styleFrom(
                        foregroundColor: wm.brandForeground,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            ...List.generate(planTasks.length, (index) {
              final task = planTasks[index];
              final isLast = index == planTasks.length - 1;
              return _buildTimelineItem(task, isLast, index);
            }),
        ],
      ),
    );
  }

  Widget _buildTimelineItem(Task task, bool isLast, int index) {
    final wm = context.wm;
    final isDone = task.completed;
    final isInProgress = task.status == 'in_progress';

    final timeStr = _formatTimelineTime(task.dueDate, index);

    return InkWell(
      onTap: () => _viewDetail(task),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Node + Connecting vertical line
              SizedBox(
                width: 24,
                child: Column(
                  children: [
                    GestureDetector(
                      onTap: () {
                        HapticFeedback.lightImpact();
                        _toggle(task);
                      },
                      child: isDone
                          ? Container(
                              width: 22,
                              height: 22,
                              decoration: const BoxDecoration(
                                color: Color(0xFF10B981),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                CupertinoIcons.checkmark_alt,
                                color: Colors.white,
                                size: 14,
                              ),
                            )
                          : isInProgress
                              ? InProgressBreathingPulse(
                                  glowColor: wm.violetFg,
                                  child: Container(
                                    width: 22,
                                    height: 22,
                                    decoration: BoxDecoration(
                                      color: wm.bgElevated,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: wm.violetFg,
                                        width: 2.5,
                                      ),
                                    ),
                                    child: Center(
                                      child: Container(
                                        width: 9,
                                        height: 9,
                                        decoration: BoxDecoration(
                                          color: wm.violetFg,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                    ),
                                  ),
                                )
                              : Container(
                                  width: 20,
                                  height: 20,
                                  decoration: BoxDecoration(
                                    color: wm.bgElevated,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: wm.borderStrong,
                                      width: 2,
                                    ),
                                  ),
                                ),
                    ),
                    if (!isLast)
                      Expanded(
                        child: Container(
                          width: 2,
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          color: wm.border,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 10),

              // Title & Time & Subtask checklist pill
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(11, 10, 11, 10),
                    decoration: BoxDecoration(
                      color: isInProgress
                          ? wm.brandSoftBg.withValues(alpha: 0.55)
                          : task.overdue
                              ? wm.dangerBg.withValues(alpha: 0.45)
                              : wm.bgSubtle,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isInProgress
                            ? wm.brandSoftBorder
                            : task.overdue
                                ? wm.dangerBorder
                                : wm.border,
                        width: 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              margin: const EdgeInsets.only(right: 6),
                              decoration: BoxDecoration(
                                color: wm.priorityFg(task.priority),
                                shape: BoxShape.circle,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                task.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: isDone ? wm.textFaint : wm.textPrimary,
                                  decoration: isDone
                                      ? TextDecoration.lineThrough
                                      : null,
                                  decorationColor: wm.textFaint,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            Text(
                              timeStr,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                                color: wm.textMuted,
                              ),
                            ),
                            if (task.overdue)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: wm.dangerBg,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  'Overdue',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: wm.dangerFg,
                                  ),
                                ),
                              ),
                            if (task.subtasks.isNotEmpty) ...[
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: task.completedSubtasks ==
                                          task.subtasks.length
                                      ? wm.successBg
                                      : wm.bgMuted,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      CupertinoIcons.list_bullet,
                                      size: 11,
                                      color: task.completedSubtasks ==
                                              task.subtasks.length
                                          ? wm.successFg
                                          : wm.textMuted,
                                    ),
                                    const SizedBox(width: 3),
                                    Flexible(
                                      child: Text(
                                        '${task.completedSubtasks}/${task.subtasks.length} steps',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                          color: task.completedSubtasks ==
                                                  task.subtasks.length
                                              ? wm.successFg
                                              : wm.textMuted,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            InteractiveTaskStatusBadge(
                              status: task.status,
                              dense: true,
                              onTap: () async {
                                final chosen = await showTaskStatusPickerSheet(
                                  context,
                                  currentStatus: task.status,
                                );
                                if (chosen != null && chosen != task.status) {
                                  await state.updateTaskStatus(task, chosen);
                                }
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatTimelineTime(DateTime? date, int index) {
    if (date != null) {
      final start = DateFormat('h:mm a').format(date);
      final end =
          DateFormat('h:mm a').format(date.add(const Duration(hours: 1)));
      return '$start – $end';
    }
    const defaultSlots = [
      '8:00 AM – 9:00 AM',
      '10:00 AM – 12:00 PM',
      '2:00 PM – 3:00 PM',
      '4:00 PM – 5:00 PM',
    ];
    return defaultSlots[index % defaultSlots.length];
  }

  // 4. Middle Row: "My Progress" (Donut Chart) + "Streak" (Live Animated Daily Streak)
  Widget _buildMockupProgressAndStreakRow({
    required int total,
    required int completed,
    required int inProgress,
    required int pending,
    required double progressRatio,
    required StreakManager streak,
  }) {
    final wm = context.wm;

    Widget buildProgressCard() => BouncingInteractive(
      onTap: () => _selectTab(1),
      scaleFactor: 0.97,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: wm.cardDecoration(radius: 22, borderWidth: 1.2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: wm.brandSoftBg,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(
                    CupertinoIcons.chart_bar_alt_fill,
                    color: wm.brandForeground,
                    size: 15,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'My Progress',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: wm.textPrimary,
                          letterSpacing: -0.2,
                        ),
                      ),
                      Text(
                        "This week's completion",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          color: wm.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                // Animated Donut circular progress ring
                SizedBox(
                  width: 78,
                  height: 78,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(
                      begin: 0.0,
                      end: progressRatio > 0 ? progressRatio : 0.04,
                    ),
                    duration: motionDuration(context, 750),
                    curve: Curves.easeOutCubic,
                    builder: (context, animRatio, _) {
                      final pct = (progressRatio * 100).round();
                      return Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox(
                            width: 78,
                            height: 78,
                            child: CircularProgressIndicator(
                              value: animRatio,
                              strokeWidth: 8,
                              strokeCap: StrokeCap.round,
                              backgroundColor: wm.brandSoftBg,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                wm.brand,
                              ),
                            ),
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AnimatedNumericText(
                                value: pct,
                                builder: (context, animatedPct) => Text(
                                  '$animatedPct%',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: wm.textPrimary,
                                    letterSpacing: -0.4,
                                  ),
                                ),
                              ),
                              Text(
                                'Completed',
                                style: TextStyle(
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w600,
                                  color: wm.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(width: 14),
                // Legend with Cupertino iOS Icons
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _progressLegendItem(
                        icon: CupertinoIcons.checkmark_circle_fill,
                        iconColor: wm.successFg,
                        count: completed,
                        label: 'Done',
                      ),
                      const SizedBox(height: 6),
                      _progressLegendItem(
                        icon: CupertinoIcons.play_circle_fill,
                        iconColor: wm.violetFg,
                        count: inProgress,
                        label: 'In Progress',
                      ),
                      const SizedBox(height: 6),
                      _progressLegendItem(
                        icon: CupertinoIcons.circle,
                        iconColor: wm.textFaint,
                        count: pending,
                        label: 'To Do',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(1);
        final stackVertically =
            constraints.maxWidth < 330 ||
            (textScale > 1.2 && constraints.maxWidth < 360);

        if (stackVertically) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              buildProgressCard(),
              const SizedBox(height: 12),
              AnimatedStreakCard(streak: streak),
            ],
          );
        }

        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(flex: 6, child: buildProgressCard()),
              const SizedBox(width: 12),
              Expanded(flex: 4, child: AnimatedStreakCard(streak: streak)),
            ],
          ),
        );
      },
    );
  }

  Widget _progressLegendItem({
    required IconData icon,
    required Color iconColor,
    required int count,
    required String label,
  }) {
    final wm = context.wm;
    return Row(
      children: [
        Icon(icon, size: 14, color: iconColor),
        const SizedBox(width: 6),
        Text(
          '$count',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            color: wm.textPrimary,
          ),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: wm.textMuted,
            ),
          ),
        ),
      ],
    );
  }

  // 6. "Upcoming Tasks" Card with Direct Calendar Connection
  Widget _buildUpcomingTasksCard(List<Task> tasks) {
    final wm = context.wm;
    final now = DateTime.now();
    final today = dateOnly(now);
    final tomorrow = today.add(const Duration(days: 1));

    // Sort strictly future upcoming tasks chronologically
    final futureTasks = tasks
        .where((t) =>
            !t.completed && t.dueDate != null && t.dueDate!.isAfter(today))
        .toList()
      ..sort((a, b) => a.dueDate!.compareTo(b.dueDate!));

    // Fallbacks if fewer than 3 future tasks: pending due today or unscheduled
    final remainingCapacity = 3 - futureTasks.length;
    final List<Task> upcoming = [...futureTasks];
    if (remainingCapacity > 0) {
      final additional = tasks
          .where((t) =>
              !t.completed &&
              !upcoming.any((u) => u.id == t.id) &&
              (t.dueDate == null || t.dueDate == today))
          .take(remainingCapacity)
          .toList();
      upcoming.addAll(additional);
    }

    final firstDate =
        futureTasks.isNotEmpty ? futureTasks.first.dueDate : tomorrow;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: wm.cardDecoration(radius: 24, borderWidth: 1.2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with Direct Calendar Button
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: wm.brandSoftBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: wm.brandSoftBorder, width: 0.8),
                ),
                child: Icon(
                  CupertinoIcons.calendar_badge_plus,
                  color: wm.brandForeground,
                  size: 19,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Upcoming Tasks',
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: wm.textPrimary,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      upcoming.isEmpty
                          ? 'No tasks scheduled'
                          : '${upcoming.length} upcoming in your calendar',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: wm.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              // Direct Link to Calendar Page
              TextButton.icon(
                onPressed: () => _openCalendarForDate(firstDate),
                style: TextButton.styleFrom(
                  foregroundColor: wm.brandForeground,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  backgroundColor: wm.brandSoftBg,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                icon: const Icon(CupertinoIcons.calendar, size: 14),
                label: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Calendar',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                        letterSpacing: -0.1,
                      ),
                    ),
                    SizedBox(width: 3),
                    Icon(CupertinoIcons.chevron_right, size: 12),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Items
          if (state.busy)
            const TaskLoadingPlaceholder(itemCount: 2)
          else if (upcoming.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Center(
                child: Column(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: wm.bgMuted,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        CupertinoIcons.calendar_today,
                        color: wm.textMuted,
                        size: 22,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'No upcoming tasks in your schedule',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: wm.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Schedule a task with a future deadline to see it here.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: wm.textMuted,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.icon(
                          onPressed: () => _edit(),
                          icon: const Icon(CupertinoIcons.add, size: 15),
                          label: const Text('Add Task',
                              style: TextStyle(
                                  fontSize: 12.5, fontWeight: FontWeight.w700)),
                          style: FilledButton.styleFrom(
                            backgroundColor: wm.brand,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 8),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => _openCalendarForDate(today),
                          icon: const Icon(CupertinoIcons.calendar,
                              size: 15),
                          label: const Text('Open Calendar',
                              style: TextStyle(
                                  fontSize: 12.5, fontWeight: FontWeight.w600)),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: wm.brandForeground,
                            side: BorderSide(color: wm.brandSoftBorder),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 8),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            )
          else
            ...List.generate(upcoming.length, (index) {
              final task = upcoming[index];
              final isLast = index == upcoming.length - 1;
              return _buildUpcomingTaskItem(task, isLast);
            }),
        ],
      ),
    );
  }

  Widget _buildUpcomingTaskItem(Task task, bool isLast) {
    final wm = context.wm;
    final catName =
        task.category.trim().isNotEmpty ? task.category.trim() : 'Work';
    final catClr = wm.categoryFg(catName);
    final catBg = wm.categoryBg(catName);
    final dateMeta = _getUpcomingDateMeta(task.dueDate);

    return Container(
      margin: EdgeInsets.only(bottom: isLast ? 0 : 10),
      decoration: wm.subtleDecoration(radius: 16, borderWidth: 1.1),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _viewDetail(task),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // 1. Mini Tear-off Calendar Tile (Tapping jumps to Calendar date!)
                Tooltip(
                  message: 'View on Calendar',
                  child: InkWell(
                    onTap: () => _openCalendarForDate(task.dueDate),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      width: 48,
                      height: 52,
                      decoration: BoxDecoration(
                        color: wm.bgElevated,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: dateMeta.accentColor.withValues(alpha: 0.35),
                          width: 1.2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: dateMeta.accentColor.withValues(alpha: 0.1),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          // Top colored stripe with Day/Month label
                          Container(
                            height: 17,
                            width: double.infinity,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: dateMeta.accentColor,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(8.5),
                              ),
                            ),
                            child: Text(
                              dateMeta.header,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 8.5,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                          // Day number
                          Expanded(
                            child: Center(
                              child: Text(
                                dateMeta.day,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: dateMeta.accentColor,
                                  letterSpacing: -0.5,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),

                // 2. Main Task Details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Task Title with Priority indicator dot
                      Row(
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            margin: const EdgeInsets.only(right: 6),
                            decoration: BoxDecoration(
                              color: wm.priorityFg(task.priority),
                              shape: BoxShape.circle,
                            ),
                          ),
                          Expanded(
                            child: Text(
                              task.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: wm.textPrimary,
                                letterSpacing: -0.2,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),

                      // Schedule info & Subtask count
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                CupertinoIcons.clock,
                                size: 12.5,
                                color: dateMeta.accentColor,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  dateMeta.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: dateMeta.isTomorrow
                                        ? dateMeta.accentColor
                                        : wm.textMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (task.subtasks.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 1.5,
                              ),
                              decoration: BoxDecoration(
                                color: task.completedSubtasks ==
                                        task.subtasks.length
                                    ? wm.successBg
                                    : wm.bgMuted,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '✓ ${task.completedSubtasks}/${task.subtasks.length} steps',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: task.completedSubtasks ==
                                          task.subtasks.length
                                      ? wm.successFg
                                      : wm.textMuted,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),

                // 3. Category Tag & Action Button to jump to Calendar
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Category Badge Pill
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3.5,
                      ),
                      decoration: BoxDecoration(
                        color: catBg,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(categoryIcon(catName), size: 11, color: catClr),
                          const SizedBox(width: 3.5),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 84),
                            child: Text(
                              catName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: catClr,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 5),
                    // Quick "Open in Calendar" Icon button
                    Tooltip(
                      message: 'Show on Calendar',
                      child: InkWell(
                        onTap: () => _openCalendarForDate(task.dueDate),
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 3),
                          decoration: BoxDecoration(
                            color: wm.bgElevated,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: wm.border),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                CupertinoIcons.calendar,
                                size: 12,
                                color: wm.brandForeground,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                'View',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: wm.brandForeground,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  ({String header, String day, String label, Color accentColor, bool isTomorrow})
      _getUpcomingDateMeta(DateTime? date) {
    if (date == null) {
      return (
        header: 'LATER',
        day: '--',
        label: 'No due date set',
        accentColor: const Color(0xFF64748B),
        isTomorrow: false,
      );
    }
    final now = DateTime.now();
    final today = dateOnly(now);
    final tomorrow = today.add(const Duration(days: 1));
    final d = dateOnly(date);
    final timeStr = DateFormat('h:mm a').format(date);

    if (d == today) {
      return (
        header: 'TODAY',
        day: '${date.day}',
        label: 'Today, $timeStr',
        accentColor: const Color(0xFF10B981),
        isTomorrow: false,
      );
    } else if (d == tomorrow) {
      return (
        header: 'TMRW',
        day: '${date.day}',
        label: 'Tomorrow, $timeStr',
        accentColor: const Color(0xFF6366F1),
        isTomorrow: true,
      );
    } else {
      final diff = d.difference(today).inDays;
      final header = diff > 1 && diff <= 6
          ? DateFormat('EEE').format(date).toUpperCase()
          : DateFormat('MMM').format(date).toUpperCase();
      final diffLabel = diff > 0 ? ' (In $diff days)' : '';
      return (
        header: header,
        day: '${date.day}',
        label: '${DateFormat('MMM d').format(date)}, $timeStr$diffLabel',
        accentColor: const Color(0xFF3864ED),
        isTomorrow: false,
      );
    }
  }

  Widget _section(String title, {Widget? trailing}) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: context.wm.textPrimary,
            ),
          ),
        ),
        ?trailing,
      ],
    ),
  );

  Widget _tasksFilterPill({
    required String label,
    required int count,
    required IconData icon,
    required Color iconColor,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final wm = context.wm;
    return BouncingInteractive(
      onTap: onTap,
      scaleFactor: 0.94,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? wm.brand : wm.bgElevated,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: isSelected ? wm.brand : wm.border,
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? wm.brand.withValues(alpha: 0.3)
                  : wm.cardShadowColor.withValues(alpha: wm.shadowOpacity),
              blurRadius: isSelected ? 8 : 4,
              offset: isSelected ? const Offset(0, 3) : const Offset(0, 1),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 17,
              color: isSelected ? Colors.white : iconColor,
            ),
            const SizedBox(width: 8),
            Text(
              '$label ($count)',
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                color: isSelected ? Colors.white : wm.textPrimary,
                letterSpacing: -0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _taskSectionHeader({
    required String sectionKey,
    required String title,
    required int count,
    required IconData icon,
    required Color iconColor,
    required bool isCollapsed,
  }) {
    final wm = context.wm;
    return BouncingInteractive(
      onTap: () {
        setState(() {
          if (isCollapsed) {
            _collapsedSections.remove(sectionKey);
          } else {
            _collapsedSections.add(sectionKey);
          }
        });
      },
      scaleFactor: 0.98,
      child: Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 10),
        child: Row(
          children: [
            Icon(icon, size: 20, color: iconColor),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '$title ($count)',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: wm.textPrimary,
                  letterSpacing: -0.2,
                ),
              ),
            ),
            const SizedBox(width: 8),
            AnimatedRotation(
              turns: isCollapsed ? 0.5 : 0.0,
              duration: motionDuration(context, 240),
              curve: Curves.easeOutCubic,
              child: Icon(
                CupertinoIcons.chevron_up,
                size: 19,
                color: wm.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildTaskSection({
    required String sectionKey,
    required String title,
    required List<Task> tasks,
    required IconData icon,
    required Color iconColor,
  }) {
    if (tasks.isEmpty) return const [];
    final isCollapsed = _collapsedSections.contains(sectionKey);

    return [
      SliverToBoxAdapter(
        child: _taskSectionHeader(
          sectionKey: sectionKey,
          title: title,
          count: tasks.length,
          icon: icon,
          iconColor: iconColor,
          isCollapsed: isCollapsed,
        ),
      ),
      if (!isCollapsed)
        SliverList.builder(
          itemCount: tasks.length,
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
        ),
    ];
  }

  void _showPriorityFilterSheet() {
    showWorkMindModalCard<void>(
      context,
      barrierLabel: 'Filter by Priority',
      builder: (ctx) => WorkMindModalCard(
        badgeLabel: 'FILTER TASKS',
        title: 'Filter by Priority',
        subtitle: 'Focus on tasks matching your selected priority level.',
        icon: CupertinoIcons.slider_horizontal_3,
        palette: WorkMindModalPalette.brand,
        maxWidth: 380,
        body: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _PriorityFilterOptionCard(
              icon: CupertinoIcons.sparkles,
              tint: brandPurple,
              label: 'All priorities',
              subtitle: 'Show every task regardless of priority',
              selected: _priority == 'all',
              onTap: () {
                setState(() => _priority = 'all');
                Navigator.pop(ctx);
              },
            ),
            const SizedBox(height: 8),
            _PriorityFilterOptionCard(
              icon: CupertinoIcons.flag_fill,
              tint: const Color(0xFFEF4444),
              label: 'High priority',
              subtitle: 'Urgent and time-critical tasks first',
              selected: _priority == 'high',
              onTap: () {
                setState(() => _priority = 'high');
                Navigator.pop(ctx);
              },
            ),
            const SizedBox(height: 8),
            _PriorityFilterOptionCard(
              icon: CupertinoIcons.flag_fill,
              tint: const Color(0xFFF59E0B),
              label: 'Medium priority',
              subtitle: 'Important regular work and study items',
              selected: _priority == 'medium',
              onTap: () {
                setState(() => _priority = 'medium');
                Navigator.pop(ctx);
              },
            ),
            const SizedBox(height: 8),
            _PriorityFilterOptionCard(
              icon: CupertinoIcons.flag,
              tint: const Color(0xFF10B981),
              label: 'Low priority',
              subtitle: 'Flexible tasks for spare momentum',
              selected: _priority == 'low',
              onTap: () {
                setState(() => _priority = 'low');
                Navigator.pop(ctx);
              },
            ),
          ],
        ),
        footer: WorkMindSecondaryButton(
          label: 'Close',
          onTap: () => Navigator.pop(ctx),
        ),
      ),
    );
  }

  List<Widget> _tasks() {
    final totalTasks = state.tasks.length;
    final doneTasksCount = state.tasks.where((t) => t.completed || t.status == 'completed').length;
    final inProgressTasksCount = state.tasks.where((t) => !t.completed && t.status == 'in_progress').length;
    final todoTasksCount = state.tasks.where((t) => !t.completed && t.status != 'in_progress').length;
    final percent = totalTasks == 0 ? 0 : ((doneTasksCount / totalTasks) * 100).round();

    bool matchesFilter(Task t) {
      if (_priority != 'all' && t.priority != _priority) return false;
      if (_query.isNotEmpty) {
        final searchBody =
            '${t.title} ${t.description} ${t.category} ${t.tags.join(' ')}'
                .toLowerCase();
        if (!searchBody.contains(_query)) return false;
      }
      return true;
    }

    final List<Task> sectionHigh;
    final List<Task> sectionInProgress;
    final List<Task> sectionTodo;
    final List<Task> sectionDone;

    if (_status == 'all') {
      sectionHigh = _sorted(state.tasks.where((t) => matchesFilter(t) && !t.completed && t.status != 'completed' && t.priority == 'high'));
      sectionInProgress = _sorted(state.tasks.where((t) => matchesFilter(t) && !t.completed && t.status == 'in_progress' && t.priority != 'high'));
      sectionTodo = _sorted(state.tasks.where((t) => matchesFilter(t) && !t.completed && t.status != 'in_progress' && t.priority != 'high'));
      sectionDone = _sorted(state.tasks.where((t) => matchesFilter(t) && (t.completed || t.status == 'completed')));
    } else if (_status == 'pending') {
      sectionHigh = _sorted(state.tasks.where((t) => matchesFilter(t) && !t.completed && t.status != 'in_progress' && t.priority == 'high'));
      sectionInProgress = [];
      sectionTodo = _sorted(state.tasks.where((t) => matchesFilter(t) && !t.completed && t.status != 'in_progress' && t.priority != 'high'));
      sectionDone = [];
    } else if (_status == 'in_progress') {
      sectionHigh = _sorted(state.tasks.where((t) => matchesFilter(t) && !t.completed && t.status == 'in_progress' && t.priority == 'high'));
      sectionInProgress = _sorted(state.tasks.where((t) => matchesFilter(t) && !t.completed && t.status == 'in_progress' && t.priority != 'high'));
      sectionTodo = [];
      sectionDone = [];
    } else if (_status == 'completed') {
      sectionHigh = [];
      sectionInProgress = [];
      sectionTodo = [];
      sectionDone = _sorted(state.tasks.where((t) => matchesFilter(t) && (t.completed || t.status == 'completed')));
    } else {
      sectionHigh = [];
      sectionInProgress = [];
      sectionTodo = [];
      sectionDone = [];
    }

    final hasAnyTasks = sectionHigh.isNotEmpty ||
        sectionInProgress.isNotEmpty ||
        sectionTodo.isNotEmpty ||
        sectionDone.isNotEmpty;

    return [
      SliverToBoxAdapter(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 6),
            // Clean iOS Tasks Header
            WorkspacePageHeader(
              eyebrow: wmText(
                state.isKhmer,
                'WORKSPACE · ALL TASKS',
                'កន្លែងធ្វើការ · កិច្ចការទាំងអស់',
              ),
              title: wmText(state.isKhmer, 'Tasks', 'កិច្ចការ'),
              subtitle: wmText(
                state.isKhmer,
                'Manage and track your tasks',
                'គ្រប់គ្រង និងតាមដានកិច្ចការរបស់អ្នក',
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  WorkspaceHeaderCircleButton(
                    icon: CupertinoIcons.sparkles,
                    semanticLabel: 'Open Nova AI',
                    onTap: () => showNovaAiSheet(
                      context,
                      state: state,
                      onOpenTask: _viewDetail,
                    ),
                  ),
                  const SizedBox(width: 8),
                  WorkspaceHeaderCircleButton(
                    icon: CupertinoIcons.search,
                    onTap: () {
                      _searchFocusNode.requestFocus();
                    },
                  ),
                  const SizedBox(width: 8),
                  WorkspaceHeaderCircleButton(
                    icon: CupertinoIcons.slider_horizontal_3,
                    onTap: _showPriorityFilterSheet,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Horizontal Filter Pills: All, Todo, In Progress, Done
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: [
                  _tasksFilterPill(
                    label: 'All',
                    count: totalTasks,
                    icon: CupertinoIcons.square_grid_2x2_fill,
                    iconColor: brandPurple,
                    isSelected: _status == 'all',
                    onTap: () => setState(() => _status = 'all'),
                  ),
                  const SizedBox(width: 8),
                  _tasksFilterPill(
                    label: 'Todo',
                    count: todoTasksCount,
                    icon: CupertinoIcons.circle,
                    iconColor: const Color(0xFF3864ED),
                    isSelected: _status == 'pending',
                    onTap: () => setState(() => _status = 'pending'),
                  ),
                  const SizedBox(width: 8),
                  _tasksFilterPill(
                    label: 'In Progress',
                    count: inProgressTasksCount,
                    icon: CupertinoIcons.play_circle,
                    iconColor: const Color(0xFFF59E0B),
                    isSelected: _status == 'in_progress',
                    onTap: () => setState(() => _status = 'in_progress'),
                  ),
                  const SizedBox(width: 8),
                  _tasksFilterPill(
                    label: 'Done',
                    count: doneTasksCount,
                    icon: CupertinoIcons.checkmark_circle,
                    iconColor: const Color(0xFF10B981),
                    isSelected: _status == 'completed',
                    onTap: () => setState(() => _status = 'completed'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Hero Card: Your Tasks (57% circular donut, count, and 3D clipboard)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF5345FF),
                    Color(0xFF6B5CFF),
                    Color(0xFF7E72FF),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: brandPurple.withValues(alpha: 0.35),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                children: [
                  _CircularProgressDonut(
                    progress: totalTasks == 0 ? 0.0 : doneTasksCount / totalTasks,
                    percentText: '$percent%',
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Your Tasks',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$doneTasksCount of $totalTasks tasks completed',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.88),
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const TaskClipboardGraphic(size: 78),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Search Bar TextField
            Builder(
              builder: (searchCtx) {
                final wm = searchCtx.wm;
                return Container(
                  decoration: wm.cardDecoration(radius: 16, borderWidth: 1.1),
                  child: TextField(
                    controller: _search,
                    focusNode: _searchFocusNode,
                    onChanged: _searchTasks,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: wm.textPrimary,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Search tasks...',
                      hintStyle: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: wm.textFaint,
                      ),
                      prefixIcon: Icon(
                        CupertinoIcons.search,
                        color: wm.textMuted,
                        size: 19,
                      ),
                      suffixIcon: _query.isNotEmpty
                          ? IconButton(
                              icon: Icon(
                                CupertinoIcons.xmark_circle_fill,
                                size: 17,
                                color: wm.textMuted,
                              ),
                              onPressed: () {
                                _search.clear();
                                _searchTasks('');
                              },
                            )
                          : null,
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                  ),
                );
              },
            ),

            if (_priority != 'all')
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Builder(
                  builder: (prioCtx) {
                    final wm = prioCtx.wm;
                    return Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: wm.brandSoftBg,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: wm.brandSoftBorder),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Priority: ${_priority[0].toUpperCase()}${_priority.substring(1)}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: wm.brandForeground,
                                ),
                              ),
                              const SizedBox(width: 4),
                              GestureDetector(
                                onTap: () => setState(() => _priority = 'all'),
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 14,
                                  color: wm.brandForeground,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
          ],
        ),
      ),

      if (state.busy)
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.only(top: 16),
            child: TaskLoadingPlaceholder(),
          ),
        )
      else if (!hasAnyTasks)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: 32),
            child: EmptyTasks(
              title: _query.isEmpty ? 'No tasks here yet' : 'No matching tasks',
              message: _query.isEmpty
                  ? 'Try a different filter or add your next task.'
                  : 'Try another title, category or tag.',
              onAdd: () => _edit(),
            ),
          ),
        )
      else ...[
        ..._buildTaskSection(
          sectionKey: 'high',
          title: 'High Priority',
          tasks: sectionHigh,
          icon: CupertinoIcons.flag_fill,
          iconColor: const Color(0xFFEF4444),
        ),
        ..._buildTaskSection(
          sectionKey: 'in_progress',
          title: 'In Progress',
          tasks: sectionInProgress,
          icon: CupertinoIcons.play_circle_fill,
          iconColor: const Color(0xFFF59E0B),
        ),
        ..._buildTaskSection(
          sectionKey: 'todo',
          title: 'Todo',
          tasks: sectionTodo,
          icon: CupertinoIcons.circle,
          iconColor: const Color(0xFF3864ED),
        ),
        ..._buildTaskSection(
          sectionKey: 'done',
          title: 'Done',
          tasks: sectionDone,
          icon: CupertinoIcons.checkmark_circle_fill,
          iconColor: const Color(0xFF10B981),
        ),
      ],
    ];
  }

  List<Widget> _calendar() {
    final first = DateTime(_month.year, _month.month, 1);
    final days = DateTime(_month.year, _month.month + 1, 0).day;
    final offset = first.weekday - 1;
    final datesWithTasks = state.tasks.map((task) => task.dueDate).toSet();
    final selected = _sorted(
      state.tasks.where((t) => t.dueDate == _selectedDay),
    );
    return [
      SliverToBoxAdapter(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 6),
            WorkspacePageHeader(
              eyebrow: wmText(
                state.isKhmer,
                'SCHEDULE & DEADLINES',
                'កាលវិភាគ និងថ្ងៃផុតកំណត់',
              ),
              title: wmText(state.isKhmer, 'Calendar', 'ប្រតិទិន'),
              subtitle: wmText(
                state.isKhmer,
                'Track your schedule & deadlines',
                'តាមដានកាលវិភាគ និងថ្ងៃផុតកំណត់របស់អ្នក',
              ),
              eyebrowColor: const Color(0xFF3864ED),
            ),
            const SizedBox(height: 16),
            Builder(
              builder: (calCtx) {
                final wm = calCtx.wm;
                return Container(
                  decoration: wm.cardDecoration(radius: 20, borderWidth: 1.1),
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              DateFormat('MMMM yyyy').format(_month),
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: wm.textPrimary,
                                letterSpacing: -0.3,
                              ),
                            ),
                          ),
                          // Quick "Today" jump button
                          TextButton.icon(
                            style: TextButton.styleFrom(
                              foregroundColor: wm.brandForeground,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              backgroundColor: wm.brandSoftBg,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            onPressed: () =>
                                _openCalendarForDate(DateTime.now()),
                            icon: const Icon(
                              CupertinoIcons.calendar_today,
                              size: 14,
                            ),
                            label: const Text(
                              'Today',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            decoration: BoxDecoration(
                              color: wm.bgMuted,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: wm.border),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Previous month',
                                  constraints: const BoxConstraints(
                                    minWidth: 36,
                                    minHeight: 36,
                                  ),
                                  padding: EdgeInsets.zero,
                                  onPressed: () => setState(
                                    () => _month = DateTime(
                                      _month.year,
                                      _month.month - 1,
                                    ),
                                  ),
                                  icon: Icon(
                                    CupertinoIcons.chevron_left,
                                    size: 18,
                                    color: wm.textPrimary,
                                  ),
                                ),
                                Container(
                                  width: 1,
                                  height: 18,
                                  color: wm.border,
                                ),
                                IconButton(
                                  tooltip: 'Next month',
                                  constraints: const BoxConstraints(
                                    minWidth: 36,
                                    minHeight: 36,
                                  ),
                                  padding: EdgeInsets.zero,
                                  onPressed: () => setState(
                                    () => _month = DateTime(
                                      _month.year,
                                      _month.month + 1,
                                    ),
                                  ),
                                  icon: Icon(
                                    CupertinoIcons.chevron_right,
                                    size: 18,
                                    color: wm.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          for (final day in ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
                            Expanded(
                              child: Center(
                                child: Text(
                                  day,
                                  style: TextStyle(
                                    color: wm.textMuted,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      AnimatedSize(
                        duration: motionDuration(context),
                        alignment: Alignment.topCenter,
                        child: MotionSwitcher(
                          child: GridView.builder(
                            key: ValueKey(_month),
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 7,
                                  mainAxisSpacing: 4,
                                  crossAxisSpacing: 2,
                                  childAspectRatio: .85,
                                ),
                            itemCount: ((days + offset + 6) ~/ 7) * 7,
                            itemBuilder: (context, index) {
                              final day = index - offset + 1;
                              if (day < 1 || day > days) {
                                return const SizedBox.shrink();
                              }
                              final date = DateTime(
                                first.year,
                                first.month,
                                day,
                              );
                              final active = date == _selectedDay;
                              final hasTasks = datesWithTasks.contains(date);
                              final isToday = date == dateOnly(DateTime.now());
                              return Semantics(
                                label: DateFormat('MMMM d, yyyy').format(date),
                                selected: active,
                                button: true,
                                child: InkWell(
                                  onTap: () =>
                                      setState(() => _selectedDay = date),
                                  borderRadius: BorderRadius.circular(12),
                                  child: AnimatedContainer(
                                    duration: motionDuration(context, 160),
                                    decoration: BoxDecoration(
                                      color: active
                                          ? wm.brand
                                          : isToday
                                              ? wm.brandSoftBg
                                              : null,
                                      borderRadius: BorderRadius.circular(12),
                                      border: isToday && !active
                                          ? Border.all(
                                              color: wm.brandSoftBorder,
                                            )
                                          : null,
                                    ),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          '$day',
                                          style: TextStyle(
                                            color: active
                                                ? Colors.white
                                                : isToday
                                                    ? wm.brandForeground
                                                    : wm.textPrimary,
                                            fontWeight: active || isToday
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Container(
                                          width: 4,
                                          height: 4,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: hasTasks
                                                ? active
                                                      ? Colors.white
                                                      : wm.brandForeground
                                                : Colors.transparent,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 24),
            Builder(
              builder: (dayHdrCtx) {
                final wm = dayHdrCtx.wm;
                return Row(
                  children: [
                    Expanded(
                      child: _section(
                        _selectedDay == dateOnly(DateTime.now())
                            ? 'Today • ${DateFormat('EEEE, MMM d').format(_selectedDay)}'
                            : _selectedDay ==
                                    dateOnly(
                                      DateTime.now().add(
                                        const Duration(days: 1),
                                      ),
                                    )
                                ? 'Tomorrow • ${DateFormat('EEEE, MMM d').format(_selectedDay)}'
                                : DateFormat(
                                    'EEEE, MMM d, yyyy',
                                  ).format(_selectedDay),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: selected.isNotEmpty
                            ? wm.brandSoftBg
                            : wm.bgMuted,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${selected.length} tasks',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: selected.isNotEmpty
                              ? wm.brandForeground
                              : wm.textMuted,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
      if (state.busy)
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.only(top: 18),
            child: TaskLoadingPlaceholder(),
          ),
        )
      else
        _cards(
          selected,
          emptyTitle: 'Your day is clear',
          emptyMessage: 'No tasks are due on this date.',
        ),
    ];
  }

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

class _PriorityFilterOptionCard extends StatelessWidget {
  const _PriorityFilterOptionCard({
    required this.icon,
    required this.tint,
    required this.label,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final Color tint;
  final String label;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    return BouncingInteractive(
      scaleFactor: 0.98,
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? wm.brandSoftBg : wm.bgSubtle,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? wm.brandSoftBorder : wm.border,
            width: selected ? 1.5 : 1.1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: tint.withValues(alpha: wm.isDark ? 0.20 : 0.12),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, size: 18, color: tint),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w700,
                      color: selected ? wm.brandForeground : wm.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: wm.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            if (selected)
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Icon(
                  CupertinoIcons.checkmark_alt_circle_fill,
                  size: 20,
                  color: wm.brandForeground,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CircularProgressDonut extends StatelessWidget {
  const _CircularProgressDonut({
    required this.progress,
    required this.percentText,
  });

  final double progress;
  final String percentText;

  @override
  Widget build(BuildContext context) {
    final disableMotion = MediaQuery.disableAnimationsOf(context);
    return SizedBox(
      width: 76,
      height: 76,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0.0, end: progress.clamp(0.0, 1.0)),
        duration: disableMotion ? Duration.zero : const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder: (context, value, _) {
          final animatedPercent = (value * 100).round();
          return Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: const Size(76, 76),
                painter: _DonutProgressPainter(
                  progress: value,
                  backgroundColor: Colors.white.withValues(alpha: 0.22),
                  progressColor: Colors.white,
                  strokeWidth: 8,
                ),
              ),
              Text(
                '$animatedPercent%',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _DonutProgressPainter extends CustomPainter {
  const _DonutProgressPainter({
    required this.progress,
    required this.backgroundColor,
    required this.progressColor,
    required this.strokeWidth,
  });

  final double progress;
  final Color backgroundColor;
  final Color progressColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    final bgPaint = Paint()
      ..color = backgroundColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    canvas.drawCircle(center, radius, bgPaint);

    if (progress > 0) {
      final fgPaint = Paint()
        ..color = progressColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;

      const startAngle = -math.pi / 2;
      final sweepAngle = 2 * math.pi * progress;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        false,
        fgPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DonutProgressPainter old) =>
      old.progress != progress ||
      old.backgroundColor != backgroundColor ||
      old.progressColor != progressColor ||
      old.strokeWidth != strokeWidth;
}

class _QuickDockChip extends StatelessWidget {
  const _QuickDockChip({
    required this.icon,
    required this.label,
    required this.fg,
    required this.bg,
    required this.border,
    required this.onTap,
    this.badge,
  });

  final IconData icon;
  final String label;
  final String? badge;
  final Color fg;
  final Color bg;
  final Color border;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: border, width: 1.0),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: fg),
              const SizedBox(width: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
              ),
              if (badge != null) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 1.5,
                  ),
                  decoration: BoxDecoration(
                    color: wm.bgElevated.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    badge!,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: fg,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

