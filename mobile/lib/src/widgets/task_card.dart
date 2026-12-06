import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../app.dart';
import '../models/task.dart';
import '../utils/task_helpers.dart';
import 'motion.dart';
import 'sweet_alert.dart';
import 'task_status_widgets.dart';

Color priorityColor(String value) => switch (value) {
  'high' => const Color(0xFFEF4444),
  'medium' => const Color(0xFFD97706),
  _ => const Color(0xFF10B981),
};

Color priorityBgColor(String value) => switch (value) {
  'high' => const Color(0xFFFEE2E2),
  'medium' => const Color(0xFFFEF3C7),
  _ => const Color(0xFFD1FAE5),
};

Color categoryColor(String category) {
  final c = category.toLowerCase();
  if (c.contains('ui') || c.contains('ux') || c.contains('design')) {
    return const Color(0xFF7C3AED);
  } else if (c.contains('dev') ||
      c.contains('code') ||
      c.contains('feature') ||
      c.contains('tech')) {
    return const Color(0xFF2563EB);
  } else if (c.contains('doc') || c.contains('write')) {
    return const Color(0xFFD97706);
  } else if (c.contains('plan') || c.contains('strategy')) {
    return const Color(0xFF059669);
  }
  return const Color(0xFF64748B);
}

Color categoryBgColor(String category) {
  final c = category.toLowerCase();
  if (c.contains('ui') || c.contains('ux') || c.contains('design')) {
    return const Color(0xFFF5F3FF);
  } else if (c.contains('dev') ||
      c.contains('code') ||
      c.contains('feature') ||
      c.contains('tech')) {
    return const Color(0xFFEFF6FF);
  } else if (c.contains('doc') || c.contains('write')) {
    return const Color(0xFFFEF3C7);
  } else if (c.contains('plan') || c.contains('strategy')) {
    return const Color(0xFFECFDF5);
  }
  return const Color(0xFFF1F5F9);
}

IconData categoryIcon(String category) {
  final c = category.toLowerCase();
  if (c.contains('ui') || c.contains('ux') || c.contains('design')) {
    return CupertinoIcons.paintbrush_fill;
  } else if (c.contains('dev') ||
      c.contains('code') ||
      c.contains('feature') ||
      c.contains('tech')) {
    return CupertinoIcons.chevron_left_slash_chevron_right;
  } else if (c.contains('doc') || c.contains('write')) {
    return CupertinoIcons.doc_text_fill;
  } else if (c.contains('plan') || c.contains('strategy')) {
    return CupertinoIcons.square_stack_3d_up_fill;
  }
  return CupertinoIcons.tag_fill;
}

class TaskCard extends StatelessWidget {
  const TaskCard({
    super.key,
    required this.task,
    required this.onTap,
    this.onEdit,
    required this.onToggle,
    this.busy = false,
    this.onDelete,
    this.showLeftAccent = true,
    this.onToggleSubtask,
    this.onStatusChange,
    this.onAddSubtask,
    this.onToggleSubPoint,
  });

  final Task task;
  final VoidCallback onTap, onToggle;
  final VoidCallback? onEdit;
  final bool busy;
  final VoidCallback? onDelete;
  final bool showLeftAccent;
  final ValueChanged<int>? onToggleSubtask;
  final ValueChanged<String>? onStatusChange;
  final ValueChanged<String>? onAddSubtask;
  final void Function(int stepIndex, int pointIndex)? onToggleSubPoint;

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    final isDone = task.completed;
    final isDark = wm.isDark;
    final today = dateOnly(DateTime.now());
    final isDueToday = task.dueDate != null && task.dueDate == today;
    final isDueTomorrow =
        task.dueDate != null && task.dueDate == today.add(const Duration(days: 1));

    final String dateText;
    if (task.dueDate != null &&
        task.endDate != null &&
        task.dueDate != task.endDate) {
      dateText =
          '${DateFormat('MMM d').format(task.dueDate!)} – ${DateFormat('MMM d').format(task.endDate!)}';
    } else if (task.dueDate != null) {
      if (isDueToday) {
        dateText = 'Today, ${DateFormat('MMM d').format(task.dueDate!)}';
      } else if (isDueTomorrow) {
        dateText = 'Tomorrow, ${DateFormat('MMM d').format(task.dueDate!)}';
      } else {
        dateText = DateFormat('MMM d').format(task.dueDate!);
      }
    } else {
      dateText = 'Today, ${DateFormat('MMM d').format(DateTime.now())}';
    }

    final catName = task.category.trim().isNotEmpty
        ? task.category.trim()
        : 'UI/UX';

    final catClr = wm.categoryFg(catName);
    final catBg = wm.categoryBg(catName);

    final Color leftAccentColor = isDone
        ? const Color(0xFF10B981)
        : task.priority == 'high'
            ? const Color(0xFFEF4444)
            : task.status == 'in_progress'
                ? wm.brand
                : const Color(0xFF3864ED);

    final Color checkFillColor = isDone ? const Color(0xFF10B981) : wm.brand;

    return Dismissible(
      key: ValueKey('task-dismiss-${task.id}'),
      direction: busy ? DismissDirection.none : DismissDirection.horizontal,
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          // Swipe Right: Quick Toggle
          HapticFeedback.mediumImpact();
          onToggle();
          return false; // Bounce back smoothly
        } else if (direction == DismissDirection.endToStart) {
          // Swipe Left: Delete
          if (onDelete != null) {
            HapticFeedback.heavyImpact();
            onDelete!();
            // The parent owns confirmation and the API call. Keep this card
            // mounted until deletion actually removes it from the task list.
            return false;
          }
          return false;
        }
        return false;
      },
      background: Container(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 22),
        decoration: BoxDecoration(
          color: const Color(0xFF10B981),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Icon(
              isDone ? Icons.restart_alt_rounded : Icons.check_circle_rounded,
              color: Colors.white,
              size: 26,
            ),
            const SizedBox(width: 8),
            Text(
              isDone ? 'Mark To Do' : 'Complete',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
      secondaryBackground: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 22),
        decoration: BoxDecoration(
          color: const Color(0xFFEF4444),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: const [
            Text(
              'Delete',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
            SizedBox(width: 8),
            Icon(
              Icons.delete_outline_rounded,
              color: Colors.white,
              size: 26,
            ),
          ],
        ),
      ),
      child: BouncingInteractive(
        onTap: busy ? null : onTap,
        scaleFactor: 0.985,
        child: AnimatedContainer(
          duration: motionDuration(context),
          decoration: BoxDecoration(
            color: isDone ? wm.doneCardBg : wm.bgElevated,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isDone ? wm.doneCardBorder : wm.border,
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: wm.cardShadowColor.withValues(alpha: wm.shadowOpacity),
                blurRadius: isDark ? 16 : 14,
                offset: const Offset(0, 4),
              ),
              if (isDone)
                BoxShadow(
                  color: wm.brand.withValues(alpha: isDark ? 0.08 : 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
            ],
          ),
          child: Stack(
            children: [
              // Left Accent Strip
              if (showLeftAccent)
                Positioned(
                  left: 0,
                  top: 10,
                  bottom: 10,
                  child: Container(
                    width: 4,
                    decoration: BoxDecoration(
                      color: leftAccentColor,
                      borderRadius: const BorderRadius.horizontal(
                        right: Radius.circular(4),
                      ),
                    ),
                  ),
                ),

              // Main Content
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 13, 14, 11),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Top Section: Checkbox, Title & Info, Priority Badge
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Custom squircle Checkbox with scale bounce
                        Semantics(
                          label:
                              '${task.completed ? 'Reopen' : 'Complete'} ${task.title}',
                          button: true,
                          child: InkWell(
                            onTap: busy
                                ? null
                                : () {
                                    HapticFeedback.lightImpact();
                                    onToggle();
                                  },
                            borderRadius: BorderRadius.circular(10),
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: MotionSwitcher(
                                child: busy
                                    ? const SizedBox(
                                        width: 24,
                                        height: 24,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          valueColor:
                                              AlwaysStoppedAnimation(brandPurple),
                                        ),
                                      )
                                    : TaskSparkleBurst(
                                        trigger: isDone,
                                        child: AnimatedScale(
                                          scale: 1.0,
                                          duration:
                                              const Duration(milliseconds: 140),
                                          curve: Curves.easeOutBack,
                                          child: AnimatedContainer(
                                            key: ValueKey(isDone),
                                            duration:
                                                motionDuration(context, 180),
                                            width: 24,
                                            height: 24,
                                            decoration: BoxDecoration(
                                              color: isDone
                                                  ? checkFillColor
                                                  : wm.bgElevated,
                                              borderRadius:
                                                  BorderRadius.circular(7.5),
                                              border: isDone
                                                  ? null
                                                  : Border.all(
                                                      color: wm.borderStrong,
                                                      width: 1.8,
                                                    ),
                                              boxShadow: isDone
                                                  ? [
                                                      BoxShadow(
                                                        color: checkFillColor
                                                            .withValues(
                                                                alpha: 0.35),
                                                        blurRadius: 6,
                                                        offset:
                                                            const Offset(0, 2),
                                                      ),
                                                    ]
                                                  : null,
                                            ),
                                            child: isDone
                                                ? const Icon(
                                                    CupertinoIcons.checkmark_alt,
                                                    size: 16,
                                                    color: Colors.white,
                                                  )
                                                : null,
                                          ),
                                        ),
                                      ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),

                        // Main Task Details
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: AnimatedDefaultTextStyle(
                                      duration: motionDuration(context),
                                      style: TextStyle(
                                        fontSize: 15.5,
                                        fontWeight: FontWeight.w700,
                                        decoration: isDone
                                            ? TextDecoration.lineThrough
                                            : null,
                                        decorationColor:
                                            const Color(0xFF7E8494),
                                        color: isDone
                                            ? wm.textFaint
                                            : wm.textPrimary,
                                        letterSpacing: -0.2,
                                      ),
                                      child: Text(
                                        task.title,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                                  if (task.isPinned)
                                    Padding(
                                      padding: const EdgeInsets.only(left: 6),
                                      child: Icon(
                                        CupertinoIcons.pin_fill,
                                        size: 14,
                                        color: wm.brandForeground,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 8,
                                runSpacing: 4,
                                children: [
                                  // Calendar & Due Date
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        CupertinoIcons.calendar,
                                        size: 13,
                                        color: task.overdue
                                            ? wm.dangerFg
                                            : wm.textMuted,
                                      ),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          dateText,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w500,
                                            color: task.overdue
                                                ? wm.dangerFg
                                                : wm.textMuted,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),

                                  // Semantic Category Tag Pill (if present)
                                  if (task.category.isNotEmpty)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 2.5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: catBg,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              categoryIcon(catName),
                                              size: 12,
                                              color: catClr,
                                            ),
                                            const SizedBox(width: 3.5),
                                            Flexible(
                                              child: Text(
                                                catName,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w600,
                                                  color: catClr,
                                                ),
                                              ),
                                            ),
                                          ],
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),

                      // Status & Priority Badges (Top Right)
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.sizeOf(context).width < 360
                              ? 112
                              : 220,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          // Interactive Animated Status Badge (Todo, In Progress, Done)
                          InteractiveTaskStatusBadge(
                            status: task.status,
                            dense: true,
                            onTap: busy
                                ? null
                                : () async {
                                    if (onStatusChange != null) {
                                      final chosen =
                                          await showTaskStatusPickerSheet(
                                        context,
                                        currentStatus: task.status,
                                      );
                                      if (chosen != null &&
                                          chosen != task.status) {
                                        onStatusChange!(chosen);
                                      }
                                    } else {
                                      onToggle();
                                    }
                                  },
                          ),
                          const SizedBox(height: 5),
                          // Priority Badge Pill
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: wm.priorityBg(task.priority),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: wm.priorityBorder(task.priority),
                                width: 1,
                              ),
                            ),
                            child: Text(
                              '${task.priority[0].toUpperCase()}${task.priority.substring(1)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: wm.priorityFg(task.priority),
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ),
                        ],
                      ),
                      ),
                    ],
                  ),

                  // Interactive Checklist & Steps Accordion (1-tap toggle, strike-through, progress)
                  if (task.subtasks.isNotEmpty)
                    TaskChecklistSection(
                      subtasks: task.subtasks,
                      onToggleSubtask: (index) {
                        if (!busy && onToggleSubtask != null) {
                          onToggleSubtask!(index);
                        }
                      },
                      onAddSubtask: busy ? null : onAddSubtask,
                      onToggleSubPoint: busy ? null : onToggleSubPoint,
                    ),

                  // Subtle separator line
                    const SizedBox(height: 10),
                    Container(
                      height: 1,
                      color: isDone ? wm.doneCardBorder : wm.divider,
                    ),
                    const SizedBox(height: 8),

                    // Direct Action Bar (Mark done, Edit, Delete - No dropdown!)
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        children: [
                          // 1. Mark Done / Mark to do Action Button
                          _ActionPill(
                            icon: isDone
                                ? CupertinoIcons.arrow_counterclockwise
                                : CupertinoIcons.checkmark_circle_fill,
                            label: isDone ? 'Mark to do' : 'Mark done',
                            textColor: isDone ? wm.textMuted : wm.successFg,
                            bgColor: isDone ? wm.bgMuted : wm.successBg,
                            borderColor: isDone ? wm.border : wm.successBorder,
                            onTap: busy
                                ? null
                                : () {
                                    HapticFeedback.lightImpact();
                                    onToggle();
                                  },
                          ),

                          const SizedBox(width: 8),

                          // 2. Edit Action Button
                          _ActionPill(
                            icon: CupertinoIcons.pencil,
                            label: 'Edit',
                            textColor: wm.infoFg,
                            bgColor: wm.infoBg,
                            borderColor: wm.infoBorder,
                            onTap: busy
                                ? null
                                : () {
                                    HapticFeedback.lightImpact();
                                    (onEdit ?? onTap)();
                                  },
                          ),

                          // 3. Delete Action Button
                          if (onDelete != null) ...[
                            const SizedBox(width: 6),
                            _ActionPill(
                              icon: CupertinoIcons.trash,
                              label: 'Delete',
                              textColor: wm.dangerFg,
                              bgColor: wm.dangerBg,
                              borderColor: wm.dangerBorder,
                              onTap: busy
                                  ? null
                                  : () async {
                                      HapticFeedback.lightImpact();
                                      final confirmed =
                                          await _showDeleteConfirmation(
                                        context,
                                        task.title,
                                      );
                                      if (confirmed == true && onDelete != null) {
                                        onDelete!();
                                      }
                                    },
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<bool?> _showDeleteConfirmation(BuildContext context, String taskTitle) =>
    showWorkMindConfirmDialog(
      context,
      badgeLabel: 'PLEASE CONFIRM',
      title: 'Delete Task?',
      message:
          'Are you sure you want to delete "$taskTitle"? This action cannot be undone.',
      icon: CupertinoIcons.trash_fill,
      palette: WorkMindModalPalette.danger,
      confirmText: 'Delete',
      cancelText: 'Cancel',
    );

class _ActionPill extends StatelessWidget {
  const _ActionPill({
    required this.icon,
    required this.label,
    required this.textColor,
    required this.bgColor,
    required this.borderColor,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final Color textColor;
  final Color bgColor;
  final Color borderColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5.5),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: borderColor, width: 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14.5, color: textColor),
              const SizedBox(width: 4.5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: textColor,
                  letterSpacing: -0.1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class EmptyTasks extends StatelessWidget {
  const EmptyTasks({
    super.key,
    this.title = 'A fresh start',
    this.message = 'Tap + to add your first task.',
    this.onAdd,
  });
  final String title, message;
  final VoidCallback? onAdd;
  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 16),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: wm.brandSoftBg,
              shape: BoxShape.circle,
              border: Border.all(color: wm.brandSoftBorder),
              boxShadow: [
                BoxShadow(
                  color: wm.brand.withValues(alpha: wm.isDark ? 0.18 : 0.12),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Icon(
              CupertinoIcons.checkmark_rectangle_fill,
              color: wm.brandForeground,
              size: 36,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            title,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: wm.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: wm.textMuted),
          ),
          if (onAdd != null) ...[
            const SizedBox(height: 18),
            BouncingInteractive(
              onTap: onAdd,
              child: FilledButton.icon(
                onPressed: onAdd,
                icon: const Icon(CupertinoIcons.add, size: 18),
                label: const Text(
                  'Create a task',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: wm.brand,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
