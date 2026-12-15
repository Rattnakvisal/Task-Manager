import 'dart:async';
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
import '../../widgets/workmind_dropdown.dart';
import 'task_editor.dart';

part 'task_detail_checklist.dart';
part 'task_detail_description.dart';
part 'task_detail_footer.dart';
part 'task_detail_hero.dart';
part 'task_detail_schedule.dart';
part 'task_detail_widgets.dart';

/// Studio Task Details view with interactive WorkMind dropdown pickers,
/// inline description/title/date/tag editing, checklist filtering, and live AppState sync.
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
  bool _editingDescription = false;
  bool _savingDescription = false;
  String _checklistFilter = 'all';

  final TextEditingController _quickStepController = TextEditingController();
  final TextEditingController _descController = TextEditingController();

  Task? get _liveTask =>
      widget.state.tasks.where((t) => t.id == widget.task.id).firstOrNull;

  @override
  void dispose() {
    _quickStepController.dispose();
    _descController.dispose();
    super.dispose();
  }

  void _updateDetail(VoidCallback fn) {
    if (mounted) setState(fn);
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

  Future<void> _saveDescriptionInline(Task current) async {
    if (_savingDescription || widget.state.isTaskBusy(current.id)) return;
    setState(() => _savingDescription = true);
    HapticFeedback.selectionClick();
    try {
      await widget.state.saveTask({
        ...current.toPayload(),
        'description': _descController.text.trim(),
      }, id: current.id);
      if (mounted) {
        setState(() => _editingDescription = false);
      }
    } catch (error) {
      if (mounted) {
        final message = error is ApiException
            ? error.message
            : 'Could not update description.';
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
    } finally {
      if (mounted) setState(() => _savingDescription = false);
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

  Future<void> _showPriorityPicker(
    BuildContext anchorContext,
    Task current,
  ) async {
    if (widget.state.isTaskBusy(current.id)) return;
    final wm = context.wm;
    final isKm = widget.state.isKhmer;

    final chosen = await showWorkMindDropdownSheet<String>(
      context,
      anchorContext: anchorContext,
      badgeLabel: 'PRIORITY LEVEL',
      title: wmText(isKm, 'Update Priority', 'កែប្រែកម្រិតអាទិភាព'),
      subtitle: wmText(
        isKm,
        'Choose urgency for this task.',
        'ជ្រើសរើសកម្រិតអាទិភាពសម្រាប់កិច្ចការនេះ។',
      ),
      icon: CupertinoIcons.flag_fill,
      selectedValue: current.priority,
      cancelLabel: wmText(isKm, 'Cancel', 'បោះបង់'),
      options: [
        WorkMindDropdownOption(
          value: 'high',
          label: 'High Priority',
          subtitle: 'Urgent deliverables and critical blockers',
          dotColor: const Color(0xFFEF4444),
          accentColor: wm.priorityFg('high'),
          bgColor: wm.priorityBg('high'),
        ),
        WorkMindDropdownOption(
          value: 'medium',
          label: 'Medium Priority',
          subtitle: 'Important planned progress for this cycle',
          dotColor: const Color(0xFFF59E0B),
          accentColor: wm.priorityFg('medium'),
          bgColor: wm.priorityBg('medium'),
        ),
        WorkMindDropdownOption(
          value: 'low',
          label: 'Low Priority',
          subtitle: 'Nice-to-have tasks when capacity opens',
          dotColor: const Color(0xFF10B981),
          accentColor: wm.priorityFg('low'),
          bgColor: wm.priorityBg('low'),
        ),
      ],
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

  Future<void> _showCategoryPicker(
    BuildContext anchorContext,
    Task current,
  ) async {
    if (widget.state.isTaskBusy(current.id)) return;
    final wm = context.wm;
    final isKm = widget.state.isKhmer;

    final presets = ['Work', 'Personal', 'Dev', 'Design', 'Urgent', 'Study', 'Finance'];
    if (current.category.trim().isNotEmpty &&
        !presets.contains(current.category.trim())) {
      presets.insert(0, current.category.trim());
    }

    final chosen = await showWorkMindDropdownSheet<String>(
      context,
      anchorContext: anchorContext,
      badgeLabel: 'CATEGORY',
      title: wmText(isKm, 'Choose Category', 'ជ្រើសរើសប្រភេទការងារ'),
      subtitle: wmText(
        isKm,
        'Group this task under a workspace category.',
        'រៀបចំកិច្ចការនេះតាមប្រភេទការងារ។',
      ),
      icon: CupertinoIcons.folder_fill,
      selectedValue: current.category.trim(),
      cancelLabel: wmText(isKm, 'Cancel', 'បោះបង់'),
      options: [
        WorkMindDropdownOption(
          value: '',
          label: wmText(isKm, 'Uncategorized', 'គ្មានប្រភេទ'),
          subtitle: 'No category assigned',
          icon: CupertinoIcons.minus_circle,
          accentColor: wm.textMuted,
          bgColor: wm.bgMuted,
        ),
        for (final cat in presets)
          WorkMindDropdownOption(
            value: cat,
            label: cat,
            icon: categoryIcon(cat),
            accentColor: wm.categoryFg(cat),
            bgColor: wm.categoryBg(cat),
          ),
      ],
    );

    if (chosen == null || chosen == current.category.trim() || !mounted) return;
    HapticFeedback.selectionClick();
    await _runAction(
      () => widget.state.saveTask({
        ...current.toPayload(),
        'category': chosen,
      }, id: current.id),
    );
  }

  Future<void> _pickInlineDate(Task current, {required bool isEndDate}) async {
    if (widget.state.isTaskBusy(current.id)) return;
    final initial = (isEndDate ? current.endDate : current.dueDate) ?? DateTime.now();
    var selected = initial;

    final result = await showWorkMindModalCard<({bool clear, DateTime? date})>(
      context,
      barrierLabel: isEndDate ? 'Pick End Date' : 'Pick Due Date',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => WorkMindModalCard(
          badgeLabel: 'SCHEDULE DATE',
          title: isEndDate ? 'Pick End Date' : 'Pick Due Date',
          subtitle: isEndDate
              ? 'Choose a target completion date.'
              : 'Choose when this task is due.',
          icon: CupertinoIcons.calendar,
          palette: WorkMindModalPalette.brand,
          maxWidth: 380,
          bodyPadding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
          body: Builder(
            builder: (innerCtx) {
              final wm = innerCtx.wm;
              return Theme(
                data: Theme.of(innerCtx).copyWith(
                  colorScheme: wm.isDark
                      ? ColorScheme.dark(
                          primary: wm.brandBright,
                          onPrimary: Colors.white,
                          surface: wm.bgElevated,
                          onSurface: wm.textPrimary,
                        )
                      : ColorScheme.light(
                          primary: wm.brand,
                          onPrimary: Colors.white,
                          surface: wm.bgElevated,
                          onSurface: wm.textPrimary,
                        ),
                ),
                child: CalendarDatePicker(
                  initialDate: selected,
                  firstDate: DateTime(1900),
                  lastDate: DateTime(2200),
                  onDateChanged: (picked) {
                    HapticFeedback.selectionClick();
                    setDialogState(() => selected = picked);
                  },
                ),
              );
            },
          ),
          footer: Row(
            children: [
              if ((isEndDate ? current.endDate : current.dueDate) != null) ...[
                Expanded(
                  child: WorkMindSecondaryButton(
                    label: 'Clear',
                    onTap: () => Navigator.pop(ctx, (clear: true, date: null)),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: WorkMindSecondaryButton(
                  label: 'Cancel',
                  onTap: () => Navigator.pop(ctx),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: WorkMindGradientButton(
                  label: 'Apply',
                  palette: WorkMindModalPalette.brand,
                  onTap: () => Navigator.pop(ctx, (clear: false, date: selected)),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (result == null || !mounted) return;
    final nextDue = isEndDate
        ? current.dueDate
        : (result.clear ? null : result.date);
    var nextEnd = isEndDate
        ? (result.clear ? null : result.date)
        : current.endDate;
    if (nextDue != null && nextEnd != null && nextEnd.isBefore(nextDue)) {
      if (isEndDate) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('End date must be on or after the due date.')),
        );
        return;
      }
      nextEnd = null;
    }

    await _runAction(
      () => widget.state.saveTask({
        ...current.toPayload(),
        'due_date': apiDate(nextDue),
        'end_date': apiDate(nextEnd),
      }, id: current.id),
    );
  }

  Future<void> _showRenameDialog(Task current) async {
    if (widget.state.isTaskBusy(current.id)) return;
    final ctrl = TextEditingController(text: current.title);
    final nextTitle = await showWorkMindModalCard<String>(
      context,
      barrierLabel: 'Rename Task',
      builder: (ctx) => WorkMindModalCard(
        badgeLabel: 'RENAME TASK',
        title: 'Edit Task Title',
        icon: CupertinoIcons.pencil,
        palette: WorkMindModalPalette.brand,
        maxWidth: 380,
        body: TextField(
          controller: ctrl,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            hintText: 'Enter task title...',
          ),
          onSubmitted: (v) {
            if (v.trim().isNotEmpty) Navigator.pop(ctx, v.trim());
          },
        ),
        footer: Row(
          children: [
            Expanded(
              child: WorkMindSecondaryButton(
                label: 'Cancel',
                onTap: () => Navigator.pop(ctx),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: WorkMindGradientButton(
                label: 'Save',
                palette: WorkMindModalPalette.brand,
                onTap: () {
                  final v = ctrl.text.trim();
                  if (v.isNotEmpty) Navigator.pop(ctx, v);
                },
              ),
            ),
          ],
        ),
      ),
    );
    ctrl.dispose();

    if (nextTitle == null || nextTitle == current.title || !mounted) return;
    await _runAction(
      () => widget.state.saveTask({
        ...current.toPayload(),
        'title': nextTitle,
      }, id: current.id),
    );
  }

  Future<void> _showAddTagDialog(Task current) async {
    if (widget.state.isTaskBusy(current.id)) return;
    final ctrl = TextEditingController();
    final newTag = await showWorkMindModalCard<String>(
      context,
      barrierLabel: 'Add Tag',
      builder: (ctx) => WorkMindModalCard(
        badgeLabel: 'TAGS',
        title: 'Add Tag',
        subtitle: 'Attach a label to organize this task.',
        icon: CupertinoIcons.tag_fill,
        palette: WorkMindModalPalette.brand,
        maxWidth: 360,
        body: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'e.g. api, urgent, design',
          ),
          onSubmitted: (v) {
            final clean = v.replaceAll('#', '').trim().toLowerCase();
            if (clean.isNotEmpty) Navigator.pop(ctx, clean);
          },
        ),
        footer: Row(
          children: [
            Expanded(
              child: WorkMindSecondaryButton(
                label: 'Cancel',
                onTap: () => Navigator.pop(ctx),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: WorkMindGradientButton(
                label: 'Add Tag',
                palette: WorkMindModalPalette.brand,
                onTap: () {
                  final clean = ctrl.text.replaceAll('#', '').trim().toLowerCase();
                  if (clean.isNotEmpty) Navigator.pop(ctx, clean);
                },
              ),
            ),
          ],
        ),
      ),
    );
    ctrl.dispose();

    if (newTag == null || newTag.isEmpty || !mounted) return;
    final tags = [...current.tags];
    if (tags.contains(newTag)) return;
    tags.add(newTag);
    await _runAction(
      () => widget.state.saveTask({
        ...current.toPayload(),
        'tags': tags,
      }, id: current.id),
    );
  }

  Future<void> _removeTag(Task current, String tag) async {
    if (widget.state.isTaskBusy(current.id)) return;
    HapticFeedback.selectionClick();
    final nextTags = current.tags.where((t) => t != tag).toList();
    await _runAction(
      () => widget.state.saveTask({
        ...current.toPayload(),
        'tags': nextTags,
      }, id: current.id),
    );
  }

  Future<void> _showMoreActionsSheet(
    BuildContext anchorContext,
    Task current,
  ) async {
    if (widget.state.isTaskBusy(current.id)) return;
    final wm = context.wm;
    final isKm = widget.state.isKhmer;

    final action = await showWorkMindDropdownSheet<String>(
      context,
      anchorContext: anchorContext,
      badgeLabel: 'TASK ACTIONS',
      title: current.title,
      subtitle: 'Quick shortcuts for this task',
      icon: CupertinoIcons.ellipsis_circle_fill,
      selectedValue: null,
      cancelLabel: wmText(isKm, 'Close', 'បិទ'),
      options: [
        if (!current.completed)
          WorkMindDropdownOption(
            value: 'focus',
            label: wmText(isKm, 'Start Focus', 'ចាប់ផ្តើមផ្តោត'),
            subtitle: 'Start a Pomodoro timer session',
            icon: CupertinoIcons.timer_fill,
            accentColor: wm.violetFg,
            bgColor: wm.violetBg,
          ),
        WorkMindDropdownOption(
          value: 'ai',
          label: wmText(isKm, 'AI Magic Breakdown', 'បំបែកជំហាន AI'),
          subtitle: 'Generate checklist steps with Nova AI',
          icon: CupertinoIcons.sparkles,
          accentColor: wm.brandForeground,
          bgColor: wm.brandSoftBg,
        ),
        WorkMindDropdownOption(
          value: 'rename',
          label: 'Rename Title',
          subtitle: 'Quickly edit the task title',
          icon: CupertinoIcons.textformat,
          accentColor: wm.infoFg,
          bgColor: wm.infoBg,
        ),
        WorkMindDropdownOption(
          value: 'copy',
          label: 'Copy Title',
          subtitle: 'Copy task title to clipboard',
          icon: CupertinoIcons.doc_on_doc,
          accentColor: wm.textSecondary,
          bgColor: wm.bgMuted,
        ),
        WorkMindDropdownOption(
          value: 'edit',
          label: 'Open Full Editor',
          subtitle: 'Edit all properties and milestones',
          icon: CupertinoIcons.pencil,
          accentColor: wm.infoFg,
          bgColor: wm.infoBg,
        ),
        WorkMindDropdownOption(
          value: 'delete',
          label: 'Delete Task',
          subtitle: 'Remove this task permanently',
          icon: CupertinoIcons.trash_fill,
          isDestructive: true,
        ),
      ],
    );

    if (!mounted || action == null) return;
    switch (action) {
      case 'focus':
        _triggerFocus(current);
      case 'ai':
        unawaited(_runAiBreakdown(current));
      case 'rename':
        unawaited(_showRenameDialog(current));
      case 'copy':
        await Clipboard.setData(ClipboardData(text: current.title));
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              behavior: SnackBarBehavior.floating,
              content: Text('Task title copied to clipboard'),
            ),
          );
        }
      case 'edit':
        _openEdit(current);
      case 'delete':
        unawaited(_confirmAndDelete(current));
    }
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
      return isEndDate ? 'Tap to set end date' : 'Tap to schedule';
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
              const SizedBox(width: 5),
              _AppBarIconPill(
                key: const ValueKey('task-detail-appbar-delete'),
                tooltip: 'Delete task',
                onPressed: busy ? null : () => _confirmAndDelete(current),
                icon: CupertinoIcons.trash,
                iconColor: wm.dangerFg,
                bgColor: wm.dangerBg,
              ),
              const SizedBox(width: 5),
              Builder(
                builder: (anchorCtx) => _AppBarIconPill(
                  key: const ValueKey('task-detail-appbar-more'),
                  tooltip: 'More actions',
                  onPressed: busy
                      ? null
                      : () => _showMoreActionsSheet(anchorCtx, current),
                  icon: Icons.more_horiz,
                  iconColor: wm.textSecondary,
                  bgColor: wm.bgSubtle,
                ),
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
