import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../models/task.dart';
import '../services/api_exception.dart';
import '../state/app_state.dart';
import '../theme/workmind_theme.dart';
import '../utils/app_strings.dart';
import '../utils/task_helpers.dart';
import '../widgets/motion.dart';
import '../widgets/sweet_alert.dart';
import '../widgets/task_status_widgets.dart';

class TaskEditor extends StatefulWidget {
  const TaskEditor({super.key, required this.state, this.task});
  final AppState state;
  final Task? task;

  @override
  State<TaskEditor> createState() => _TaskEditorState();
}

class _TaskEditorState extends State<TaskEditor> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _category;
  final TextEditingController _subtask = TextEditingController();
  final TextEditingController _tagInput = TextEditingController();

  late String _priority;
  late String _status;
  late bool _pinned;
  late DateTime? _dueDate;
  late DateTime? _endDate;
  late List<Map<String, dynamic>> _subtasks;
  late List<String> _tagList;

  bool _busy = false;
  bool _aiBusy = false;
  bool _dirty = false;
  bool _confirming = false;
  bool _exitingSession = false;
  String? _error;
  String? _aiSummary;

  static const Color brandPurple = Color(0xFF5B4DFF);

  static const List<({String name, IconData icon, Color color})> _presetCategories = [
    (name: 'Work', icon: Icons.work_rounded, color: Color(0xFF6366F1)),
    (name: 'Personal', icon: Icons.person_rounded, color: Color(0xFFEC4899)),
    (name: 'Dev', icon: Icons.code_rounded, color: Color(0xFF0EA5E9)),
    (name: 'Study', icon: Icons.school_rounded, color: Color(0xFF8B5CF6)),
    (name: 'Project', icon: Icons.rocket_launch_rounded, color: Color(0xFF4F46E5)),
    (name: 'Idea', icon: Icons.lightbulb_rounded, color: Color(0xFFF59E0B)),
    (name: 'Shopping', icon: Icons.shopping_bag_rounded, color: Color(0xFF10B981)),
  ];

  static const List<String> _suggestedTags = [
    'software-dev',
    'api',
    'testing',
    'urgent',
    'design',
    'feature',
    'review',
  ];

  @override
  void initState() {
    super.initState();
    final task = widget.task;
    _title = TextEditingController(text: task?.title ?? '');
    _description = TextEditingController(text: task?.description ?? '');
    _category = TextEditingController(text: task?.category ?? '');
    _priority = task?.priority ?? 'medium';
    _status = task?.status ?? 'pending';
    _pinned = task?.isPinned ?? false;
    _dueDate = task?.dueDate;
    _endDate = task?.endDate;
    _subtasks = task?.subtasks.map((s) {
      final map = Map<String, dynamic>.from(s);
      final rawPoints = map['points'];
      if (rawPoints is List) {
        map['points'] = rawPoints
            .map((p) => p is Map
                ? Map<String, dynamic>.from(p)
                : {'title': '$p', 'completed': false})
            .toList();
      } else {
        map['points'] = <Map<String, dynamic>>[];
      }
      return map;
    }).toList() ?? [];
    _tagList = task?.tags.toList() ?? [];

    for (final c in [_title, _description, _category, _subtask, _tagInput]) {
      c.addListener(_markDirty);
    }
    widget.state.addListener(_checkSession);
  }

  void _markDirty() {
    if (!_dirty) setState(() => _dirty = true);
  }

  void _checkSession() {
    if (widget.state.user == null && mounted && !_exitingSession) {
      _exitingSession = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
      });
    }
  }

  final Map<int, TextEditingController> _subPointControllers = {};
  final Set<int> _activeSubPointInputs = {};

  TextEditingController _getPointController(int index) {
    return _subPointControllers.putIfAbsent(
      index,
      () => TextEditingController()..addListener(_markDirty),
    );
  }

  @override
  void dispose() {
    widget.state.removeListener(_checkSession);
    for (final c in [_title, _description, _category, _subtask, _tagInput]) {
      c.dispose();
    }
    for (final c in _subPointControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _back() async {
    if (_busy || _confirming) return;
    _confirming = true;
    try {
      if (!_dirty ||
          await SweetAlert.warning(
            context,
            title: 'Discard changes?',
            message: 'Your changes have not been saved. Are you sure you want to discard them?',
            confirmText: 'Discard',
            cancelText: 'Keep Editing',
          )) {
        if (mounted) {
          setState(() => _dirty = false);
          Navigator.pop(context);
        }
      }
    } finally {
      _confirming = false;
    }
  }

  void _addSubtask([String? explicitTitle]) {
    final text = explicitTitle?.trim() ?? _subtask.text.trim();
    if (text.isEmpty) return;
    HapticFeedback.lightImpact();
    setState(() {
      _subtasks.add({
        'id': 'mobile-${DateTime.now().microsecondsSinceEpoch}',
        'title': text,
        'completed': false,
        'points': <Map<String, dynamic>>[],
      });
      _syncChecklistStatus();
      if (explicitTitle == null) _subtask.clear();
      _dirty = true;
    });
  }

  void _addSubPoint(int subtaskIndex, [String? explicitText]) {
    final controller = _getPointController(subtaskIndex);
    final text = explicitText?.trim() ?? controller.text.trim();
    if (text.isEmpty || subtaskIndex < 0 || subtaskIndex >= _subtasks.length) return;
    HapticFeedback.lightImpact();
    setState(() {
      final points = (_subtasks[subtaskIndex]['points'] as List? ?? [])
          .map((p) => p is Map
              ? Map<String, dynamic>.from(p)
              : {'title': '$p', 'completed': false})
          .toList();
      points.add({
        'id': 'p-${DateTime.now().microsecondsSinceEpoch}',
        'title': text,
        'completed': false,
      });
      _subtasks[subtaskIndex]['points'] = points;
      _subtasks[subtaskIndex]['completed'] = false;
      _syncChecklistStatus();
      if (explicitText == null) controller.clear();
      _dirty = true;
    });
  }

  void _toggleSubPoint(int subtaskIndex, int pointIndex) {
    if (subtaskIndex < 0 || subtaskIndex >= _subtasks.length) return;
    final points = (_subtasks[subtaskIndex]['points'] as List? ?? [])
        .map((p) => p is Map
            ? Map<String, dynamic>.from(p)
            : {'title': '$p', 'completed': false})
        .toList();
    if (pointIndex < 0 || pointIndex >= points.length) return;
    HapticFeedback.lightImpact();
    setState(() {
      final wasCompleted = points[pointIndex]['completed'] == true;
      points[pointIndex]['completed'] = !wasCompleted;
      _subtasks[subtaskIndex]['points'] = points;

      final allPointsDone = points.every((p) => p['completed'] == true);
      _subtasks[subtaskIndex]['completed'] = allPointsDone;
      _syncChecklistStatus();
      _dirty = true;
    });
  }

  void _removeSubPoint(int subtaskIndex, int pointIndex) {
    if (subtaskIndex < 0 || subtaskIndex >= _subtasks.length) return;
    final points = (_subtasks[subtaskIndex]['points'] as List? ?? [])
        .map((p) => p is Map
            ? Map<String, dynamic>.from(p)
            : {'title': '$p', 'completed': false})
        .toList();
    if (pointIndex < 0 || pointIndex >= points.length) return;
    HapticFeedback.selectionClick();
    setState(() {
      points.removeAt(pointIndex);
      _subtasks[subtaskIndex]['points'] = points;
      if (points.isNotEmpty) {
        _subtasks[subtaskIndex]['completed'] = points.every(
          (point) => point['completed'] == true,
        );
      }
      _syncChecklistStatus();
      _dirty = true;
    });
  }

  void _toggleStep(int index) {
    if (index < 0 || index >= _subtasks.length) return;
    HapticFeedback.lightImpact();
    setState(() {
      final willComplete = _subtasks[index]['completed'] != true;
      _subtasks[index]['completed'] = willComplete;

      // Cascade to sub-points if completed
      final points = (_subtasks[index]['points'] as List? ?? [])
          .map((p) => p is Map
              ? Map<String, dynamic>.from(p)
              : {'title': '$p', 'completed': false})
          .toList();
      for (final p in points) {
        p['completed'] = willComplete;
      }
      _subtasks[index]['points'] = points;
      _syncChecklistStatus();
      _dirty = true;
    });
  }

  void _syncChecklistStatus() {
    if (_subtasks.isEmpty) return;
    if (_subtasks.every((step) => step['completed'] == true)) {
      _status = 'completed';
    } else if (_status == 'completed') {
      _status = 'in_progress';
    }
  }

  void _addTag(String rawTag) {
    final tag = rawTag.replaceAll('#', '').trim().toLowerCase();
    if (tag.isEmpty || _tagList.contains(tag)) return;
    HapticFeedback.selectionClick();
    setState(() {
      _tagList.add(tag);
      _dirty = true;
    });
  }

  void _removeTag(String tag) {
    HapticFeedback.selectionClick();
    setState(() {
      _tagList.remove(tag);
      _dirty = true;
    });
  }

  void _addTagFromInput() {
    final text = _tagInput.text.trim();
    if (text.isEmpty) return;
    final parts = text.split(',');
    for (final p in parts) {
      _addTag(p);
    }
    _tagInput.clear();
  }

  Future<void> _runAiParse() async {
    final text = _title.text.trim();
    if (text.isEmpty || _aiBusy || _busy) {
      setState(
        () => _error = wmText(
          widget.state.isKhmer,
          'Enter a task title first so Nova can parse it.',
          'សូមបញ្ចូលចំណងជើងកិច្ចការជាមុនសិន!',
        ),
      );
      return;
    }
    setState(() {
      _aiBusy = true;
      _error = null;
    });
    HapticFeedback.lightImpact();
    try {
      final parsed = await widget.state.aiParseNlp(text);
      if (!mounted) return;
      setState(() {
        final nextTitle = (parsed['title'] as String? ?? '').trim();
        if (nextTitle.isNotEmpty) _title.text = nextTitle;
        final nextPriority = parsed['priority'] as String?;
        if (nextPriority == 'high' ||
            nextPriority == 'medium' ||
            nextPriority == 'low') {
          _priority = nextPriority!;
        }
        final nextCategory = (parsed['category'] as String? ?? '').trim();
        if (nextCategory.isNotEmpty) _category.text = nextCategory;
        final dueStr = parsed['due_date'] as String?;
        if (dueStr != null && dueStr.isNotEmpty) {
          final parsedDate = DateTime.tryParse(dueStr);
          if (parsedDate != null) _dueDate = parsedDate;
        }
        for (final tag in (parsed['tags'] as List? ?? [])) {
          final clean = '$tag'.replaceAll('#', '').trim().toLowerCase();
          if (clean.isNotEmpty && !_tagList.contains(clean)) {
            _tagList.add(clean);
          }
        }
        _dirty = true;
      });
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = e is ApiException
              ? e.message
              : 'Nova could not parse this task right now.',
        );
      }
    } finally {
      if (mounted) setState(() => _aiBusy = false);
    }
  }

  Future<void> _runAiBreakdown() async {
    final text = _title.text.trim();
    if (text.isEmpty || _aiBusy || _busy) {
      setState(
        () => _error = wmText(
          widget.state.isKhmer,
          'Enter a task title first for AI Magic Breakdown.',
          'សូមបញ្ចូលចំណងជើងកិច្ចការជាមុនសិន!',
        ),
      );
      return;
    }
    setState(() {
      _aiBusy = true;
      _error = null;
    });
    HapticFeedback.mediumImpact();
    try {
      final result = await widget.state.aiAnalyze(
        title: text,
        description: _description.text.trim(),
        category: _category.text.trim(),
      );
      if (!mounted) return;
      setState(() {
        if (result.title.trim().isNotEmpty) {
          _title.text = result.title.trim();
        }
        if (_description.text.trim().isEmpty &&
            result.description.trim().isNotEmpty) {
          _description.text = result.description.trim();
        }
        if (_category.text.trim().isEmpty &&
            (result.suggestedCategory?.trim().isNotEmpty ?? false)) {
          _category.text = result.suggestedCategory!.trim();
        }
        if (result.suggestedPriority == 'high' ||
            result.suggestedPriority == 'medium' ||
            result.suggestedPriority == 'low') {
          _priority = result.suggestedPriority!;
        }
        final existingTitles = _subtasks
            .map((s) => '${s['title'] ?? ''}'.trim().toLowerCase())
            .toSet();
        for (final step in result.subtasks) {
          final stepTitle = '${step['title'] ?? ''}'.trim();
          if (stepTitle.isEmpty ||
              existingTitles.contains(stepTitle.toLowerCase())) {
            continue;
          }
          existingTitles.add(stepTitle.toLowerCase());
          _subtasks.add({
            'id': step['id'] ?? 'ai-${DateTime.now().microsecondsSinceEpoch}',
            'title': stepTitle,
            'completed': false,
            'points': <Map<String, dynamic>>[],
          });
        }
        for (final tag in result.suggestedTags) {
          final clean = tag.replaceAll('#', '').trim().toLowerCase();
          if (clean.isNotEmpty && !_tagList.contains(clean)) {
            _tagList.add(clean);
          }
        }
        _aiSummary = result.summary;
        _syncChecklistStatus();
        _dirty = true;
      });
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = e is ApiException
              ? e.message
              : 'Nova Magic Breakdown is unavailable right now.',
        );
      }
    } finally {
      if (mounted) setState(() => _aiBusy = false);
    }
  }

  Future<void> _save() async {
    if (_busy || _exitingSession) return;
    if (!_form.currentState!.validate()) return;
    if (_dueDate != null && _endDate != null && _endDate!.isBefore(_dueDate!)) {
      setState(() => _error = 'End date must be on or after the due date.');
      return;
    }
    _addSubtask();
    for (final entry in _subPointControllers.entries) {
      final t = entry.value.text.trim();
      if (t.isNotEmpty && entry.key >= 0 && entry.key < _subtasks.length) {
        _addSubPoint(entry.key, t);
      }
    }
    _addTagFromInput();
    FocusManager.instance.primaryFocus?.unfocus();

    if (widget.task != null) {
      final confirmed = await SweetAlert.confirm(
        context,
        title: 'Save changes?',
        message: 'Are you ready to save your changes to "${_title.text.trim()}"?',
        confirmText: 'Done',
        cancelText: 'Cancel',
        confirmColor: const Color(0xFF6366F1),
        icon: Icons.edit_note_rounded,
      );
      if (!confirmed || !mounted) return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.state.saveTask({
        'title': _title.text.trim(),
        'description': _description.text.trim(),
        'priority': _priority,
        'status': _status,
        'category': _category.text.trim(),
        'due_date': apiDate(_dueDate),
        'end_date': apiDate(_endDate),
        'tags': _tagList,
        'subtasks': _subtasks,
        'is_pinned': _pinned,
      }, id: widget.task?.id);
      if (mounted) {
        setState(() {
          _dirty = false;
          _busy = false;
        });
        await SweetAlert.success(
          context,
          title: widget.task == null
              ? '🎉 Task Created!'
              : '🎉 Done!',
          message: widget.task == null
              ? 'Task "${_title.text.trim()}" has been created successfully.'
              : 'All changes to "${_title.text.trim()}" have been saved successfully.',
          confirmText: 'OK',
          autoCloseDuration: const Duration(milliseconds: 2000),
        );
        if (mounted) {
          Navigator.pop(context);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = e is ApiException
              ? e.message
              : 'Could not save task. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    if (_busy || _confirming || _exitingSession) return;
    _confirming = true;
    final confirmed = await SweetAlert.danger(
      context,
      title: 'Delete Task?',
      message: 'This task and all its subtasks will be permanently removed.',
      confirmText: 'Yes, Delete',
      cancelText: 'Cancel',
    );
    _confirming = false;
    if (!confirmed || !mounted || _exitingSession) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.state.deleteTask(widget.task!.id);
      if (mounted) {
        setState(() {
          _dirty = false;
          _busy = false;
        });
        await SweetAlert.success(
          context,
          title: 'Task Deleted',
          message: 'The task has been permanently deleted.',
          confirmText: 'OK',
          autoCloseDuration: const Duration(milliseconds: 1800),
        );
        if (mounted) {
          Navigator.pop(context);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = e is ApiException ? e.message : 'Could not delete task.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickDate(bool end) async {
    final current = end ? _endDate : _dueDate;
    var selected = current ?? DateTime.now();
    final date = await showWorkMindModalCard<DateTime>(
      context,
      barrierLabel: end ? 'Pick End Date' : 'Pick Due Date',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => WorkMindModalCard(
          badgeLabel: 'SCHEDULE DATE',
          title: end ? 'Pick End Date' : 'Pick Due Date',
          subtitle: end
              ? 'Choose a target deadline for this task.'
              : 'Choose when you plan to start or focus on this task.',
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
              Expanded(
                child: WorkMindSecondaryButton(
                  label: 'Cancel',
                  onTap: () => Navigator.pop(ctx),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: WorkMindGradientButton(
                  label: 'Apply Date',
                  palette: WorkMindModalPalette.brand,
                  onTap: () => Navigator.pop(ctx, selected),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (date != null && mounted && !_exitingSession) {
      HapticFeedback.selectionClick();
      setState(() {
        if (end) {
          _endDate = date;
          if (_dueDate != null && _endDate!.isBefore(_dueDate!)) {
            _dueDate = date;
          }
        } else {
          _dueDate = date;
          if (_endDate != null && _endDate!.isBefore(date)) {
            _endDate = null;
          }
        }
        _dirty = true;
      });
    }
  }

  void _setQuickDueDate(int daysOffset) {
    HapticFeedback.selectionClick();
    final now = DateTime.now();
    final target = DateTime(now.year, now.month, now.day + daysOffset);
    setState(() {
      _dueDate = target;
      if (_endDate != null && _endDate!.isBefore(target)) {
        _endDate = null;
      }
      _dirty = true;
    });
  }

  bool _isQuickDateActive(int daysOffset) {
    if (_dueDate == null) return false;
    final now = DateTime.now();
    final target = DateTime(now.year, now.month, now.day + daysOffset);
    return _dueDate!.year == target.year &&
        _dueDate!.month == target.month &&
        _dueDate!.day == target.day;
  }

  Widget _sectionHeader(String title, {IconData? icon, Widget? trailing}) {
    final wm = context.wm;
    return Padding(
      padding: const EdgeInsets.only(left: 4, right: 4, bottom: 8, top: 22),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: wm.textMuted),
            const SizedBox(width: 6),
          ],
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: wm.textMuted,
                letterSpacing: 0.8,
              ),
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 8),
            trailing,
          ],
        ],
      ),
    );
  }

  Widget _customCard({required List<Widget> children, EdgeInsetsGeometry? padding}) => Container(
    width: double.infinity,
    padding: padding ?? const EdgeInsets.all(16),
    decoration: context.wm.cardDecoration(radius: 20, borderWidth: 1.2),
    child: Material(
      color: Colors.transparent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final wm = context.wm;
    return PopScope(
      canPop: !_busy && !_dirty,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _back();
      },
      child: Scaffold(
        backgroundColor: wm.bgPrimary,
        bottomNavigationBar: _buildStickyBottomBar(),
        appBar: AppBar(
          backgroundColor: wm.bgElevated.withValues(alpha: 0.88),
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          flexibleSpace: ClipRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 25, sigmaY: 25),
              child: Container(color: Colors.transparent),
            ),
          ),
          shape: Border(
            bottom: BorderSide(color: wm.border, width: 0.7),
          ),
          leading: TextButton(
            onPressed: _busy ? null : _back,
            style: TextButton.styleFrom(
              foregroundColor: wm.brandForeground,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              minimumSize: const Size(44, 44),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text(
              'Cancel',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.2,
              ),
            ),
          ),
          leadingWidth: 84,
          title: Text(
            widget.task == null ? 'New Task' : 'Edit Task',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: wm.textPrimary,
              letterSpacing: -0.3,
            ),
          ),
          centerTitle: true,
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: TextButton(
                onPressed: _busy ? null : _save,
                style: TextButton.styleFrom(
                  foregroundColor: wm.brandForeground,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  minimumSize: const Size(44, 44),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: _busy
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation(wm.brandForeground),
                        ),
                      )
                    : const Text(
                        'Done',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                        ),
                      ),
              ),
            ),
          ],
        ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Form(
              key: _form,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 40),
                child: AbsorbPointer(
                  absorbing: _busy,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildFormModeBanner(),
                      const SizedBox(height: 12),

                      // 1. Task Title & Notes Hero Card
                      _buildHeroCard(),

                      // 2. Priority Level Selector (1-Tap Chips)
                      _sectionHeader('PRIORITY LEVEL', icon: Icons.flag_rounded),
                      _buildPrioritySelector(),

                      // 3. Status Selector (1-Tap Chips)
                      _sectionHeader('TASK STATUS', icon: Icons.pending_actions_rounded),
                      _buildStatusSelector(),

                      // 4. Schedule & Dates
                      _sectionHeader('SCHEDULE & TIMELINE', icon: Icons.calendar_month_rounded),
                      _buildScheduleCard(),

                      // 5. Category Organization
                      _sectionHeader('CATEGORY', icon: Icons.category_rounded),
                      _buildCategoryCard(),

                      // 6. Interactive Tags
                      _sectionHeader('TAGS', icon: Icons.tag_rounded),
                      _buildTagsCard(),

                      // 7. Checklist / Subtasks
                      _sectionHeader(
                        'CHECKLIST & STEPS',
                        icon: Icons.checklist_rounded,
                        trailing: _subtasks.isNotEmpty
                            ? Text(
                                '${_subtasks.where((s) => s['completed'] == true).length}/${_subtasks.length} done',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: wm.textMuted,
                                ),
                              )
                            : null,
                      ),
                      _buildChecklistCard(),

                      // 8. Options (Pin to Top)
                      _sectionHeader('PREFERENCES', icon: Icons.tune_rounded),
                      _buildPreferencesCard(),

                      // Error message if any
                      if (_error != null) ...[
                        const SizedBox(height: 16),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          decoration: BoxDecoration(
                            color: wm.dangerBg,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: wm.dangerBorder, width: 1.2),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.error_outline_rounded, color: wm.dangerFg, size: 20),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _error!,
                                  style: TextStyle(
                                    color: wm.dangerFg,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      ),
    );
  }

  Widget _buildFormModeBanner() {
    final wm = context.wm;
    final isNew = widget.task == null;
    final statusStyle = TaskStatusStyle.themed(_status, wm);
    final priorityColor = wm.priorityFg(_priority);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: wm.isDark
              ? [wm.bgElevated, wm.brandSoftBg]
              : const [Color(0xFFEEF2FF), Color(0xFFF5F3FF)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: wm.brandSoftBorder),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: _dirty ? wm.warningFg : wm.brandForeground,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  isNew ? 'PLANNING NEW TASK' : 'EDITING #${widget.task!.id}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.9,
                    color: wm.brandForeground,
                  ),
                ),
              ),
            ],
          ),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: wm.bgElevated,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: priorityColor.withValues(alpha: 0.35)),
                ),
                child: Text(
                  '${_priority[0].toUpperCase()}${_priority.substring(1)}',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: priorityColor,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: statusStyle.bgColor,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: statusStyle.borderColor),
                ),
                child: Text(
                  statusStyle.label,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: statusStyle.color,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // 1. Hero Card: Title & Notes
  Widget _buildHeroCard() {
    final wm = context.wm;
    return _customCard(
      padding: const EdgeInsets.all(18),
      children: [
        Row(
          children: [
            Icon(Icons.title_rounded, size: 14, color: wm.brandForeground),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'TASK TITLE *',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.9,
                  color: wm.textMuted,
                ),
              ),
            ),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _title,
              builder: (_, value, _) => Text(
                '${value.text.length}/255',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: wm.textFaint,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 2),
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: _priority == 'high'
                      ? const [Color(0xFFEF4444), Color(0xFFDC2626)]
                      : _priority == 'low'
                          ? const [Color(0xFF10B981), Color(0xFF059669)]
                          : const [brandPurple, Color(0xFF4F46E5)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: (_priority == 'high' ? const Color(0xFFDC2626) : wm.brand)
                        .withValues(alpha: 0.25),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: const Icon(
                Icons.edit_note_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: ValueListenableBuilder<TextEditingValue>(
                valueListenable: _title,
                builder: (_, value, _) => TextFormField(
                  controller: _title,
                  maxLength: 255,
                  textCapitalization: TextCapitalization.sentences,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: wm.textPrimary,
                    letterSpacing: -0.35,
                  ),
                  decoration: InputDecoration(
                    hintText: 'What needs to get done?',
                    hintStyle: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w400,
                      color: wm.textFaint,
                    ),
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                    counterText: '',
                    suffixIcon: value.text.isNotEmpty
                        ? IconButton(
                            icon: Icon(Icons.cancel_rounded, size: 18, color: wm.textFaint),
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              setState(() {
                                _title.clear();
                                _dirty = true;
                              });
                            },
                          )
                        : null,
                  ),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Please give your task a title.'
                      : null,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ActionChip(
              onPressed: (_aiBusy || _busy) ? null : _runAiParse,
              avatar: Icon(
                CupertinoIcons.wand_stars,
                size: 15,
                color: wm.violetFg,
              ),
              backgroundColor: wm.violetBg,
              side: BorderSide(color: wm.violetBorder),
              label: Text(
                wmText(widget.state.isKhmer, 'AI Parse', 'វិភាគ AI'),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: wm.violetFg,
                ),
              ),
            ),
            ActionChip(
              onPressed: (_aiBusy || _busy) ? null : _runAiBreakdown,
              avatar: _aiBusy
                  ? SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation(wm.brandForeground),
                      ),
                    )
                  : Icon(
                      CupertinoIcons.sparkles,
                      size: 15,
                      color: wm.brandForeground,
                    ),
              backgroundColor: wm.brandSoftBg,
              side: BorderSide(color: wm.brandSoftBorder),
              label: Text(
                wmText(
                  widget.state.isKhmer,
                  'AI Breakdown',
                  'បំបែកជំហាន AI',
                ),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: wm.brandForeground,
                ),
              ),
            ),
          ],
        ),
        if (_aiSummary != null && _aiSummary!.trim().isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: wm.brandSoftBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: wm.brandSoftBorder),
            ),
            child: Text(
              _aiSummary!,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: wm.brandForeground,
              ),
            ),
          ),
        ],
        const SizedBox(height: 14),
        Divider(height: 1, thickness: 1, color: wm.divider),
        const SizedBox(height: 12),
        Text(
          'DESCRIPTION & NOTES',
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.9,
            color: wm.textMuted,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: wm.inputFill,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: wm.inputBorder),
          ),
          child: TextFormField(
            controller: _description,
            minLines: 2,
            maxLines: 6,
            style: TextStyle(
              fontSize: 14,
              color: wm.textPrimary,
              height: 1.45,
            ),
            decoration: InputDecoration(
              hintText: 'Add notes, goals, links, or execution context...',
              hintStyle: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w400,
                color: wm.textFaint,
              ),
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 8),
            ),
          ),
        ),
      ],
    );
  }

  // 2. Priority Selector (1-Tap Segmented Chips with Tactile Bounce)
  Widget _buildPrioritySelector() {
    final wm = context.wm;
    final options = [
      (
        id: 'high',
        label: 'High',
        subtitle: 'Urgent',
        icon: Icons.local_fire_department_rounded,
        color: wm.priorityFg('high'),
        activeBg: wm.priorityBg('high'),
        gradient: const [Color(0xFFFF453A), Color(0xFFFF6961)],
      ),
      (
        id: 'medium',
        label: 'Medium',
        subtitle: 'Standard',
        icon: Icons.flag_rounded,
        color: wm.priorityFg('medium'),
        activeBg: wm.priorityBg('medium'),
        gradient: const [Color(0xFFFF9F0A), Color(0xFFFFB340)],
      ),
      (
        id: 'low',
        label: 'Low',
        subtitle: 'Casual',
        icon: Icons.low_priority_rounded,
        color: wm.priorityFg('low'),
        activeBg: wm.priorityBg('low'),
        gradient: const [Color(0xFF30D158), Color(0xFF34C759)],
      ),
    ];

    return Row(
      children: options.map((opt) {
        final active = _priority == opt.id;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              left: opt.id == 'high' ? 0 : 4,
              right: opt.id == 'low' ? 0 : 4,
            ),
            child: BouncingInteractive(
              scaleFactor: 0.94,
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() {
                  _priority = opt.id;
                  _dirty = true;
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                decoration: BoxDecoration(
                  color: active ? opt.activeBg : wm.bgElevated,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: active ? opt.color : wm.border,
                    width: active ? 1.8 : 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: active
                          ? opt.color.withValues(alpha: 0.22)
                          : wm.cardShadowColor.withValues(alpha: wm.shadowOpacity),
                      blurRadius: active ? 10 : 4,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // Icon Squircle Container
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        gradient: active ? LinearGradient(colors: opt.gradient) : null,
                        color: active ? null : wm.bgSubtle,
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: active
                            ? [
                                BoxShadow(
                                  color: opt.color.withValues(alpha: 0.3),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ]
                            : null,
                      ),
                      child: Icon(
                        opt.icon,
                        color: active ? Colors.white : wm.textFaint,
                        size: 20,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      opt.label,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                        color: active ? opt.color : wm.textSecondary,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      opt.subtitle,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                        color: active
                            ? opt.color.withValues(alpha: 0.85)
                            : wm.textFaint,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  // 3. Status Selector (Animated Sliding Pill)
  Widget _buildStatusSelector() {
    return AnimatedTaskStatusSelector(
      selectedStatus: _status,
      onChanged: (newStatus) {
        setState(() {
          _status = newStatus;
          _dirty = true;
        });
      },
    );
  }

  // 4. Schedule & Dates Card
  Widget _buildScheduleCard() {
    final wm = context.wm;
    return _customCard(
      padding: const EdgeInsets.all(16),
      children: [
        // Quick Due Date Shortcuts
        Wrap(
          spacing: 6,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              'Quick set:',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: wm.textMuted,
              ),
            ),
            const SizedBox(width: 2),
            _quickDateChip(
              'Today',
              () => _setQuickDueDate(0),
              isSelected: _isQuickDateActive(0),
            ),
            _quickDateChip(
              'Tomorrow',
              () => _setQuickDueDate(1),
              isSelected: _isQuickDateActive(1),
            ),
            _quickDateChip(
              '+3 Days',
              () => _setQuickDueDate(3),
              isSelected: _isQuickDateActive(3),
            ),
            _quickDateChip(
              '+7 Days',
              () => _setQuickDueDate(7),
              isSelected: _isQuickDateActive(7),
            ),
            if (_dueDate != null) ...[
              BouncingInteractive(
                scaleFactor: 0.94,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _dueDate = null;
                    _dirty = true;
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: wm.dangerBg,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: wm.dangerBorder.withValues(alpha: 0.5)),
                  ),
                  child: Text(
                    'Clear',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: wm.dangerFg,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 14),
        Divider(height: 1, thickness: 1, color: wm.divider),
        const SizedBox(height: 12),

        // Due Date Tile
        _dateActionRow(
          title: 'Due Date',
          subtitle: _getRelativeDateText(_dueDate),
          date: _dueDate,
          icon: Icons.calendar_today_rounded,
          iconColor: wm.infoFg,
          iconBg: wm.infoBg,
          onTap: () => _pickDate(false),
          onClear: () => setState(() {
            _dueDate = null;
            _dirty = true;
          }),
        ),

        const SizedBox(height: 12),
        Divider(height: 1, thickness: 1, color: wm.divider),
        const SizedBox(height: 12),

        // End Date Tile
        _dateActionRow(
          title: 'End Date (Optional)',
          subtitle: _getRelativeDateText(_endDate),
          date: _endDate,
          icon: Icons.event_available_rounded,
          iconColor: wm.successFg,
          iconBg: wm.successBg,
          onTap: () => _pickDate(true),
          onClear: () => setState(() {
            _endDate = null;
            _dirty = true;
          }),
        ),
      ],
    );
  }

  Widget _quickDateChip(String label, VoidCallback onTap, {bool isSelected = false}) {
    final wm = context.wm;
    return BouncingInteractive(
      scaleFactor: 0.94,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
        decoration: BoxDecoration(
          gradient: isSelected
              ? const LinearGradient(
                  colors: [Color(0xFF5345FF), Color(0xFF6B5CFF)],
                )
              : null,
          color: isSelected ? null : wm.bgSubtle,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? wm.brand : wm.border,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: wm.brand.withValues(alpha: 0.28),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
            color: isSelected ? Colors.white : wm.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _dateActionRow({
    required String title,
    required String subtitle,
    required DateTime? date,
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required VoidCallback onTap,
    required VoidCallback onClear,
  }) {
    final wm = context.wm;
    return BouncingInteractive(
      scaleFactor: 0.98,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: wm.textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: date == null ? wm.textMuted : wm.brandForeground,
                      fontWeight: date == null ? FontWeight.w400 : FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: date == null ? wm.bgSubtle : wm.brandSoftBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: date == null ? wm.border : wm.brandSoftBorder,
                  width: 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.calendar_month_rounded,
                    size: 14,
                    color: date == null ? wm.textMuted : wm.brandForeground,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    date == null ? 'Set Date' : DateFormat('MMM d, yyyy').format(date),
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: date == null ? wm.textMuted : wm.brandForeground,
                    ),
                  ),
                ],
              ),
            ),
            if (date != null) ...[
              const SizedBox(width: 6),
              GestureDetector(
                onTap: onClear,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: wm.bgMuted,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.close_rounded, size: 16, color: wm.textMuted),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _getRelativeDateText(DateTime? date) {
    if (date == null) return 'Not scheduled';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final diff = target.difference(today).inDays;
    if (diff == 0) return 'Scheduled for Today';
    if (diff == 1) return 'Scheduled for Tomorrow';
    if (diff == -1) return 'Overdue by 1 day';
    if (diff < -1) return 'Overdue by ${diff.abs()} days';
    if (diff < 7) return 'Due in $diff days';
    return DateFormat('EEEE, MMM d').format(date);
  }

  // 5. Category Organization Card
  Widget _buildCategoryCard() {
    final wm = context.wm;
    return _customCard(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _presetCategories.map((cat) {
            final isSelected = _category.text.trim().toLowerCase() == cat.name.toLowerCase();
            final chipFg = wm.categoryFg(cat.name);
            return BouncingInteractive(
              scaleFactor: 0.94,
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() {
                  if (isSelected) {
                    _category.clear();
                  } else {
                    _category.text = cat.name;
                  }
                  _dirty = true;
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected
                      ? cat.color
                      : cat.color.withValues(alpha: wm.isDark ? 0.16 : 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isSelected
                        ? cat.color
                        : cat.color.withValues(alpha: wm.isDark ? 0.35 : 0.22),
                    width: 1.2,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: cat.color.withValues(alpha: 0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      cat.icon,
                      size: 15,
                      color: isSelected ? Colors.white : chipFg,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      cat.name,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                        color: isSelected ? Colors.white : wm.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 14),
        TextFormField(
          controller: _category,
          maxLength: 50,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: wm.textPrimary,
          ),
          decoration: InputDecoration(
            hintText: 'Or type custom category...',
            hintStyle: TextStyle(fontSize: 13, color: wm.textFaint),
            prefixIcon: Icon(
              Icons.drive_file_rename_outline_rounded,
              size: 18,
              color: wm.textMuted,
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            filled: true,
            fillColor: wm.inputFill,
            counterText: '',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: wm.inputBorder),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: wm.inputBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: wm.brand, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  // 6. Interactive Tags Card
  Widget _buildTagsCard() {
    final wm = context.wm;
    return _customCard(
      padding: const EdgeInsets.all(16),
      children: [
        // Display current active tags
        if (_tagList.isNotEmpty) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _tagList.map((tag) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              decoration: BoxDecoration(
                color: wm.brandSoftBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: wm.brandSoftBorder),
                boxShadow: [
                  BoxShadow(
                    color: wm.brand.withValues(alpha: 0.08),
                    blurRadius: 4,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '#$tag',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: wm.brandForeground,
                    ),
                  ),
                  const SizedBox(width: 6),
                  GestureDetector(
                    onTap: () => _removeTag(tag),
                    child: Icon(Icons.close_rounded, size: 14, color: wm.brandForeground),
                  ),
                ],
              ),
            )).toList(),
          ),
          const SizedBox(height: 12),
        ],

        // Add tag input row
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _tagInput,
                onSubmitted: (_) => _addTagFromInput(),
                style: TextStyle(fontSize: 13.5, color: wm.textPrimary),
                decoration: InputDecoration(
                  hintText: 'Add a tag (e.g. mobile, design)...',
                  hintStyle: TextStyle(fontSize: 13, color: wm.textFaint),
                  prefixIcon: Icon(Icons.tag_rounded, size: 18, color: wm.textFaint),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  filled: true,
                  fillColor: wm.inputFill,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: wm.inputBorder),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: wm.inputBorder),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: wm.brand, width: 1.5),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            BouncingInteractive(
              scaleFactor: 0.94,
              onTap: _addTagFromInput,
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF5345FF), Color(0xFF6B5CFF)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: wm.brand.withValues(alpha: 0.28),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(Icons.add_rounded, color: Colors.white, size: 22),
              ),
            ),
          ],
        ),

        const SizedBox(height: 10),
        // Suggested Tags Quick Add
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: _suggestedTags
              .where((t) => !_tagList.contains(t))
              .map((sTag) => BouncingInteractive(
                    scaleFactor: 0.94,
                    onTap: () => _addTag(sTag),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: wm.bgSubtle,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: wm.border),
                      ),
                      child: Text(
                        '+ #$sTag',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: wm.textMuted,
                        ),
                      ),
                    ),
                  ))
              .toList(),
        ),
      ],
    );
  }

  // 7. Checklist / Subtasks Card with iPhone (iOS Reminders) Aesthetic & Micro-Steps (Sub-points)
  Widget _buildChecklistCard() {
    final total = _subtasks.length;
    final done = _subtasks.where((s) => s['completed'] == true).length;
    final allDone = total > 0 && done == total;
    final progress = total == 0 ? 0.0 : done / total;
    final percent = (progress * 100).round();
    const stepSuggestions = [
      'Draft outline',
      'Research & Plan',
      'Design mockup',
      'Code implementation',
      'Review & polish',
    ];

    // Count all sub-points across all steps
    var totalPoints = 0;
    var donePoints = 0;
    for (final s in _subtasks) {
      final pts = s['points'] as List? ?? [];
      totalPoints += pts.length;
      donePoints += pts.where((p) => p is Map && p['completed'] == true).length;
    }

    final wm = context.wm;
    return _customCard(
      padding: const EdgeInsets.all(16),
      children: [
        // iOS Reminders Progress Header
        if (total > 0) ...[
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: allDone
                      ? wm.successFg
                      : wm.brandSoftBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  allDone ? Icons.check_circle_rounded : Icons.checklist_rounded,
                  size: 16,
                  color: allDone ? Colors.white : wm.brandForeground,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        Text(
                          '$done of $total steps ($percent%)',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: allDone
                                ? wm.successFg
                                : wm.textPrimary,
                            letterSpacing: -0.2,
                          ),
                        ),
                        if (totalPoints > 0) ...[
                          Text(
                            '• $donePoints/$totalPoints sub-points',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: wm.textMuted,
                            ),
                          ),
                        ],
                        if (allDone)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: wm.successBg,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              'Done',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: wm.successFg,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 4,
                        backgroundColor: wm.bgMuted,
                        valueColor: AlwaysStoppedAnimation(
                          allDone ? wm.successFg : wm.brand,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Divider(height: 1, thickness: 0.7, color: wm.divider),
          const SizedBox(height: 10),
        ],

        // Steps & Micro-points List
        if (_subtasks.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Center(
              child: Column(
                children: [
                  Icon(
                    Icons.format_list_bulleted_rounded,
                    size: 32,
                    color: wm.textFaint,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'No steps added yet',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: wm.textMuted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Break this task down into checklist steps and sub-points.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: wm.textFaint,
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          for (var i = 0; i < _subtasks.length; i++) ...[
            Builder(
              builder: (context) {
                final stepWm = context.wm;
                final isStepDone = _subtasks[i]['completed'] == true;
                final points = (_subtasks[i]['points'] as List? ?? [])
                    .map((p) => p is Map
                        ? Map<String, dynamic>.from(p)
                        : {'title': '$p', 'completed': false})
                    .toList();
                final isAddingPoint = _activeSubPointInputs.contains(i);

                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: isStepDone
                        ? (stepWm.isDark
                            ? stepWm.successBg.withValues(alpha: 0.45)
                            : const Color(0xFFF9FBF9))
                        : stepWm.bgSubtle,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isStepDone
                          ? stepWm.successBorder
                          : stepWm.border,
                      width: 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Parent Step Row (Apple Reminders Style)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // Apple Circular Checkbox
                          TaskSparkleBurst(
                            trigger: isStepDone,
                            color: stepWm.successFg,
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => _toggleStep(i),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                width: 22,
                                height: 22,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isStepDone
                                      ? stepWm.successFg
                                      : Colors.transparent,
                                  border: Border.all(
                                    color: isStepDone
                                        ? stepWm.successFg
                                        : stepWm.borderStrong,
                                    width: 1.8,
                                  ),
                                ),
                                child: isStepDone
                                    ? const Icon(
                                        Icons.check_rounded,
                                        size: 14,
                                        color: Colors.white,
                                      )
                                    : null,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),

                          // Step Title
                          Expanded(
                            child: GestureDetector(
                              onTap: () => _toggleStep(i),
                              child: Text(
                                '${_subtasks[i]['title'] ?? ''}',
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w600,
                                  decoration: isStepDone
                                      ? TextDecoration.lineThrough
                                      : null,
                                  decorationColor: stepWm.textMuted,
                                  color: isStepDone
                                      ? stepWm.textMuted
                                      : stepWm.textPrimary,
                                  letterSpacing: -0.2,
                                ),
                              ),
                            ),
                          ),

                          // "+ Detail" Button (iOS Blue style)
                          InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: () {
                              HapticFeedback.lightImpact();
                              setState(() {
                                if (isAddingPoint) {
                                  _activeSubPointInputs.remove(i);
                                } else {
                                  _activeSubPointInputs.add(i);
                                }
                              });
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    isAddingPoint
                                        ? Icons.remove_circle_outline_rounded
                                        : Icons.add_circle_outline_rounded,
                                    size: 14,
                                    color: stepWm.brandForeground,
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    isAddingPoint ? 'Close' : '+ Detail',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: stepWm.brandForeground,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          // Delete Step Button
                          IconButton(
                            tooltip: 'Remove step',
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                            icon: Icon(
                              Icons.close_rounded,
                              size: 17,
                              color: stepWm.textFaint,
                            ),
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              setState(() {
                                _subtasks.removeAt(i);
                                _syncChecklistStatus();
                                final removed = _subPointControllers.remove(i);
                                final controllers =
                                    Map<int, TextEditingController>.from(
                                      _subPointControllers,
                                    );
                                _subPointControllers.clear();
                                for (final entry in controllers.entries) {
                                  _subPointControllers[entry.key > i
                                          ? entry.key - 1
                                          : entry.key] =
                                      entry.value;
                                }
                                final active = _activeSubPointInputs.toList();
                                _activeSubPointInputs.clear();
                                _activeSubPointInputs.addAll(
                                  active
                                      .where((index) => index != i)
                                      .map(
                                        (index) =>
                                            index > i ? index - 1 : index,
                                      ),
                                );
                                WidgetsBinding.instance.addPostFrameCallback(
                                  (_) => removed?.dispose(),
                                );
                                _dirty = true;
                              });
                            },
                          ),
                        ],
                      ),

                      // Nested Sub-points (ចំណុចតូចៗ)
                      if (points.isNotEmpty || isAddingPoint) ...[
                        Container(
                          margin: const EdgeInsets.only(left: 11, top: 6, bottom: 2),
                          padding: const EdgeInsets.only(left: 16),
                          decoration: BoxDecoration(
                            border: Border(
                              left: BorderSide(
                                color: stepWm.borderStrong,
                                width: 1.5,
                              ),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Existing Sub-points
                              for (var pIdx = 0; pIdx < points.length; pIdx++) ...[
                                Builder(
                                  builder: (context) {
                                    final ptWm = context.wm;
                                    final isPtDone = points[pIdx]['completed'] == true;
                                    return Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 3),
                                      child: Row(
                                        children: [
                                          // Mini Circular Checkbox (iOS Style)
                                          GestureDetector(
                                            behavior: HitTestBehavior.opaque,
                                            onTap: () => _toggleSubPoint(i, pIdx),
                                            child: AnimatedContainer(
                                              duration: const Duration(milliseconds: 160),
                                              width: 17,
                                              height: 17,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: isPtDone
                                                    ? ptWm.successFg
                                                    : Colors.transparent,
                                                border: Border.all(
                                                  color: isPtDone
                                                      ? ptWm.successFg
                                                      : ptWm.borderStrong,
                                                  width: 1.5,
                                                ),
                                              ),
                                              child: isPtDone
                                                  ? const Icon(
                                                      Icons.check_rounded,
                                                      size: 11,
                                                      color: Colors.white,
                                                    )
                                                  : null,
                                            ),
                                          ),
                                          const SizedBox(width: 8),

                                          // Bullet point marker
                                          Text(
                                            '•',
                                            style: TextStyle(
                                              fontSize: 13,
                                              color: isPtDone
                                                  ? ptWm.textFaint
                                                  : ptWm.textMuted,
                                            ),
                                          ),
                                          const SizedBox(width: 6),

                                          // Sub-point Text
                                          Expanded(
                                            child: GestureDetector(
                                              onTap: () => _toggleSubPoint(i, pIdx),
                                              child: Text(
                                                '${points[pIdx]['title'] ?? ''}',
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w500,
                                                  decoration: isPtDone
                                                      ? TextDecoration.lineThrough
                                                      : null,
                                                  decorationColor: ptWm.textMuted,
                                                  color: isPtDone
                                                      ? ptWm.textMuted
                                                      : ptWm.textSecondary,
                                                ),
                                              ),
                                            ),
                                          ),

                                          // Remove sub-point
                                          InkWell(
                                            borderRadius: BorderRadius.circular(6),
                                            onTap: () => _removeSubPoint(i, pIdx),
                                            child: Padding(
                                              padding: const EdgeInsets.all(4),
                                              child: Icon(
                                                Icons.close_rounded,
                                                size: 14,
                                                color: ptWm.textFaint,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              ],

                              // Inline Sub-point input row
                              if (isAddingPoint) ...[
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.subdirectory_arrow_right_rounded,
                                      size: 16,
                                      color: stepWm.brandForeground,
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: stepWm.bgElevated,
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(color: stepWm.inputBorder),
                                        ),
                                        child: TextField(
                                          controller: _getPointController(i),
                                          onSubmitted: (_) => _addSubPoint(i),
                                          textCapitalization: TextCapitalization.sentences,
                                          style: TextStyle(fontSize: 13, color: stepWm.textPrimary),
                                          decoration: InputDecoration(
                                            hintText: 'Add detail or sub-point...',
                                            hintStyle: TextStyle(fontSize: 12.5, color: stepWm.textFaint),
                                            border: InputBorder.none,
                                            enabledBorder: InputBorder.none,
                                            focusedBorder: InputBorder.none,
                                            isDense: true,
                                            contentPadding: const EdgeInsets.symmetric(vertical: 6),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    BouncingInteractive(
                                      scaleFactor: 0.92,
                                      onTap: () => _addSubPoint(i),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                                        decoration: BoxDecoration(
                                          color: stepWm.brand,
                                          borderRadius: BorderRadius.circular(8),
                                          boxShadow: [
                                            BoxShadow(
                                              color: stepWm.brand.withValues(alpha: 0.28),
                                              blurRadius: 6,
                                              offset: const Offset(0, 2),
                                            ),
                                          ],
                                        ),
                                        child: const Text(
                                          'Add',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ],

        const SizedBox(height: 8),

        // Quick Suggestion Chips for Fast Step Creation (iOS Style)
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: stepSuggestions.map((sug) {
            return BouncingInteractive(
              scaleFactor: 0.94,
              onTap: () {
                HapticFeedback.lightImpact();
                setState(() {
                  _subtasks.add({
                    'id': 'mobile-${DateTime.now().microsecondsSinceEpoch}',
                    'title': sug,
                    'completed': false,
                    'points': <Map<String, dynamic>>[],
                  });
                  _syncChecklistStatus();
                  _dirty = true;
                });
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: wm.bgSubtle,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: wm.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.add_rounded, size: 13, color: wm.brandForeground),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        sug,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: wm.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),

        const SizedBox(height: 12),

        // Add Step Input Row (Apple Reminders Style)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
          decoration: BoxDecoration(
            color: wm.inputFill,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: wm.inputBorder),
          ),
          child: Row(
            children: [
              Icon(
                Icons.add_circle_rounded,
                size: 22,
                color: wm.brandForeground,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _subtask,
                  onSubmitted: (_) => _addSubtask(),
                  textCapitalization: TextCapitalization.sentences,
                  style: TextStyle(fontSize: 14, color: wm.textPrimary),
                  decoration: InputDecoration(
                    hintText: 'Add a new step...',
                    hintStyle: TextStyle(fontSize: 13.5, color: wm.textFaint),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
              BouncingInteractive(
                scaleFactor: 0.92,
                onTap: _addSubtask,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                    color: wm.brand,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                        color: wm.brand.withValues(alpha: 0.28),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Text(
                    'Add',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // 8. Preferences Card (Pin to Top)
  Widget _buildPreferencesCard() {
    final wm = context.wm;
    return _customCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      children: [
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          secondary: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: wm.warningBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: wm.warningBorder.withValues(alpha: 0.5)),
            ),
            child: Icon(Icons.push_pin_rounded, color: wm.warningFg, size: 18),
          ),
          title: Text(
            'Pin this task',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: wm.textPrimary,
            ),
          ),
          subtitle: Text(
            'Keeps this task at the top of your lists',
            style: TextStyle(
              fontSize: 12,
              color: wm.textMuted,
            ),
          ),
          activeTrackColor: wm.brand,
          value: _pinned,
          onChanged: (v) {
            HapticFeedback.selectionClick();
            setState(() {
              _pinned = v;
              _dirty = true;
            });
          },
        ),
      ],
    );
  }

  // 9. Sticky Bottom Bar with Simple, Clean iOS Buttons
  Widget _buildStickyBottomBar() {
    final wm = context.wm;
    return Container(
      decoration: BoxDecoration(
        color: wm.bgElevated.withValues(alpha: 0.94),
        border: Border(
          top: BorderSide(color: wm.border, width: 0.8),
        ),
        boxShadow: [
          BoxShadow(
            color: wm.cardShadowColor.withValues(alpha: wm.shadowOpacity),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: SafeArea(
            top: false,
            child: Center(
              heightFactor: 1.0,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: widget.task == null
                      ? _buildSubmitButton()
                      : Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: _buildDeleteButton(),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 3,
                              child: _buildSubmitButton(),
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
  }

  // Primary Action Button (WorkMind Gradient CTA)
  Widget _buildSubmitButton() {
    final isNew = widget.task == null;
    final label = _busy
        ? 'Saving...'
        : (isNew ? 'Create Task' : 'Save Changes');

    return BouncingInteractive(
      scaleFactor: 0.97,
      onTap: _busy ? null : _save,
      child: Container(
        height: 50,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF5B4DFF), Color(0xFF4F46E5), Color(0xFF6D28D9)],
          ),
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(
              color: brandPurple.withValues(alpha: 0.28),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: _busy ? null : _save,
            child: Center(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_busy) ...[
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation(Colors.white),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ] else ...[
                    Icon(
                      isNew ? Icons.add_task_rounded : Icons.check_circle_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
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

  // Delete Button (Matched 50px Height & Border Radius)
  Widget _buildDeleteButton() {
    final wm = context.wm;
    return BouncingInteractive(
      scaleFactor: 0.97,
      onTap: _busy ? null : _delete,
      child: Container(
        height: 50,
        decoration: BoxDecoration(
          color: wm.dangerBg,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: wm.dangerBorder),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(15),
            onTap: _busy ? null : _delete,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.delete_outline_rounded, color: wm.dangerFg, size: 18),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'Delete Task',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: wm.dangerFg,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
