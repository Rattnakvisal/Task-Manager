import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../app.dart';
import '../../models/task.dart';
import '../../services/api_exception.dart';
import '../../state/app_state.dart';
import '../../utils/app_strings.dart';
import '../../utils/task_helpers.dart';
import '../../widgets/sweet_alert.dart';
import '../../widgets/task_card.dart';
import '../../widgets/task_status_widgets.dart';
import 'task_editor.dart';

part 'task_detail_checklist.dart';
part 'task_detail_description.dart';
part 'task_detail_footer.dart';
part 'task_detail_hero.dart';
part 'task_detail_schedule.dart';
part 'task_detail_widgets.dart';

/// Read-focused editorial studio Task Details view with quick focus,
/// inline checklist creation, bento schedule cards, and live AppState sync.
class TaskDetailScreen extends StatefulWidget {
  const TaskDetailScreen({
    super.key,
    required this.state,
    required this.task,
    this.onStartFocus,
  });

  final AppState state;
  final Task task;
  final VoidCallback? onStartFocus;

  @override
  State<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends State<TaskDetailScreen> {
  bool _deleting = false;
  bool _aiBreakingDown = false;
  bool _addingQuickStep = false;
  final TextEditingController _quickStepController = TextEditingController();

  Task? get _liveTask =>
      widget.state.tasks.where((t) => t.id == widget.task.id).firstOrNull;

  @override
  void dispose() {
    _quickStepController.dispose();
    super.dispose();
  }

  Future<void> _runAction(Future<void> Function() action) async {
    try {
      await action();
    } catch (error) {
      if (!mounted) return;
      final message = error is ApiException
          ? error.message
          : 'Could not update task. Please try again.';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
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

  void _triggerFocus(Task current) {
    if (widget.state.isTaskBusy(current.id)) return;
    HapticFeedback.mediumImpact();
    widget.state.focus.selectTask(current.id);
    if (widget.onStartFocus != null) {
      widget.onStartFocus!();
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text(
          wmText(
            widget.state.isKhmer,
            'Selected "${current.title}" for your next Focus session.',
            'បានជ្រើស "${current.title}" សម្រាប់ Focus session!',
          ),
        ),
      ),
    );
  }

  Future<void> _submitQuickStep(Task current) async {
    final text = _quickStepController.text.trim();
    if (text.isEmpty ||
        _addingQuickStep ||
        widget.state.isTaskBusy(current.id)) {
      return;
    }
    setState(() => _addingQuickStep = true);
    HapticFeedback.selectionClick();
    try {
      await widget.state.addSubtask(current, text);
      if (mounted) _quickStepController.clear();
    } catch (error) {
      if (mounted) {
        final message = error is ApiException
            ? error.message
            : 'Could not add checklist step.';
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
    } finally {
      if (mounted) setState(() => _addingQuickStep = false);
    }
  }

  Future<void> _runAiBreakdown(Task current) async {
    if (_aiBreakingDown || widget.state.isTaskBusy(current.id)) return;
    setState(() => _aiBreakingDown = true);
    HapticFeedback.mediumImpact();
    try {
      await widget.state.aiBreakdownExistingTask(current.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text(
              wmText(
                widget.state.isKhmer,
                'AI checklist steps generated!',
                'បានបង្កើតកិច្ចការរងដោយជោគជ័យ!',
              ),
            ),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        final message = error is ApiException
            ? error.message
            : 'Could not generate AI checklist right now.';
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
    } finally {
      if (mounted) setState(() => _aiBreakingDown = false);
    }
  }

  Future<void> _confirmAndDelete(Task current) async {
    if (_deleting || widget.state.isTaskBusy(current.id)) return;
    final confirmed = await showWorkMindConfirmDialog(
      context,
      badgeLabel: 'PLEASE CONFIRM',
      title: 'Delete Task?',
      message: 'Delete "${current.title}" permanently? This cannot be undone.',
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
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  Future<void> _showPriorityPicker(Task current) async {
    if (widget.state.isTaskBusy(current.id)) return;
    final wm = context.wm;
    const options = [
      ('high', 'High Priority', 'Urgent deliverables and critical blockers'),
      (
        'medium',
        'Medium Priority',
        'Important planned progress for this cycle',
      ),
      ('low', 'Low Priority', 'Nice-to-have tasks when capacity opens'),
    ];
    final chosen = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: wm.bgElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        final sheetWm = sheetContext.wm;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: sheetWm.borderStrong,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Quick Priority Update',
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: sheetWm.textPrimary,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 12),
                for (final (key, label, hint) in options) ...[
                  InkWell(
                    onTap: () => Navigator.of(sheetContext).pop(key),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: current.priority == key
                            ? sheetWm.priorityBg(key)
                            : sheetWm.bgSubtle,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: current.priority == key
                              ? sheetWm.priorityBorder(key)
                              : sheetWm.border,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: sheetWm.priorityFg(key),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  label,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                    color: sheetWm.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  hint,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: sheetWm.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (current.priority == key)
                            Icon(
                              CupertinoIcons.checkmark_alt_circle_fill,
                              size: 20,
                              color: sheetWm.priorityFg(key),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            ),
          ),
        );
      },
    );

    if (chosen == null || chosen == current.priority || !mounted) return;
    HapticFeedback.selectionClick();
    await _runAction(
      () => widget.state.saveTask({
        ...current.toPayload(),
        'priority': chosen,
      }, id: current.id),
    );
  }

  String _formatShortDate(DateTime? date) {
    if (date == null) return 'Not set';
    final today = dateOnly(DateTime.now());
    final d = dateOnly(date);
    if (d == today) return 'Today';
    if (d == today.add(const Duration(days: 1))) return 'Tomorrow';
    if (d == today.subtract(const Duration(days: 1))) return 'Yesterday';
    return DateFormat('EEE, MMM d').format(date);
  }

  String _dateSubtitle(DateTime? date, {required bool isEndDate}) {
    if (date == null) {
      return isEndDate ? 'No end target' : 'Tap Edit to schedule';
    }
    final full = DateFormat('MMM d, yyyy').format(date);
    final today = dateOnly(DateTime.now());
    final diff = dateOnly(date).difference(today).inDays;
    if (diff == 0) return '$full · Today';
    if (diff == 1) return '$full · 1 day left';
    if (diff > 1) return '$full · $diff days left';
    final ago = diff.abs();
    return '$full · $ago ${ago == 1 ? "day" : "days"} ago';
  }

  String? _countdownLabel(Task task) {
    if (task.completed) return 'Completed';
    if (task.dueDate == null) return null;
    final today = dateOnly(DateTime.now());
    final diff = dateOnly(task.dueDate!).difference(today).inDays;
    if (diff == 0) return 'Due Today';
    if (diff == 1) return 'Due Tomorrow';
    if (diff > 1 && diff <= 14) return '$diff days left';
    if (diff < 0) return '${diff.abs()}d overdue';
    return DateFormat('MMM d').format(task.dueDate!);
  }

  String _priorityLabel(String priority) => switch (priority) {
    'high' => 'High Priority',
    'medium' => 'Medium Priority',
    _ => 'Low Priority',
  };

  ({Color primary, Color tintBg, Color border}) _statusPalette(
    WorkMindColors wm,
    Task current,
  ) {
    if (current.completed) {
      return (
        primary: wm.successFg,
        tintBg: wm.successBg,
        border: wm.successBorder,
      );
    }
    if (current.overdue) {
      return (
        primary: wm.dangerFg,
        tintBg: wm.dangerBg,
        border: wm.dangerBorder,
      );
    }
    if (current.status == 'in_progress') {
      return (
        primary: wm.brandForeground,
        tintBg: wm.brandSoftBg,
        border: wm.brandSoftBorder,
      );
    }
    return (primary: wm.violetFg, tintBg: wm.violetBg, border: wm.violetBorder);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.state,
      builder: (context, _) {
        final wm = context.wm;
        final isDark = context.isDark;
        final current = _liveTask ?? widget.task;
        final busy = _deleting || widget.state.isTaskBusy(current.id);
        final isDone = current.completed;
        final totalSteps = current.subtasks.length;
        final completedSteps = current.completedSubtasks;
        final progress = totalSteps == 0
            ? (isDone ? 1.0 : 0.0)
            : completedSteps / totalSteps;
        final progressPct = (progress * 100).round();
        final priorityFg = wm.priorityFg(current.priority);
        final priorityBg = wm.priorityBg(current.priority);
        final catName = current.category.trim();
        final statusColors = _statusPalette(wm, current);

        return Scaffold(
          backgroundColor: wm.bgPrimary,
          extendBody: true,
          appBar: AppBar(
            backgroundColor: wm.bgElevated.withValues(
              alpha: isDark ? 0.94 : 0.96,
            ),
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            titleSpacing: 0,
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Divider(height: 1, thickness: 1, color: wm.border),
            ),
            leading: const BackButton(key: ValueKey('task-detail-back')),
            title: Row(
              children: [
                Flexible(
                  child: Text(
                    'Task Details',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.35,
                      color: wm.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3.5,
                  ),
                  decoration: BoxDecoration(
                    color: statusColors.tintBg,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(
                      color: statusColors.border.withValues(alpha: 0.7),
                      width: 0.8,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: statusColors.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '#${current.id}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: statusColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              _AppBarIconPill(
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
                icon: current.isPinned
                    ? CupertinoIcons.pin_fill
                    : CupertinoIcons.pin,
                iconColor: current.isPinned ? wm.warningFg : wm.textSecondary,
                bgColor: current.isPinned ? wm.warningBg : wm.bgSubtle,
              ),
              const SizedBox(width: 6),
              _AppBarIconPill(
                key: const ValueKey('task-detail-appbar-edit'),
                tooltip: 'Edit task',
                onPressed: busy ? null : () => _openEdit(current),
                icon: CupertinoIcons.pencil,
                iconColor: wm.brandForeground,
                bgColor: wm.brandSoftBg,
              ),
              const SizedBox(width: 6),
              _AppBarIconPill(
                tooltip: 'Delete task',
                onPressed: busy ? null : () => _confirmAndDelete(current),
                icon: CupertinoIcons.trash,
                iconColor: wm.dangerFg,
                bgColor: wm.dangerBg,
              ),
              const SizedBox(width: 10),
            ],
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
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
                      progress: progress,
                      progressPct: progressPct,
                      statusColors: statusColors,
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
}
