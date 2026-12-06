part of 'home_shell.dart';

extension _HomeTaskList on _HomeShellState {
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
            Icon(icon, size: 17, color: isSelected ? Colors.white : iconColor),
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
        _updateView(() {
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
                  onStatusChange: (newStatus) => _updateTask(
                    () => state.updateTaskStatus(task, newStatus),
                  ),
                  onAddSubtask: (title) =>
                      _updateTask(() => state.addSubtask(task, title)),
                  onToggleSubPoint: (stepIdx, ptIdx) => _updateTask(
                    () => state.toggleSubPoint(task, stepIdx, ptIdx),
                  ),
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
                _updateView(() => _priority = 'all');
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
                _updateView(() => _priority = 'high');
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
                _updateView(() => _priority = 'medium');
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
                _updateView(() => _priority = 'low');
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
    final doneTasksCount = state.tasks
        .where((t) => t.completed || t.status == 'completed')
        .length;
    final inProgressTasksCount = state.tasks
        .where((t) => !t.completed && t.status == 'in_progress')
        .length;
    final todoTasksCount = state.tasks
        .where((t) => !t.completed && t.status != 'in_progress')
        .length;
    final percent = totalTasks == 0
        ? 0
        : ((doneTasksCount / totalTasks) * 100).round();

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
      sectionHigh = _sorted(
        state.tasks.where(
          (t) =>
              matchesFilter(t) &&
              !t.completed &&
              t.status != 'completed' &&
              t.priority == 'high',
        ),
      );
      sectionInProgress = _sorted(
        state.tasks.where(
          (t) =>
              matchesFilter(t) &&
              !t.completed &&
              t.status == 'in_progress' &&
              t.priority != 'high',
        ),
      );
      sectionTodo = _sorted(
        state.tasks.where(
          (t) =>
              matchesFilter(t) &&
              !t.completed &&
              t.status != 'in_progress' &&
              t.priority != 'high',
        ),
      );
      sectionDone = _sorted(
        state.tasks.where(
          (t) => matchesFilter(t) && (t.completed || t.status == 'completed'),
        ),
      );
    } else if (_status == 'pending') {
      sectionHigh = _sorted(
        state.tasks.where(
          (t) =>
              matchesFilter(t) &&
              !t.completed &&
              t.status != 'in_progress' &&
              t.priority == 'high',
        ),
      );
      sectionInProgress = [];
      sectionTodo = _sorted(
        state.tasks.where(
          (t) =>
              matchesFilter(t) &&
              !t.completed &&
              t.status != 'in_progress' &&
              t.priority != 'high',
        ),
      );
      sectionDone = [];
    } else if (_status == 'in_progress') {
      sectionHigh = _sorted(
        state.tasks.where(
          (t) =>
              matchesFilter(t) &&
              !t.completed &&
              t.status == 'in_progress' &&
              t.priority == 'high',
        ),
      );
      sectionInProgress = _sorted(
        state.tasks.where(
          (t) =>
              matchesFilter(t) &&
              !t.completed &&
              t.status == 'in_progress' &&
              t.priority != 'high',
        ),
      );
      sectionTodo = [];
      sectionDone = [];
    } else if (_status == 'completed') {
      sectionHigh = [];
      sectionInProgress = [];
      sectionTodo = [];
      sectionDone = _sorted(
        state.tasks.where(
          (t) => matchesFilter(t) && (t.completed || t.status == 'completed'),
        ),
      );
    } else {
      sectionHigh = [];
      sectionInProgress = [];
      sectionTodo = [];
      sectionDone = [];
    }

    final hasAnyTasks =
        sectionHigh.isNotEmpty ||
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
                    onTap: () => _updateView(() => _status = 'all'),
                  ),
                  const SizedBox(width: 8),
                  _tasksFilterPill(
                    label: 'Todo',
                    count: todoTasksCount,
                    icon: CupertinoIcons.circle,
                    iconColor: const Color(0xFF3864ED),
                    isSelected: _status == 'pending',
                    onTap: () => _updateView(() => _status = 'pending'),
                  ),
                  const SizedBox(width: 8),
                  _tasksFilterPill(
                    label: 'In Progress',
                    count: inProgressTasksCount,
                    icon: CupertinoIcons.play_circle,
                    iconColor: const Color(0xFFF59E0B),
                    isSelected: _status == 'in_progress',
                    onTap: () => _updateView(() => _status = 'in_progress'),
                  ),
                  const SizedBox(width: 8),
                  _tasksFilterPill(
                    label: 'Done',
                    count: doneTasksCount,
                    icon: CupertinoIcons.checkmark_circle,
                    iconColor: const Color(0xFF10B981),
                    isSelected: _status == 'completed',
                    onTap: () => _updateView(() => _status = 'completed'),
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
                    progress: totalTasks == 0
                        ? 0.0
                        : doneTasksCount / totalTasks,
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
                                onTap: () =>
                                    _updateView(() => _priority = 'all'),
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
}
