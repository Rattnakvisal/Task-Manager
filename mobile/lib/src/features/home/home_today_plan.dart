part of 'home_shell.dart';

extension _HomeTodayPlan on _HomeShellState {
  Widget _buildTodaysPlanCard(List<Task> tasks) {
    final wm = context.wm;
    final today = dateOnly(DateTime.now());
    final todayTasks = tasks.where((t) => t.dueDate == today).toList();
    final planTasks = todayTasks.isNotEmpty
        ? todayTasks.take(3).toList()
        : tasks.take(3).toList();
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
                                  color:
                                      task.completedSubtasks ==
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
                                      color:
                                          task.completedSubtasks ==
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
                                          color:
                                              task.completedSubtasks ==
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
      final end = DateFormat('h:mm a')
          .format(date.add(const Duration(hours: 1)));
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
}
