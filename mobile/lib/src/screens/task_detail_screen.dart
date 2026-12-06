import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../app.dart';
import '../models/task.dart';
import '../services/api_exception.dart';
import '../state/app_state.dart';
import '../utils/app_strings.dart';
import '../utils/task_helpers.dart';
import '../widgets/sweet_alert.dart';
import '../widgets/task_card.dart';
import '../widgets/task_status_widgets.dart';
import 'task_editor.dart';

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
    if (text.isEmpty || _addingQuickStep || widget.state.isTaskBusy(current.id)) {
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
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

  Future<void> _showPriorityPicker(Task current) async {
    if (widget.state.isTaskBusy(current.id)) return;
    final wm = context.wm;
    const options = [
      ('high', 'High Priority', 'Urgent deliverables and critical blockers'),
      ('medium', 'Medium Priority', 'Important planned progress for this cycle'),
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
      () => widget.state.saveTask(
        {...current.toPayload(), 'priority': chosen},
        id: current.id,
      ),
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
    return (
      primary: wm.violetFg,
      tintBg: wm.violetBg,
      border: wm.violetBorder,
    );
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
            backgroundColor: wm.bgElevated.withValues(alpha: isDark ? 0.94 : 0.96),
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

  Widget _buildHeroCard({
    required Task current,
    required bool busy,
    required bool isDone,
    required Color priorityFg,
    required Color priorityBg,
    required String catName,
    required double progress,
    required int progressPct,
    required ({Color primary, Color tintBg, Color border}) statusColors,
  }) => Builder(
    builder: (context) {
      final wm = context.wm;
      final isDark = context.isDark;
      final countdown = _countdownLabel(current);

      return Container(
        decoration: BoxDecoration(
          color: wm.bgElevated,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(
            color: statusColors.border.withValues(alpha: isDark ? 0.55 : 0.75),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: statusColors.primary.withValues(
                alpha: isDark ? 0.14 : 0.08,
              ),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
            ...wm.softShadow,
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(25),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Status-reactive top studio gradient banner
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      statusColors.tintBg.withValues(alpha: isDark ? 0.55 : 0.9),
                      wm.bgElevated,
                    ],
                  ),
                  border: Border(
                    bottom: BorderSide(color: wm.divider, width: 1),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 7,
                        runSpacing: 7,
                        children: [
                          // Interactive Priority Badge (tap to quick change)
                          InkWell(
                            onTap: busy ? null : () => _showPriorityPicker(current),
                            borderRadius: BorderRadius.circular(999),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5.5,
                              ),
                              decoration: BoxDecoration(
                                color: priorityBg,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: wm.priorityBorder(current.priority),
                                  width: 0.9,
                                ),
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
                                  const SizedBox(width: 3),
                                  Icon(
                                    CupertinoIcons.chevron_down,
                                    size: 10,
                                    color: priorityFg,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (catName.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5.5,
                              ),
                              decoration: BoxDecoration(
                                color: wm.categoryBg(catName),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    categoryIcon(catName),
                                    size: 12.5,
                                    color: wm.categoryFg(catName),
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
                                        color: wm.categoryFg(catName),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          if (current.isPinned)
                            _HeroBadgeChip(
                              icon: CupertinoIcons.pin_fill,
                              label: 'Pinned',
                              fg: wm.warningFg,
                              bg: wm.warningBg,
                              border: wm.warningBorder,
                            ),
                          if (current.overdue)
                            _HeroBadgeChip(
                              icon: CupertinoIcons.exclamationmark_triangle_fill,
                              label: 'Overdue',
                              fg: wm.dangerFg,
                              bg: wm.dangerBg,
                              border: wm.dangerBorder,
                            )
                          else if (countdown != null && !isDone)
                            _HeroBadgeChip(
                              icon: CupertinoIcons.clock,
                              label: countdown,
                              fg: wm.infoFg,
                              bg: wm.infoBg,
                              border: wm.infoBorder,
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    // Circular Progress Indicator Badge
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: wm.bgElevated,
                        shape: BoxShape.circle,
                        border: Border.all(color: wm.border),
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox(
                            width: 38,
                            height: 38,
                            child: CircularProgressIndicator(
                              value: progress.clamp(0.05, 1.0),
                              strokeWidth: 3.2,
                              backgroundColor: wm.bgMuted,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                isDone || progressPct == 100
                                    ? wm.successFg
                                    : statusColors.primary,
                              ),
                            ),
                          ),
                          isDone
                              ? Icon(
                                  CupertinoIcons.checkmark_alt,
                                  size: 16,
                                  color: wm.successFg,
                                )
                              : Text(
                                  '$progressPct%',
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w900,
                                    color: wm.textPrimary,
                                  ),
                                ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Main Title & Quick Focus Row
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SelectableText(
                      current.title,
                      style: TextStyle(
                        fontSize: 22.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.55,
                        height: 1.24,
                        decoration: isDone ? TextDecoration.lineThrough : null,
                        color: isDone ? wm.textFaint : wm.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (!isDone)
                          InkWell(
                            key: const ValueKey('task-detail-focus-button'),
                            onTap: busy ? null : () => _triggerFocus(current),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [Color(0xFF4F46E5), Color(0xFF7C3AED)],
                                ),
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF4F46E5).withValues(
                                      alpha: isDark ? 0.35 : 0.24,
                                    ),
                                    blurRadius: 10,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    CupertinoIcons.timer_fill,
                                    size: 13.5,
                                    color: Colors.white,
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      wmText(
                                        widget.state.isKhmer,
                                        'Start Focus',
                                        'ចាប់ផ្តើមផ្តោត',
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        if (current.subtasks.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: wm.bgSubtle,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: wm.border),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  CupertinoIcons.list_bullet_indent,
                                  size: 13,
                                  color: wm.brandForeground,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    '${current.completedSubtasks}/${current.subtasks.length} steps',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: wm.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'TASK STATUS',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.0,
                        color: wm.textMuted,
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
                            () => widget.state.updateTaskStatus(
                              current,
                              nextStatus,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );

  Widget _buildDescriptionCard(Task current, bool busy) {
    final wm = context.wm;
    final desc = current.description.trim();
    return Container(
      decoration: wm.cardDecoration(radius: 22, borderWidth: 1.1),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: wm.brandSoftBg,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: wm.brandSoftBorder, width: 0.8),
                ),
                child: Icon(
                  CupertinoIcons.doc_text_fill,
                  size: 15,
                  color: wm.brandForeground,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'DESCRIPTION',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                    color: wm.textMuted,
                  ),
                ),
              ),
              if (desc.isNotEmpty)
                IconButton(
                  tooltip: 'Copy description',
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: desc));
                    HapticFeedback.selectionClick();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        behavior: SnackBarBehavior.floating,
                        content: Text('Description copied to clipboard'),
                      ),
                    );
                  },
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    CupertinoIcons.doc_on_doc,
                    size: 16,
                    color: wm.textMuted,
                  ),
                )
              else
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
                  child: const Text(
                    'Add details',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (desc.isEmpty)
            InkWell(
              onTap: busy ? null : () => _openEdit(current),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: wm.bgSubtle,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: wm.border),
                ),
                child: Text(
                  'No description provided yet. Tap Edit Task to add goals, notes, or instructions.',
                  style: TextStyle(
                    fontSize: 13.5,
                    color: wm.textFaint,
                    height: 1.5,
                  ),
                ),
              ),
            )
          else
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: wm.bgSubtle,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: wm.border),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(13),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(width: 4, color: wm.brand),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(13, 12, 14, 12),
                          child: SelectableText(
                            desc,
                            style: TextStyle(
                              fontSize: 14.5,
                              color: wm.textSecondary,
                              height: 1.58,
                            ),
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
    );
  }

  Widget _buildChecklistCard({
    required Task current,
    required bool busy,
    required int completedSteps,
    required int totalSteps,
    required double progress,
    required int progressPct,
  }) => Builder(
    builder: (context) {
      final wm = context.wm;
      return Container(
        decoration: wm.cardDecoration(radius: 22, borderWidth: 1.1),
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: wm.successBg,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: wm.successBorder, width: 0.8),
                  ),
                  child: Icon(
                    CupertinoIcons.checkmark_square_fill,
                    size: 15,
                    color: wm.successFg,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'ACTION CHECKLIST',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.0,
                      color: wm.textMuted,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4.5,
                  ),
                  decoration: BoxDecoration(
                    color: progressPct == 100 && totalSteps > 0
                        ? wm.successBg
                        : wm.bgMuted,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: progressPct == 100 && totalSteps > 0
                          ? wm.successBorder
                          : wm.border,
                      width: 0.8,
                    ),
                  ),
                  child: Text(
                    totalSteps == 0
                        ? '0 steps'
                        : '$completedSteps / $totalSteps · $progressPct%',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: progressPct == 100 && totalSteps > 0
                          ? wm.successFg
                          : wm.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            if (totalSteps > 0) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 7,
                  backgroundColor: wm.bgMuted,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    progressPct == 100 ? const Color(0xFF10B981) : wm.brand,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TaskChecklistSection(
                subtasks: current.subtasks,
                initiallyExpanded: true,
                onToggleSubtask: (index) {
                  if (!busy) {
                    _runAction(
                      () => widget.state.toggleSubtask(current, index),
                    );
                  }
                },
                onAddSubtask: busy
                    ? null
                    : (title) => _runAction(
                        () => widget.state.addSubtask(current, title),
                      ),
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
              const SizedBox(height: 12),
              Text(
                'Break this goal into actionable steps below or let Nova AI plan it for you.',
                style: TextStyle(
                  fontSize: 13,
                  color: wm.textMuted,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 10),
              // Quick inline step composer so users don't leave Task Details
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _quickStepController,
                      enabled: !busy && !_addingQuickStep,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _submitQuickStep(current),
                      style: TextStyle(
                        fontSize: 13.5,
                        color: wm.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Add a checklist step...',
                        hintStyle: TextStyle(color: wm.textFaint, fontSize: 13),
                        filled: true,
                        fillColor: wm.bgSubtle,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(13),
                          borderSide: BorderSide(color: wm.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(13),
                          borderSide: BorderSide(color: wm.border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(13),
                          borderSide: BorderSide(color: wm.brand, width: 1.4),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: (busy || _addingQuickStep)
                        ? null
                        : () => _submitQuickStep(current),
                    style: FilledButton.styleFrom(
                      backgroundColor: wm.bgElevated,
                      foregroundColor: wm.brandForeground,
                      minimumSize: const Size(42, 42),
                      padding: EdgeInsets.zero,
                      elevation: 0,
                      side: BorderSide(color: wm.brandSoftBorder),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                    child: _addingQuickStep
                        ? SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: wm.brandForeground,
                            ),
                          )
                        : const Icon(CupertinoIcons.add, size: 18),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: (busy || _aiBreakingDown)
                        ? null
                        : () => _runAiBreakdown(current),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 38),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      backgroundColor: wm.brand,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: _aiBreakingDown
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(CupertinoIcons.sparkles, size: 15),
                    label: Text(
                      wmText(
                        widget.state.isKhmer,
                        'AI Breakdown',
                        'បំបែកជំហាន AI',
                      ),
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: busy ? null : () => _openEdit(current),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 38),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      side: BorderSide(color: wm.border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(CupertinoIcons.slider_horizontal_3, size: 14),
                    label: const Text(
                      'Full Editor',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      );
    },
  );

  Widget _buildScheduleMetadataCard(Task current) => Builder(
    builder: (context) {
      final wm = context.wm;
      final priorityFg = wm.priorityFg(current.priority);
      final priorityBg = wm.priorityBg(current.priority);
      final catName = current.category.trim().isEmpty
          ? 'Uncategorized'
          : current.category.trim();

      final tiles = [
        _BentoMetadataTile(
          icon: CupertinoIcons.flag_fill,
          iconColor: priorityFg,
          iconBg: priorityBg,
          label: 'Priority',
          value: _priorityLabel(current.priority),
          subtitle: 'Tap to change',
          onTap: () => _showPriorityPicker(current),
        ),
        _BentoMetadataTile(
          icon: categoryIcon(catName),
          iconColor: wm.categoryFg(catName),
          iconBg: wm.categoryBg(catName),
          label: 'Category',
          value: catName,
          subtitle: current.isPinned ? 'Pinned workspace' : 'Workspace group',
        ),
        _BentoMetadataTile(
          icon: CupertinoIcons.calendar,
          iconColor: current.overdue ? wm.dangerFg : wm.infoFg,
          iconBg: current.overdue ? wm.dangerBg : wm.infoBg,
          label: 'Due date',
          value: _formatShortDate(current.dueDate),
          subtitle: _dateSubtitle(current.dueDate, isEndDate: false),
          highlightValue: current.overdue,
        ),
        _BentoMetadataTile(
          icon: CupertinoIcons.clock_fill,
          iconColor: wm.violetFg,
          iconBg: wm.violetBg,
          label: 'End date',
          value: _formatShortDate(current.endDate),
          subtitle: _dateSubtitle(current.endDate, isEndDate: true),
        ),
      ];

      return Container(
        decoration: wm.cardDecoration(radius: 22, borderWidth: 1.1),
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: wm.infoBg,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: wm.infoBorder, width: 0.8),
                  ),
                  child: Icon(
                    CupertinoIcons.calendar_today,
                    size: 15,
                    color: wm.infoFg,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'SCHEDULE & METADATA',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.0,
                      color: wm.textMuted,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, constraints) {
                final textScale = MediaQuery.textScalerOf(context).scale(1);
                final useSingleCol =
                    constraints.maxWidth < 260 ||
                    (textScale > 1.25 && constraints.maxWidth < 310);

                if (useSingleCol) {
                  return Column(
                    children: [
                      for (var i = 0; i < tiles.length; i++) ...[
                        tiles[i],
                        if (i < tiles.length - 1) const SizedBox(height: 10),
                      ],
                    ],
                  );
                }

                return Column(
                  children: [
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: tiles[0]),
                          const SizedBox(width: 10),
                          Expanded(child: tiles[1]),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: tiles[2]),
                          const SizedBox(width: 10),
                          Expanded(child: tiles[3]),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
            if (current.tags.isNotEmpty) ...[
              const SizedBox(height: 16),
              Divider(height: 1, color: wm.divider),
              const SizedBox(height: 14),
              Text(
                'TAGS',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.0,
                  color: wm.textMuted,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final tag in current.tags)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: wm.brandSoftBg,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: wm.brandSoftBorder),
                      ),
                      child: Text(
                        '#${tag.trim()}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: wm.brandForeground,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      );
    },
  );

  Widget _buildBottomBar(Task current, bool busy, bool isDone) => Builder(
    builder: (context) {
      final wm = context.wm;
      final isDark = context.isDark;
      return ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            decoration: BoxDecoration(
              color: wm.bgElevated.withValues(alpha: isDark ? 0.88 : 0.92),
              border: Border(top: BorderSide(color: wm.border)),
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
                              backgroundColor: isDone
                                  ? Colors.transparent
                                  : wm.successBg.withValues(alpha: 0.45),
                              foregroundColor:
                                  isDone ? wm.textSecondary : wm.successFg,
                              side: BorderSide(
                                color:
                                    isDone ? wm.borderStrong : wm.successBorder,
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
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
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
                              backgroundColor: wm.brand,
                              foregroundColor: Colors.white,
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
          ),
        ),
      );
    },
  );
}

class _AppBarIconPill extends StatelessWidget {
  const _AppBarIconPill({
    super.key,
    required this.tooltip,
    required this.onPressed,
    required this.icon,
    required this.iconColor,
    required this.bgColor,
  });

  final String tooltip;
  final VoidCallback? onPressed;
  final IconData icon;
  final Color iconColor;
  final Color bgColor;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: bgColor,
        borderRadius: BorderRadius.circular(11),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(11),
          child: SizedBox(
            width: 36,
            height: 36,
            child: Icon(icon, size: 17, color: iconColor),
          ),
        ),
      ),
    );
  }
}

class _HeroBadgeChip extends StatelessWidget {
  const _HeroBadgeChip({
    required this.icon,
    required this.label,
    required this.fg,
    required this.bg,
    required this.border,
  });

  final IconData icon;
  final String label;
  final Color fg;
  final Color bg;
  final Color border;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9.5, vertical: 5.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border, width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: fg),
          const SizedBox(width: 4.5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BentoMetadataTile extends StatelessWidget {
  const _BentoMetadataTile({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.label,
    required this.value,
    required this.subtitle,
    this.highlightValue = false,
    this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String label;
  final String value;
  final String subtitle;
  final bool highlightValue;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    final content = Container(
      padding: const EdgeInsets.all(13),
      decoration: wm.subtleDecoration(radius: 16, borderWidth: 1.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 13.5, color: iconColor),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: wm.textMuted,
                  ),
                ),
              ),
              if (onTap != null)
                Icon(
                  CupertinoIcons.chevron_right,
                  size: 11,
                  color: wm.textFaint,
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.25,
              color: highlightValue ? wm.dangerFg : wm.textPrimary,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: wm.textFaint,
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: content,
      ),
    );
  }
}
