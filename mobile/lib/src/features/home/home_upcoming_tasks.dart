part of 'home_shell.dart';

extension _HomeUpcomingTasks on _HomeShellState {
  Widget _buildUpcomingTasksCard(List<Task> tasks) {
    final wm = context.wm;
    final now = DateTime.now();
    final today = dateOnly(now);
    final tomorrow = today.add(const Duration(days: 1));

    // Sort strictly future upcoming tasks chronologically
    final futureTasks =
        tasks
            .where(
              (t) =>
                  !t.completed &&
                  t.dueDate != null &&
                  t.dueDate!.isAfter(today),
            )
            .toList()
          ..sort((a, b) => a.dueDate!.compareTo(b.dueDate!));

    // Fallbacks if fewer than 3 future tasks: pending due today or unscheduled
    final remainingCapacity = 3 - futureTasks.length;
    final List<Task> upcoming = [...futureTasks];
    if (remainingCapacity > 0) {
      final additional = tasks
          .where(
            (t) =>
                !t.completed &&
                !upcoming.any((u) => u.id == t.id) &&
                (t.dueDate == null || t.dueDate == today),
          )
          .take(remainingCapacity)
          .toList();
      upcoming.addAll(additional);
    }

    final firstDate = futureTasks.isNotEmpty
        ? futureTasks.first.dueDate
        : tomorrow;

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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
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
                      style: TextStyle(fontSize: 12, color: wm.textMuted),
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
                          label: const Text(
                            'Add Task',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: wm.brand,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => _openCalendarForDate(today),
                          icon: const Icon(CupertinoIcons.calendar, size: 15),
                          label: const Text(
                            'Open Calendar',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: wm.brandForeground,
                            side: BorderSide(color: wm.brandSoftBorder),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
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
    final catName = task.category.trim().isNotEmpty
        ? task.category.trim()
        : 'Work';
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
                                color:
                                    task.completedSubtasks ==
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
                            horizontal: 6,
                            vertical: 3,
                          ),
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

  ({
    String header,
    String day,
    String label,
    Color accentColor,
    bool isTomorrow,
  })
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
}
