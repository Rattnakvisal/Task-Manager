import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../app.dart';
import '../models/task.dart';
import '../services/api_exception.dart';
import '../state/app_state.dart';
import '../utils/task_helpers.dart';
import '../widgets/sweet_alert.dart';
import '../widgets/task_card.dart';
import '../widgets/task_status_widgets.dart';
import 'task_editor.dart';

/// Read-focused task overview page separated from the TaskEditor form.
class TaskDetailScreen extends StatefulWidget {
  const TaskDetailScreen({
    super.key,
    required this.state,
    required this.task,
  });

  final AppState state;
  final Task task;

  @override
  State<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends State<TaskDetailScreen> {
  bool _deleting = false;

  Task? get _liveTask =>
      widget.state.tasks.where((t) => t.id == widget.task.id).firstOrNull;

  Future<void> _runAction(Future<void> Function() action) async {
    try {
      await action();
    } catch (error) {
      if (!mounted) return;
      final message = error is ApiException
          ? error.message
          : 'Could not update task. Please try again.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
  }

  void _openEdit(Task current) {
    if (widget.state.isTaskBusy(current.id)) return;
    HapticFeedback.selectionClick();
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => TaskEditor(state: widget.state, task: current),
      ),
    );
  }

  Future<void> _confirmAndDelete(Task current) async {
    if (_deleting || widget.state.isTaskBusy(current.id)) return;
    final confirmed = await showWorkMindConfirmDialog(
      context,
      badgeLabel: 'PLEASE CONFIRM',
      title: 'Delete Task?',
      message:
          'Delete "${current.title}" permanently? This cannot be undone.',
      icon: CupertinoIcons.trash_fill,
      palette: WorkMindModalPalette.danger,
      confirmText: 'Delete',
      cancelText: 'Cancel',
    );
    if (!confirmed || !mounted) return;

    setState(() => _deleting = true);
    try {
      await widget.state.deleteTask(current.id);
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (error) {
      if (!mounted) return;
      final message = error is ApiException
          ? error.message
          : 'Could not delete task. Please try again.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  String _formatDate(DateTime? date, {bool includeRelative = false}) {
    if (date == null) return 'Not set';
    final formatted = DateFormat('EEE, MMM d, yyyy').format(date);
    if (!includeRelative) return formatted;
    final today = dateOnly(DateTime.now());
    final d = dateOnly(date);
    if (d == today) return 'Today · $formatted';
    if (d == today.add(const Duration(days: 1))) return 'Tomorrow · $formatted';
    return formatted;
  }

  String _priorityLabel(String priority) => switch (priority) {
    'high' => 'High Priority',
    'medium' => 'Medium Priority',
    _ => 'Low Priority',
  };

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.state,
      builder: (context, _) {
        final current = _liveTask ?? widget.task;
        final busy = _deleting || widget.state.isTaskBusy(current.id);
        final isDone = current.completed;
        final totalSteps = current.subtasks.length;
        final completedSteps = current.completedSubtasks;
        final progress = totalSteps == 0
            ? (isDone ? 1.0 : 0.0)
            : completedSteps / totalSteps;
        final progressPct = (progress * 100).round();
        final priorityFg = priorityColor(current.priority);
        final priorityBg = priorityBgColor(current.priority);
        final catName = current.category.trim();

        return Scaffold(
          backgroundColor: surfaceBg,
          appBar: AppBar(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            titleSpacing: 0,
            leading: const BackButton(key: ValueKey('task-detail-back')),
            title: Row(
              children: [
                const Flexible(
                  child: Text(
                    'Task Details',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '#${current.id}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: current.isPinned ? 'Unpin task' : 'Pin to top',
                onPressed: busy
                    ? null
                    : () => _runAction(() async {
                        HapticFeedback.selectionClick();
                        await widget.state.saveTask({
                          ...current.toPayload(),
                          'is_pinned': !current.isPinned,
                        }, id: current.id);
                      }),
                icon: Icon(
                  current.isPinned
                      ? CupertinoIcons.pin_fill
                      : CupertinoIcons.pin,
                  size: 20,
                  color: current.isPinned
                      ? const Color(0xFFF59E0B)
                      : const Color(0xFF64748B),
                ),
              ),
              IconButton(
                tooltip: 'Edit task',
                key: const ValueKey('task-detail-appbar-edit'),
                onPressed: busy ? null : () => _openEdit(current),
                icon: const Icon(
                  CupertinoIcons.pencil_circle_fill,
                  size: 24,
                  color: brandPurple,
                ),
              ),
              IconButton(
                tooltip: 'Delete task',
                onPressed: busy ? null : () => _confirmAndDelete(current),
                icon: const Icon(
                  CupertinoIcons.trash,
                  size: 19,
                  color: Color(0xFFE11D48),
                ),
              ),
            ],
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildHeroCard(
                      current: current,
                      busy: busy,
                      isDone: isDone,
                      priorityFg: priorityFg,
                      priorityBg: priorityBg,
                      catName: catName,
                      progressPct: progressPct,
                    ),
                    const SizedBox(height: 14),
                    _buildDescriptionCard(current, busy),
                    const SizedBox(height: 14),
                    _buildChecklistCard(
                      current: current,
                      busy: busy,
                      completedSteps: completedSteps,
                      totalSteps: totalSteps,
                      progress: progress,
                      progressPct: progressPct,
                    ),
                    const SizedBox(height: 14),
                    _buildScheduleMetadataCard(current),
                  ],
                ),
              ),
            ),
          ),
          bottomNavigationBar: _buildBottomBar(current, busy, isDone),
        );
      },
    );
  }

  Widget _buildHeroCard({
    required Task current,
    required bool busy,
    required bool isDone,
    required Color priorityFg,
    required Color priorityBg,
    required String catName,
    required int progressPct,
  }) => Card(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: priorityBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: priorityFg,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        _priorityLabel(current.priority),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: priorityFg,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (catName.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: categoryBgColor(catName),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        categoryIcon(catName),
                        size: 13,
                        color: categoryColor(catName),
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          catName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: categoryColor(catName),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              if (current.isPinned)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        CupertinoIcons.pin_fill,
                        size: 12,
                        color: Color(0xFFD97706),
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Pinned',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFB45309),
                        ),
                      ),
                    ],
                  ),
                ),
              if (current.overdue)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFE4E6),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        CupertinoIcons.exclamationmark_triangle_fill,
                        size: 12,
                        color: Color(0xFFE11D48),
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Overdue',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFBE123C),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          SelectableText(
            current.title,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
              height: 1.25,
              decoration: isDone ? TextDecoration.lineThrough : null,
              color: isDone
                  ? const Color(0xFF94A3B8)
                  : const Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'TASK STATUS',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.0,
              color: Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 8),
          AbsorbPointer(
            absorbing: busy,
            child: Opacity(
              opacity: busy ? 0.65 : 1,
              child: AnimatedTaskStatusSelector(
                selectedStatus: current.status,
                onChanged: (nextStatus) => _runAction(
                  () => widget.state.updateTaskStatus(current, nextStatus),
                ),
              ),
            ),
          ),
          if (current.subtasks.isNotEmpty) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Progress · ${current.completedSubtasks}/${current.subtasks.length} steps',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF475569),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '$progressPct%',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: brandPurple,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    ),
  );

  Widget _buildDescriptionCard(Task current, bool busy) {
    final desc = current.description.trim();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  CupertinoIcons.doc_text_fill,
                  size: 16,
                  color: Color(0xFF4F46E5),
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'DESCRIPTION',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.0,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ),
                if (desc.isEmpty)
                  TextButton(
                    onPressed: busy ? null : () => _openEdit(current),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text('Add details'),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            if (desc.isEmpty)
              const Text(
                'No description provided yet. Tap Edit Task to add goals, notes, or instructions.',
                style: TextStyle(
                  fontSize: 13.5,
                  color: Color(0xFF94A3B8),
                  height: 1.5,
                ),
              )
            else
              SelectableText(
                desc,
                style: const TextStyle(
                  fontSize: 14.5,
                  color: Color(0xFF334155),
                  height: 1.55,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildChecklistCard({
    required Task current,
    required bool busy,
    required int completedSteps,
    required int totalSteps,
    required double progress,
    required int progressPct,
  }) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                CupertinoIcons.checkmark_square_fill,
                size: 16,
                color: Color(0xFF10B981),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'ACTION CHECKLIST',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                    color: Color(0xFF64748B),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: progressPct == 100 && totalSteps > 0
                      ? const Color(0xFFECFDF5)
                      : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  totalSteps == 0
                      ? '0 steps'
                      : '$completedSteps / $totalSteps · $progressPct%',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: progressPct == 100 && totalSteps > 0
                        ? const Color(0xFF059669)
                        : const Color(0xFF475569),
                  ),
                ),
              ),
            ],
          ),
          if (totalSteps > 0) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                backgroundColor: const Color(0xFFF1F5F9),
                valueColor: AlwaysStoppedAnimation<Color>(
                  progressPct == 100 ? const Color(0xFF10B981) : brandPurple,
                ),
              ),
            ),
            const SizedBox(height: 6),
            TaskChecklistSection(
              subtasks: current.subtasks,
              initiallyExpanded: true,
              onToggleSubtask: (index) {
                if (!busy) {
                  _runAction(() => widget.state.toggleSubtask(current, index));
                }
              },
              onAddSubtask: busy
                  ? null
                  : (title) =>
                      _runAction(() => widget.state.addSubtask(current, title)),
              onToggleSubPoint: busy
                  ? null
                  : (stepIndex, pointIndex) => _runAction(
                      () => widget.state.toggleSubPoint(
                        current,
                        stepIndex,
                        pointIndex,
                      ),
                    ),
            ),
          ] else ...[
            const SizedBox(height: 10),
            const Text(
              'No checklist steps yet. Add milestones to track step-by-step progress.',
              style: TextStyle(
                fontSize: 13,
                color: Color(0xFF94A3B8),
                height: 1.45,
              ),
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: busy ? null : () => _openEdit(current),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 38),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                ),
                icon: const Icon(CupertinoIcons.add, size: 15),
                label: const Text('Manage checklist in Edit'),
              ),
            ),
          ],
        ],
      ),
    ),
  );

  Widget _buildScheduleMetadataCard(Task current) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                CupertinoIcons.calendar_today,
                size: 16,
                color: Color(0xFF0EA5E9),
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'SCHEDULE & METADATA',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                    color: Color(0xFF64748B),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _MetadataRow(
            icon: CupertinoIcons.flag_fill,
            iconColor: priorityColor(current.priority),
            label: 'Priority',
            value: _priorityLabel(current.priority),
          ),
          const Divider(height: 18, color: Color(0xFFF1F5F9)),
          _MetadataRow(
            icon: CupertinoIcons.folder_fill,
            iconColor: const Color(0xFF6366F1),
            label: 'Category',
            value: current.category.trim().isEmpty
                ? 'Uncategorized'
                : current.category.trim(),
          ),
          const Divider(height: 18, color: Color(0xFFF1F5F9)),
          _MetadataRow(
            icon: CupertinoIcons.calendar,
            iconColor: current.overdue
                ? const Color(0xFFE11D48)
                : const Color(0xFF0EA5E9),
            label: 'Due date',
            value: _formatDate(current.dueDate, includeRelative: true),
            highlightValue: current.overdue,
          ),
          const Divider(height: 18, color: Color(0xFFF1F5F9)),
          _MetadataRow(
            icon: CupertinoIcons.clock_fill,
            iconColor: const Color(0xFF8B5CF6),
            label: 'End date',
            value: _formatDate(current.endDate, includeRelative: true),
          ),
          if (current.tags.isNotEmpty) ...[
            const Divider(height: 18, color: Color(0xFFF1F5F9)),
            const Text(
              'Tags',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final tag in current.tags)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEEF2FF),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: const Color(0xFFC7D2FE)),
                    ),
                    child: Text(
                      '#${tag.trim()}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF4338CA),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    ),
  );

  Widget _buildBottomBar(Task current, bool busy, bool isDone) => Container(
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
    ),
    child: SafeArea(
      top: false,
      child: Center(
        heightFactor: 1.0,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: busy
                        ? null
                        : () => _runAction(
                            () => widget.state.toggleTask(current),
                          ),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      foregroundColor: isDone
                          ? const Color(0xFF475569)
                          : const Color(0xFF059669),
                      side: BorderSide(
                        color: isDone
                            ? const Color(0xFFCBD5E1)
                            : const Color(0xFFA7F3D0),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: Icon(
                      isDone
                          ? CupertinoIcons.arrow_counterclockwise
                          : CupertinoIcons.checkmark_circle_fill,
                      size: 18,
                    ),
                    label: Text(
                      isDone ? 'Reopen' : 'Mark Done',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    key: const ValueKey('task-detail-edit-button'),
                    onPressed: busy ? null : () => _openEdit(current),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(CupertinoIcons.pencil, size: 18),
                    label: const Text(
                      'Edit Task',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _MetadataRow extends StatelessWidget {
  const _MetadataRow({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    this.highlightValue = false,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final bool highlightValue;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 15, color: iconColor),
      const SizedBox(width: 10),
      SizedBox(
        width: 82,
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: Color(0xFF64748B),
          ),
        ),
      ),
      Expanded(
        child: Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: highlightValue
                ? const Color(0xFFE11D48)
                : const Color(0xFF0F172A),
          ),
        ),
      ),
    ],
  );
}
