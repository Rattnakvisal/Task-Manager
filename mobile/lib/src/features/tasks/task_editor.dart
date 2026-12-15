import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../models/task.dart';
import '../../services/api_exception.dart';
import '../../state/app_state.dart';
import '../../theme/workmind_theme.dart';
import '../../utils/app_strings.dart';
import '../../utils/task_helpers.dart';
import '../../widgets/motion.dart';
import '../../widgets/sweet_alert.dart';
import '../../widgets/task_status_widgets.dart';

part 'task_editor_checklist.dart';
part 'task_editor_footer.dart';
part 'task_editor_intro.dart';
part 'task_editor_organization.dart';
part 'task_editor_schedule.dart';
part 'task_editor_selectors.dart';

class TaskEditor extends StatefulWidget {
  const TaskEditor({
    super.key,
    required this.state,
    this.task,
    this.initialStatus = 'pending',
    this.initialCategory = '',
    this.initialPriority = 'medium',
  });
  final AppState state;
  final Task? task;
  final String initialStatus;
  final String initialCategory;
  final String initialPriority;

  @override
  State<TaskEditor> createState() => _TaskEditorState();
}

class _TaskEditorState extends State<TaskEditor> {
  void _updateView(VoidCallback update) => setState(update);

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

  static const List<({String name, IconData icon, Color color})>
  _presetCategories = [
    (name: 'Work', icon: Icons.work_rounded, color: Color(0xFF6366F1)),
    (name: 'Personal', icon: Icons.person_rounded, color: Color(0xFFEC4899)),
    (name: 'Dev', icon: Icons.code_rounded, color: Color(0xFF0EA5E9)),
    (name: 'Study', icon: Icons.school_rounded, color: Color(0xFF8B5CF6)),
    (
      name: 'Project',
      icon: Icons.rocket_launch_rounded,
      color: Color(0xFF4F46E5),
    ),
    (name: 'Idea', icon: Icons.lightbulb_rounded, color: Color(0xFFF59E0B)),
    (
      name: 'Shopping',
      icon: Icons.shopping_bag_rounded,
      color: Color(0xFF10B981),
    ),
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
    _category = TextEditingController(
      text: task?.category ?? widget.initialCategory,
    );
    _priority = task?.priority ?? widget.initialPriority;
    _status = task?.status ?? widget.initialStatus;
    _pinned = task?.isPinned ?? false;
    _dueDate = task?.dueDate;
    _endDate = task?.endDate;
    _subtasks =
        task?.subtasks.map((s) {
          final map = Map<String, dynamic>.from(s);
          final rawPoints = map['points'];
          if (rawPoints is List) {
            map['points'] = rawPoints
                .map(
                  (p) => p is Map
                      ? Map<String, dynamic>.from(p)
                      : {'title': '$p', 'completed': false},
                )
                .toList();
          } else {
            map['points'] = <Map<String, dynamic>>[];
          }
          return map;
        }).toList() ??
        [];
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
    if (text.isEmpty || subtaskIndex < 0 || subtaskIndex >= _subtasks.length) {
      return;
    }
    HapticFeedback.lightImpact();
    setState(() {
      final points = (_subtasks[subtaskIndex]['points'] as List? ?? [])
          .map(
            (p) => p is Map
                ? Map<String, dynamic>.from(p)
                : {'title': '$p', 'completed': false},
          )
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
        .map(
          (p) => p is Map
              ? Map<String, dynamic>.from(p)
              : {'title': '$p', 'completed': false},
        )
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
        .map(
          (p) => p is Map
              ? Map<String, dynamic>.from(p)
              : {'title': '$p', 'completed': false},
        )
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
          .map(
            (p) => p is Map
                ? Map<String, dynamic>.from(p)
                : {'title': '$p', 'completed': false},
          )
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
        message:
            'Are you ready to save your changes to "${_title.text.trim()}"?',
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
          title: widget.task == null ? '🎉 Task Created!' : '🎉 Done!',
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
          () =>
              _error = e is ApiException ? e.message : 'Could not delete task.',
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
          if (trailing != null) ...[const SizedBox(width: 8), trailing],
        ],
      ),
    );
  }

  Widget _customCard({
    required List<Widget> children,
    EdgeInsetsGeometry? padding,
  }) => Container(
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
          shape: Border(bottom: BorderSide(color: wm.border, width: 0.7)),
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
                          valueColor: AlwaysStoppedAnimation(
                            wm.brandForeground,
                          ),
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
                        _sectionHeader(
                          'PRIORITY LEVEL',
                          icon: Icons.flag_rounded,
                        ),
                        _buildPrioritySelector(),

                        // 3. Status Selector (1-Tap Chips)
                        _sectionHeader(
                          'TASK STATUS',
                          icon: Icons.pending_actions_rounded,
                        ),
                        _buildStatusSelector(),

                        // 4. Schedule & Dates
                        _sectionHeader(
                          'SCHEDULE & TIMELINE',
                          icon: Icons.calendar_month_rounded,
                        ),
                        _buildScheduleCard(),

                        // 5. Category Organization
                        _sectionHeader(
                          'CATEGORY',
                          icon: Icons.category_rounded,
                        ),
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
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: wm.dangerBg,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: wm.dangerBorder,
                                width: 1.2,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.error_outline_rounded,
                                  color: wm.dangerFg,
                                  size: 20,
                                ),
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
}
