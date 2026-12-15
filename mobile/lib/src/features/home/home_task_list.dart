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

  String _taskLabel(String status) => switch (status) {
    'in_progress' => wmText(state.isKhmer, 'In progress', 'កំពុងធ្វើ'),
    'completed' => wmText(state.isKhmer, 'Done', 'បានបញ្ចប់'),
    _ => wmText(state.isKhmer, 'To do', 'ត្រូវធ្វើ'),
  };

  List<Task> _workspaceTasks() {
    final tasks = state.tasks.where((task) {
      if (_priority != 'all' && task.priority != _priority) return false;
      if (_taskCategory != null && task.category != _taskCategory) return false;
      if (_query.isEmpty) return true;
      return '${task.title} ${task.description} ${task.category} ${task.tags.join(' ')}'
          .toLowerCase()
          .contains(_query);
    }).toList();
    tasks.sort((a, b) {
      if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
      final compared = switch (_taskSort) {
        'title' => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        'priority' =>
          ['high', 'medium', 'low']
              .indexOf(a.priority)
              .compareTo(['high', 'medium', 'low'].indexOf(b.priority)),
        'newest' => b.id.compareTo(a.id),
        _ => (a.dueDate ?? DateTime(9999)).compareTo(
          b.dueDate ?? DateTime(9999),
        ),
      };
      return compared == 0 ? a.id.compareTo(b.id) : compared;
    });
    return tasks;
  }

  void _clearTaskFilters() {
    _searchDebounce?.cancel();
    _search.clear();
    _updateView(() {
      _query = '';
      _priority = 'all';
      _status = 'all';
      _taskCategory = null;
    });
  }

  Widget _workspaceCard(Task task) => TaskCard(
    key: ValueKey('workspace-task-${task.id}'),
    task: task,
    compact: true,
    isKhmer: state.isKhmer,
    busy: state.isTaskBusy(task.id),
    onTap: () => _viewDetail(task),
    onEdit: () => _edit(task),
    onToggle: () => _toggle(task),
    onDelete: () => _deleteTask(task),
    onStatusChange: (status) =>
        _updateTask(() => state.updateTaskStatus(task, status)),
    onToggleSubtask: (index) =>
        _updateTask(() => state.toggleSubtask(task, index)),
    onAddSubtask: (title) => _updateTask(() => state.addSubtask(task, title)),
    onToggleSubPoint: (step, point) =>
        _updateTask(() => state.toggleSubPoint(task, step, point)),
    onTogglePin: () => _updateTask(
      () => state.saveTask({
        ...task.toPayload(),
        'is_pinned': !task.isPinned,
      }, id: task.id),
    ),
    onStartFocus: () => _startFocusForTask(task),
  );

  Widget _workspaceGroupHeader(
    String status,
    int count, {
    bool collapsible = true,
  }) {
    final wm = context.wm;
    final style = TaskStatusStyle.themed(status, wm);
    final collapsed = _collapsedSections.contains(status);
    return Row(
      children: [
        Expanded(
          child: InkWell(
            onTap: collapsible
                ? () => _updateView(() {
                    collapsed
                        ? _collapsedSections.remove(status)
                        : _collapsedSections.add(status);
                  })
                : null,
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
              child: Row(
                children: [
                  if (collapsible) ...[
                    Icon(
                      collapsed ? Icons.chevron_right : Icons.expand_more,
                      size: 19,
                      color: wm.textMuted,
                    ),
                    const SizedBox(width: 4),
                  ],
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: style.bgColor,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: style.borderColor, width: 0.9),
                    ),
                    child: Icon(style.icon, size: 13.5, color: style.color),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      _taskLabel(status),
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: wm.textPrimary,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2.5,
                    ),
                    decoration: BoxDecoration(
                      color: style.bgColor,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$count',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: style.color,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: wmText(state.isKhmer, 'New task', 'កិច្ចការថ្មី'),
          onPressed: () => _newWorkspaceTask(status),
          icon: Icon(CupertinoIcons.add_circled_solid, size: 20, color: wm.brand),
        ),
      ],
    );
  }

  void _newWorkspaceTask([String? status]) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TaskEditor(
          state: state,
          initialStatus: status ?? (_status == 'all' ? 'pending' : _status),
          initialCategory: _taskCategory ?? '',
          initialPriority: _priority == 'all' ? 'medium' : _priority,
        ),
      ),
    );
  }

  List<Widget> _tasks() {
    final wm = context.wm;
    final isKm = state.isKhmer;
    final filtered = _workspaceTasks();
    final groups = {
      for (final status in ['pending', 'in_progress', 'completed'])
        status: filtered.where((task) => task.status == status).toList(),
    };
    final statuses = _status == 'all' ? groups.keys.toList() : [_status];
    final visibleCount = statuses.fold<int>(
      0,
      (total, status) => total + groups[status]!.length,
    );
    final hasFilters =
        _query.isNotEmpty ||
        _priority != 'all' ||
        _status != 'all' ||
        _taskCategory != null;
    final categories =
        state.tasks
            .map((t) => t.category)
            .where((c) => c.trim().isNotEmpty)
            .toSet()
            .toList()
          ..sort();
    if (_taskCategory != null && !categories.contains(_taskCategory)) {
      categories.add(_taskCategory!);
    }

    final totalAll = state.tasks.length;
    final done = state.tasks.where((t) => t.completed).length;
    final inProgressTotal =
        state.tasks.where((t) => t.status == 'in_progress').length;
    final overdueTotal = state.tasks.where((t) => t.overdue).length;
    final completionPct =
        totalAll == 0 ? 0 : (done / totalAll * 100).round();

    final categoryCounts = <String, int>{};
    for (final t in state.tasks) {
      if (t.category.trim().isNotEmpty) {
        categoryCounts[t.category] = (categoryCounts[t.category] ?? 0) + 1;
      }
    }

    final priorityOptions = [
      WorkMindDropdownOption<String>(
        value: 'all',
        label: wmText(isKm, 'All priorities', 'អាទិភាពទាំងអស់'),
        triggerLabel: wmText(isKm, 'Priority', 'អាទិភាព'),
        subtitle: wmText(
          isKm,
          'Show every task regardless of priority',
          'បង្ហាញកិច្ចការទាំងអស់',
        ),
        icon: CupertinoIcons.sparkles,
        accentColor: wm.brandForeground,
        bgColor: wm.brandSoftBg,
      ),
      WorkMindDropdownOption<String>(
        value: 'high',
        label: wmText(isKm, 'High priority', 'អាទិភាពខ្ពស់'),
        triggerLabel: wmText(isKm, 'High', 'ខ្ពស់'),
        subtitle: wmText(
          isKm,
          'Urgent and time-critical tasks first',
          'កិច្ចការបន្ទាន់ និងសំខាន់បំផុត',
        ),
        dotColor: const Color(0xFFEF4444),
        accentColor: wm.priorityFg('high'),
        bgColor: wm.priorityBg('high'),
      ),
      WorkMindDropdownOption<String>(
        value: 'medium',
        label: wmText(isKm, 'Medium priority', 'អាទិភាពមធ្យម'),
        triggerLabel: wmText(isKm, 'Medium', 'មធ្យម'),
        subtitle: wmText(
          isKm,
          'Important regular work and study items',
          'កិច្ចការទៀងទាត់ប្រចាំថ្ងៃ',
        ),
        dotColor: const Color(0xFFF59E0B),
        accentColor: wm.priorityFg('medium'),
        bgColor: wm.priorityBg('medium'),
      ),
      WorkMindDropdownOption<String>(
        value: 'low',
        label: wmText(isKm, 'Low priority', 'អាទិភាពទាប'),
        triggerLabel: wmText(isKm, 'Low', 'ទាប'),
        subtitle: wmText(
          isKm,
          'Flexible tasks for spare momentum',
          'កិច្ចការដែលអាចធ្វើនៅពេលទំនេរ',
        ),
        dotColor: const Color(0xFF10B981),
        accentColor: wm.priorityFg('low'),
        bgColor: wm.priorityBg('low'),
      ),
    ];

    final categoryOptions = [
      WorkMindDropdownOption<String>(
        value: '',
        label: wmText(isKm, 'All categories', 'គ្រប់ប្រភេទ'),
        subtitle: wmText(
          isKm,
          'Show tasks from every category',
          'បង្ហាញគ្រប់ប្រភេទការងារ',
        ),
        icon: CupertinoIcons.square_grid_2x2_fill,
        accentColor: wm.brandForeground,
        bgColor: wm.brandSoftBg,
        trailingText: '$totalAll',
      ),
      for (final category in categories)
        WorkMindDropdownOption<String>(
          value: category,
          label: category,
          icon: categoryIcon(category),
          accentColor: wm.categoryFg(category),
          bgColor: wm.categoryBg(category),
          trailingText: '${categoryCounts[category] ?? 0}',
        ),
    ];

    final sortOptions = [
      WorkMindDropdownOption<String>(
        value: 'due',
        label: wmText(isKm, 'Due date', 'ថ្ងៃកំណត់'),
        subtitle: wmText(
          isKm,
          'Earliest deadlines appear first',
          'កិច្ចការជិតដល់កំណត់នៅខាងលើ',
        ),
        icon: CupertinoIcons.calendar,
        accentColor: wm.infoFg,
        bgColor: wm.infoBg,
      ),
      WorkMindDropdownOption<String>(
        value: 'priority',
        label: wmText(isKm, 'Priority', 'អាទិភាព'),
        subtitle: wmText(
          isKm,
          'High priority items appear first',
          'កិច្ចការអាទិភាពខ្ពស់នៅមុន',
        ),
        icon: CupertinoIcons.flag_fill,
        accentColor: wm.dangerFg,
        bgColor: wm.dangerBg,
      ),
      WorkMindDropdownOption<String>(
        value: 'title',
        label: wmText(isKm, 'Name', 'ឈ្មោះ'),
        subtitle: wmText(
          isKm,
          'Alphabetical order (A–Z)',
          'តម្រៀបតាមលំដាប់អក្ខរក្រម A–Z',
        ),
        icon: CupertinoIcons.textformat_abc,
        accentColor: wm.violetFg,
        bgColor: wm.violetBg,
      ),
      WorkMindDropdownOption<String>(
        value: 'newest',
        label: wmText(isKm, 'Newest', 'ថ្មីបំផុត'),
        subtitle: wmText(
          isKm,
          'Recently created tasks first',
          'កិច្ចការដែលទើបបង្កើតថ្មីៗ',
        ),
        icon: CupertinoIcons.sparkles,
        accentColor: wm.successFg,
        bgColor: wm.successBg,
      ),
    ];

    return [
      SliverToBoxAdapter(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 6),
            WorkspacePageHeader(
              eyebrow: wmText(
                isKm,
                'WORKSPACE · ALL TASKS',
                'កន្លែងធ្វើការ · កិច្ចការទាំងអស់',
              ),
              title: wmText(isKm, 'Tasks', 'កិច្ចការ'),
              subtitle: wmText(
                isKm,
                'Plan, prioritize, and organize every next step.',
                'រៀបចំ កំណត់អាទិភាព និងតាមដានគ្រប់ជំហានការងារ។',
              ),
            ),
            const SizedBox(height: 14),

            // Studio Overview KPI Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    wm.brandSoftBg.withValues(alpha: wm.isDark ? 0.35 : 0.65),
                    wm.bgElevated,
                  ],
                ),
                border: Border.all(color: wm.border, width: 1.2),
                borderRadius: BorderRadius.circular(20),
                boxShadow: wm.softShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: wm.brandSoftBg,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: wm.brandSoftBorder),
                        ),
                        child: Icon(
                          CupertinoIcons.layers_alt_fill,
                          size: 17,
                          color: wm.brandForeground,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              wmText(isKm, 'Task workspace', 'កន្លែងរៀបចំកិច្ចការ'),
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                                color: wm.textPrimary,
                              ),
                            ),
                            Text(
                              wmText(
                                isKm,
                                '$done of $totalAll completed · $inProgressTotal active',
                                'បានបញ្ចប់ $done / $totalAll · កំពុងធ្វើ $inProgressTotal',
                              ),
                              style: TextStyle(
                                fontSize: 11.5,
                                color: wm.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: completionPct == 100 && totalAll > 0
                              ? wm.successBg
                              : wm.bgElevated,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: completionPct == 100 && totalAll > 0
                                ? wm.successBorder
                                : wm.border,
                          ),
                        ),
                        child: Text(
                          '$completionPct%',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: completionPct == 100 && totalAll > 0
                                ? wm.successFg
                                : wm.brandForeground,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: totalAll == 0 ? 0 : done / totalAll,
                      minHeight: 6,
                      backgroundColor: wm.bgMuted,
                      color: completionPct == 100 && totalAll > 0
                          ? const Color(0xFF10B981)
                          : wm.brand,
                    ),
                  ),
                  if (overdueTotal > 0) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: wm.dangerBg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: wm.dangerBorder, width: 0.9),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            CupertinoIcons.exclamationmark_triangle_fill,
                            size: 13,
                            color: wm.dangerFg,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              wmText(
                                isKm,
                                '$overdueTotal overdue',
                                'ហួសកំណត់ $overdueTotal',
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: wm.dangerFg,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),

            // View Switcher Segmented Control + New Task CTA
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: wm.bgMuted,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: wm.border),
                    ),
                    child: Row(
                      children: [
                        for (final view in [
                          (
                            'list',
                            Icons.list_alt_rounded,
                            wmText(isKm, 'List', 'បញ្ជី'),
                          ),
                          (
                            'board',
                            Icons.view_kanban_rounded,
                            wmText(isKm, 'Board', 'ក្ដារ'),
                          ),
                        ])
                          Expanded(
                            child: InkWell(
                              key: ValueKey('tasks-view-${view.$1}'),
                              borderRadius: BorderRadius.circular(10),
                              onTap: () {
                                HapticFeedback.selectionClick();
                                _updateView(() => _taskView = view.$1);
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8.5,
                                  horizontal: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: _taskView == view.$1
                                      ? wm.bgElevated
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(10),
                                  boxShadow: _taskView == view.$1
                                      ? wm.softShadow
                                      : null,
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      view.$2,
                                      size: 16,
                                      color: _taskView == view.$1
                                          ? wm.brandForeground
                                          : wm.textMuted,
                                    ),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        view.$3,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: _taskView == view.$1
                                              ? FontWeight.w800
                                              : FontWeight.w600,
                                          color: _taskView == view.$1
                                              ? wm.brandForeground
                                              : wm.textMuted,
                                        ),
                                      ),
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
                const SizedBox(width: 10),
                FilledButton.icon(
                  key: const ValueKey('tasks-new-task'),
                  onPressed: () => _newWorkspaceTask(),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 19),
                  label: Text(
                    wmText(isKm, 'New', 'បន្ថែម'),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Search Field
            TextField(
              controller: _search,
              focusNode: _searchFocusNode,
              onChanged: _searchTasks,
              decoration: InputDecoration(
                hintText: wmText(
                  isKm,
                  'Search tasks, notes or tags…',
                  'ស្វែងរកកិច្ចការ កំណត់ត្រា ឬស្លាក…',
                ),
                prefixIcon: Icon(
                  CupertinoIcons.search,
                  size: 19,
                  color: wm.textMuted,
                ),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: wmText(isKm, 'Clear search', 'លុបការស្វែងរក'),
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: () {
                          _search.clear();
                          _searchTasks('');
                        },
                      ),
                isDense: true,
                filled: true,
                fillColor: wm.bgElevated,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: wm.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: wm.border),
                ),
              ),
            ),
            const SizedBox(height: 10),

            // Status Filter Pills
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final status in ['all', ...groups.keys])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        key: ValueKey('tasks-filter-$status'),
                        label: Text(
                          '${status == 'all' ? wmText(isKm, 'All', 'ទាំងអស់') : _taskLabel(status)} ${status == 'all' ? filtered.length : groups[status]!.length}',
                        ),
                        labelStyle: TextStyle(
                          fontFamily: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.fontFamily,
                          fontSize: 12.5,
                          fontWeight: _status == status
                              ? FontWeight.w800
                              : FontWeight.w600,
                          color: _status == status
                              ? wm.brandForeground
                              : wm.textSecondary,
                        ),
                        selected: _status == status,
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          _updateView(() => _status = status);
                        },
                        showCheckmark: false,
                        selectedColor: wm.brandSoftBg,
                        backgroundColor: wm.bgElevated,
                        side: BorderSide(
                          color: _status == status
                              ? wm.brandSoftBorder
                              : wm.border,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // Beautiful Custom Dropdowns: Priority, Category, Sort & Reset
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                WorkMindDropdownButton<String>(
                  value: _priority,
                  options: priorityOptions,
                  tooltip: wmText(isKm, 'Filter by priority', 'តម្រងតាមអាទិភាព'),
                  sheetBadge: 'FILTER TASKS',
                  sheetTitle: wmText(
                    isKm,
                    'Filter by Priority',
                    'តម្រងតាមកម្រិតអាទិភាព',
                  ),
                  sheetSubtitle: wmText(
                    isKm,
                    'Focus on tasks matching your selected priority level.',
                    'ជ្រើសរើសកម្រិតអាទិភាពដែលអ្នកចង់បង្ហាញ។',
                  ),
                  sheetIcon: CupertinoIcons.slider_horizontal_3,
                  prefixLabel: _priority == 'all'
                      ? null
                      : wmText(isKm, 'Priority:', 'អាទិភាព៖'),
                  placeholder: wmText(isKm, 'Priority', 'អាទិភាព'),
                  leadingIcon: _priority == 'all'
                      ? CupertinoIcons.slider_horizontal_3
                      : null,
                  active: _priority != 'all',
                  compact: true,
                  onSelected: (value) => _updateView(() => _priority = value),
                ),
                WorkMindDropdownButton<String>(
                  value: _taskCategory ?? '',
                  options: categoryOptions,
                  tooltip: wmText(isKm, 'Filter by category', 'តម្រងតាមប្រភេទ'),
                  sheetBadge: 'CATEGORY FILTER',
                  sheetTitle: wmText(
                    isKm,
                    'Filter by Category',
                    'តម្រងតាមប្រភេទការងារ',
                  ),
                  sheetSubtitle: wmText(
                    isKm,
                    'Organize your workspace view by project or category.',
                    'ជ្រើសរើសប្រភេទការងារដើម្បីបង្ហាញកិច្ចការដែលត្រូវគ្នា។',
                  ),
                  sheetIcon: CupertinoIcons.folder_fill,
                  active: _taskCategory != null,
                  compact: true,
                  onSelected: (value) => _updateView(
                    () => _taskCategory = value.isEmpty ? null : value,
                  ),
                ),
                WorkMindDropdownButton<String>(
                  value: _taskSort,
                  options: sortOptions,
                  tooltip: wmText(isKm, 'Sort tasks', 'តម្រៀបកិច្ចការ'),
                  sheetBadge: 'SORT ORDER',
                  sheetTitle: wmText(isKm, 'Sort Tasks', 'តម្រៀបលំដាប់កិច្ចការ'),
                  sheetSubtitle: wmText(
                    isKm,
                    'Choose how tasks are ordered inside each list or column.',
                    'ជ្រើសរើសរបៀបតម្រៀបកិច្ចការក្នុងបញ្ជី និងក្ដារ។',
                  ),
                  sheetIcon: CupertinoIcons.arrow_up_arrow_down,
                  active: _taskSort != 'due',
                  compact: true,
                  onSelected: (value) => _updateView(() => _taskSort = value),
                ),
                if (hasFilters)
                  InkWell(
                    onTap: _clearTaskFilters,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7.5,
                      ),
                      decoration: BoxDecoration(
                        color: wm.dangerBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: wm.dangerBorder),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            CupertinoIcons.xmark,
                            size: 12,
                            color: wm.dangerFg,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            wmText(isKm, 'Reset', 'កំណត់ឡើងវិញ'),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: wm.dangerFg,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Divider(height: 1, color: wm.divider),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(
                wmText(
                  isKm,
                  '$visibleCount tasks · Grouped by status',
                  '$visibleCount កិច្ចការ · តាមស្ថានភាព',
                ),
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: wm.textMuted,
                ),
              ),
            ),
          ],
        ),
      ),
      if (state.busy && state.tasks.isEmpty)
        const SliverToBoxAdapter(child: TaskLoadingPlaceholder())
      else if (visibleCount == 0 && hasFilters)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 32),
            child: Column(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: wm.bgMuted,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Icon(Icons.search_off_rounded, size: 28, color: wm.textFaint),
                ),
                const SizedBox(height: 12),
                Text(
                  wmText(isKm, 'No matching tasks', 'រកមិនឃើញកិច្ចការ'),
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: wm.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                TextButton(
                  onPressed: _clearTaskFilters,
                  child: Text(wmText(isKm, 'Clear filters', 'លុបតម្រង')),
                ),
              ],
            ),
          ),
        )
      else if (_taskView == 'board')
        SliverToBoxAdapter(
          child: SizedBox(
            height: (MediaQuery.sizeOf(context).height * 0.62).clamp(
              320.0,
              620.0,
            ),
            child: ListView.separated(
              key: const PageStorageKey('tasks-board'),
              scrollDirection: Axis.horizontal,
              itemCount: statuses.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final status = statuses[index];
                final tasks = groups[status]!;
                final style = TaskStatusStyle.themed(status, wm);
                return Container(
                  width: (MediaQuery.sizeOf(context).width - 60).clamp(
                    250.0,
                    330.0,
                  ),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: wm.bgSubtle,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: wm.border, width: 1.1),
                  ),
                  child: Column(
                    children: [
                      Container(
                        height: 3,
                        margin: const EdgeInsets.only(bottom: 4),
                        decoration: BoxDecoration(
                          color: style.color,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      _workspaceGroupHeader(
                        status,
                        tasks.length,
                        collapsible: false,
                      ),
                      Expanded(
                        child: ListView.separated(
                          key: PageStorageKey('tasks-board-$status'),
                          itemCount: tasks.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 10),
                          itemBuilder: (_, index) =>
                              _workspaceCard(tasks[index]),
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextButton.icon(
                        onPressed: () => _newWorkspaceTask(status),
                        icon: const Icon(Icons.add_rounded, size: 17),
                        label: Text(wmText(isKm, 'New task', 'កិច្ចការថ្មី')),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        )
      else
        for (final status in statuses) ...[
          SliverToBoxAdapter(
            child: _workspaceGroupHeader(status, groups[status]!.length),
          ),
          if (!_collapsedSections.contains(status)) ...[
            SliverList.builder(
              itemCount: groups[status]!.length,
              itemBuilder: (_, index) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _workspaceCard(groups[status]![index]),
              ),
            ),
            SliverToBoxAdapter(
              child: Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: TextButton.icon(
                    onPressed: () => _newWorkspaceTask(status),
                    icon: const Icon(Icons.add_rounded, size: 16),
                    label: Text(wmText(isKm, 'New task', 'កិច្ចការថ្មី')),
                  ),
                ),
              ),
            ),
          ],
        ],
    ];
  }
}
