import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app.dart';
import '../../models/task.dart';
import '../../state/app_state.dart';
import '../../state/focus_timer.dart';
import '../../widgets/motion.dart';
import '../../widgets/sweet_alert.dart';

part 'focus_controls.dart';
part 'focus_daily_goals.dart';
part 'focus_notes.dart';
part 'focus_statistics.dart';
part 'focus_target.dart';
part 'focus_target_option.dart';
part 'focus_zen_mode.dart';

class FocusView extends StatefulWidget {
  const FocusView({super.key, required this.state});
  final AppState state;

  @override
  State<FocusView> createState() => _FocusViewState();
}

class _FocusViewState extends State<FocusView>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  void _updateView(VoidCallback update) => setState(update);

  FocusTimer get _session => widget.state.focus.timer;
  int? get _selectedTaskId => widget.state.focus.selectedTaskId;
  final _convertingNotes = <String>{};
  int? _ownerId;
  bool _reduceMotion = false;
  int _handledCompletions = 0;
  bool _completingTask = false;
  bool _isZenMode = false;

  // Distraction Scratchpad
  List<String> get _distractionNotes => widget.state.focus.notes;
  final TextEditingController _scratchpadController = TextEditingController();
  final FocusNode _scratchpadFocusNode = FocusNode();

  // Inspirational Quotes
  int _quoteIndex = 0;

  // Animation controllers
  late final AnimationController _pulseController;

  int get _totalSeconds => _session.totalSeconds;
  int get _remainingSeconds => _session.remainingSeconds;
  int get _flowSeconds => _session.flowSeconds;
  bool get _isRunning => _session.isRunning;
  bool get _isFlowMode => _session.isFlowMode;
  String get _mode => _session.mode;

  static const List<Map<String, String>> _quotes = [
    {
      'quote':
          'Focus is a muscle. The more you practice, the stronger it gets.',
      'author': 'Cal Newport',
    },
    {
      'quote': 'You do not rise to the level of your goals. You fall to the level of your systems.',
      'author': 'James Clear',
    },
    {
      'quote':
          'Do less. But do what you do with complete, uninterrupted presence.',
      'author': 'Marcus Aurelius',
    },
    {
      'quote': 'The secret of getting ahead is simply getting started.',
      'author': 'Mark Twain',
    },
    {
      'quote': 'Deep work is the superpower of the twenty-first century.',
      'author': 'Deep Work Philosophy',
    },
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ownerId = widget.state.focus.userId;
    _handledCompletions = _session.completionCount;
    widget.state.focus.addListener(_updateTimer);
    widget.state.addListener(_updateTimer);

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion =
        MediaQuery.disableAnimationsOf(context) ||
        !TickerMode.valuesOf(context).enabled;
    if (widget.state.user != null &&
        widget.state.focus.userId != widget.state.user!.id &&
        !widget.state.focus.loading) {
      widget.state.focus.attachUser(widget.state.user!.id);
    }
    _updateAnimations();
  }

  void _updateAnimations() {
    if (_isRunning && !_reduceMotion) {
      if (!_pulseController.isAnimating) _pulseController.repeat(reverse: true);
    } else {
      _pulseController.stop();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _session.sync();
    widget.state.focus.save();
    if (mounted) setState(() {});
  }

  void _updateTimer() {
    if (!mounted) return;
    if (_ownerId != widget.state.focus.userId) {
      _ownerId = widget.state.focus.userId;
      _handledCompletions = _session.completionCount;
      _scratchpadController.clear();
    }
    if (widget.state.user != null &&
        widget.state.focus.userId != widget.state.user!.id &&
        !widget.state.focus.loading) {
      widget.state.focus.attachUser(widget.state.user!.id);
    }
    _updateAnimations();
    setState(() {});
    if (!widget.state.focus.loading &&
        _session.completionCount > _handledCompletions) {
      _handledCompletions = _session.completionCount;
      final completedMode = _session.lastCompletedMode;
      final owner = _ownerId;
      HapticFeedback.heavyImpact();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && owner == widget.state.focus.userId) {
          _showFinishedDialog(completedMode);
        }
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.state.focus.removeListener(_updateTimer);
    widget.state.removeListener(_updateTimer);
    _pulseController.dispose();
    _scratchpadController.dispose();
    _scratchpadFocusNode.dispose();
    super.dispose();
  }

  void _setMode(String mode) {
    HapticFeedback.selectionClick();
    _session.setMode(mode);
  }

  void _startTimer() {
    HapticFeedback.lightImpact();
    _session.start();
  }

  void _pauseTimer() {
    HapticFeedback.lightImpact();
    _session.pause();
  }

  void _resetTimer() {
    HapticFeedback.selectionClick();
    _session.reset();
  }

  void _adjustMinutes(int delta) {
    HapticFeedback.selectionClick();
    _session.addMinutes(delta);
  }

  void _setCustomMinutes(int minutes) {
    HapticFeedback.selectionClick();
    _session.setWorkMinutes(minutes);
  }

  Color get _currentModeColor {
    switch (_mode) {
      case 'short_break':
        return const Color(0xFF10B981);
      case 'long_break':
        return const Color(0xFF0284C7);
      case 'flow':
        return const Color(0xFFF59E0B);
      case 'work':
      default:
        return brandPurple;
    }
  }

  Color get _currentModeLightBg {
    switch (_mode) {
      case 'short_break':
        return const Color(0xFFD1FAE5);
      case 'long_break':
        return const Color(0xFFE0F2FE);
      case 'flow':
        return const Color(0xFFFEF3C7);
      case 'work':
      default:
        return const Color(0xFFECE9FF);
    }
  }

  Color _modeTintBg(WorkMindColors wm) => wm.isDark
      ? _currentModeColor.withValues(alpha: 0.22)
      : _currentModeLightBg;

  String get _modeTitle {
    switch (_mode) {
      case 'short_break':
        return 'Short Break';
      case 'long_break':
        return 'Long Break';
      case 'flow':
        return 'Flow State';
      case 'work':
      default:
        return 'Deep Work';
    }
  }

  void _addDistractionNote() {
    final text = _scratchpadController.text.trim();
    if (text.isEmpty) return;
    HapticFeedback.lightImpact();
    widget.state.focus.addNote(text);
    _scratchpadController.clear();
  }

  Future<void> _convertNoteToTask(String note) async {
    if (!_convertingNotes.add(note)) return;
    final owner = widget.state.focus.userId;
    setState(() {});
    try {
      await widget.state.saveTask({
        'title': note,
        'priority': 'medium',
        'status': 'pending',
        'category': 'Focus Note',
      });
      if (!mounted || owner != widget.state.focus.userId) return;
      widget.state.focus.removeNote(note);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Created task: "$note"')));
    } catch (_) {
      if (mounted && owner == widget.state.focus.userId) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not create task. Your note was kept.'),
          ),
        );
      }
    } finally {
      _convertingNotes.remove(note);
      if (mounted) setState(() {});
    }
  }

  Future<void> _completeActiveTask(Task task) async {
    if (_completingTask || widget.state.isTaskBusy(task.id)) return;
    final current = widget.state.tasks
        .where((item) => item.id == task.id)
        .firstOrNull;
    if (current == null || current.completed) return;
    final owner = widget.state.focus.userId;
    setState(() => _completingTask = true);
    HapticFeedback.heavyImpact();
    try {
      await widget.state.saveTask({
        ...current.toPayload(),
        'status': 'completed',
      }, id: current.id);
      widget.state.focus.selectTask(null);
      if (mounted && owner == widget.state.focus.userId) {
        SweetAlert.success(
          context,
          title: '🎉 Great Job!',
          message: 'Completed "${task.title}" successfully!',
          confirmText: 'Awesome!',
          autoCloseDuration: const Duration(milliseconds: 2400),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Could not update task.')));
      }
    } finally {
      if (mounted) setState(() => _completingTask = false);
    }
  }

  String _getSessionTypeLabel(int minutes) {
    if (minutes <= 15) return 'Quick Sprint';
    if (minutes <= 25) return 'Classic Pomodoro';
    if (minutes <= 45) return 'Deep Work Block';
    if (minutes <= 60) return 'Power Focus Block';
    return 'Endurance Session';
  }

  IconData _getSessionTypeIcon(int minutes) {
    if (minutes <= 15) return Icons.bolt_rounded;
    if (minutes <= 25) return Icons.timer_rounded;
    if (minutes <= 45) return Icons.psychology_rounded;
    if (minutes <= 60) return Icons.local_fire_department_rounded;
    return Icons.rocket_launch_rounded;
  }

  Color _getSessionTypeColor(int minutes) {
    if (minutes <= 15) return const Color(0xFF0284C7);
    if (minutes <= 25) return const Color(0xFF10B981);
    if (minutes <= 45) return const Color(0xFF8B5CF6);
    if (minutes <= 60) return const Color(0xFFF59E0B);
    return const Color(0xFFEF4444);
  }

  void _showCustomDurationDialog() {
    var selected = _session.workMinutes;
    showWorkMindModalCard<void>(
      context,
      barrierLabel: 'Custom Focus Duration',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => WorkMindModalCard(
          badgeLabel: 'CUSTOM TIMER',
          title: 'Custom Focus Duration',
          subtitle: 'Choose your ideal deep work interval',
          icon: Icons.timer_outlined,
          palette: WorkMindModalPalette.brand,
          maxWidth: 390,
          body: Builder(
            builder: (innerCtx) {
              final wm = innerCtx.wm;
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Hero Animated Value Card
                  Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: 14,
                      horizontal: 20,
                    ),
                    decoration: wm.subtleDecoration(
                      radius: 20,
                      borderWidth: 1.2,
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 220),
                              transitionBuilder: (child, anim) =>
                                  FadeTransition(
                                    opacity: anim,
                                    child: ScaleTransition(
                                      scale: Tween<double>(
                                        begin: 0.82,
                                        end: 1.0,
                                      ).animate(anim),
                                      child: child,
                                    ),
                                  ),
                              child: Text(
                                '$selected',
                                key: ValueKey<int>(selected),
                                style: TextStyle(
                                  fontSize: 44,
                                  fontWeight: FontWeight.w900,
                                  color: wm.brandForeground,
                                  letterSpacing: -1.0,
                                  height: 1.0,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'MINUTES',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.8,
                                color: wm.textMuted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _getSessionTypeColor(selected)
                                .withValues(alpha: wm.isDark ? 0.20 : 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _getSessionTypeIcon(selected),
                                size: 13,
                                color: _getSessionTypeColor(selected),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                _getSessionTypeLabel(selected),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: _getSessionTypeColor(selected),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  SliderTheme(
                    data: SliderTheme.of(ctx).copyWith(
                      trackHeight: 6,
                      activeTrackColor: wm.brand,
                      inactiveTrackColor: wm.bgMuted,
                      thumbColor: wm.brand,
                      thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 10,
                        elevation: 3,
                      ),
                      overlayColor: wm.brand.withValues(alpha: 0.18),
                      overlayShape: const RoundSliderOverlayShape(
                        overlayRadius: 20,
                      ),
                    ),
                    child: Slider(
                      value: selected.toDouble(),
                      min: 5,
                      max: 120,
                      divisions: 23,
                      onChanged: (v) {
                        final rounded = v.round();
                        if (rounded != selected) {
                          HapticFeedback.selectionClick();
                          setDialogState(() => selected = rounded);
                        }
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '5m sprint',
                          style: TextStyle(
                            fontSize: 11,
                            color: wm.textFaint,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '120m deep',
                          style: TextStyle(
                            fontSize: 11,
                            color: wm.textFaint,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [15, 25, 45, 60, 90].map((m) {
                      final active = selected == m;
                      return GestureDetector(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setDialogState(() => selected = m);
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: active ? wm.brand : wm.bgMuted,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: active ? wm.brand : wm.border,
                              width: 1.2,
                            ),
                            boxShadow: active
                                ? [
                                    BoxShadow(
                                      color: wm.brand.withValues(alpha: 0.30),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (active) ...[
                                const Icon(
                                  Icons.check_rounded,
                                  color: Colors.white,
                                  size: 14,
                                ),
                                const SizedBox(width: 4),
                              ],
                              Text(
                                '${m}m',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: active
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                  color: active
                                      ? Colors.white
                                      : wm.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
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
                  label: 'Set Duration',
                  palette: WorkMindModalPalette.brand,
                  onTap: () {
                    HapticFeedback.lightImpact();
                    _setCustomMinutes(selected);
                    Navigator.pop(ctx);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showTaskPicker() {
    showWorkMindModalCard<void>(
      context,
      barrierLabel: 'Select Focus Target',
      builder: (ctx) => ListenableBuilder(
        listenable: widget.state,
        builder: (ctx, _) {
          final pendingTasks = widget.state.tasks
              .where((t) => !t.completed)
              .toList();
          return WorkMindModalCard(
            badgeLabel: 'FOCUS TARGET',
            title: 'Select Focus Target',
            subtitle: 'Pick a task to focus on during this block',
            icon: Icons.track_changes_rounded,
            palette: WorkMindModalPalette.brand,
            maxWidth: 400,
            scrollableBody: false,
            body: pendingTasks.isEmpty
                ? Builder(
                    builder: (emptyCtx) {
                      final wm = emptyCtx.wm;
                      return Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: wm.subtleDecoration(radius: 18),
                        child: Text(
                          'No pending tasks found.\nTake a mindful break!',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13.5,
                            color: wm.textMuted,
                            height: 1.45,
                          ),
                        ),
                      );
                    },
                  )
                : ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.sizeOf(ctx).height * 0.40,
                    ),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: pendingTasks.length + 1,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (ctx, index) {
                        if (index == 0) {
                          final isNone = _selectedTaskId == -1;
                          return _FocusTargetOptionCard(
                            icon: Icons.self_improvement_rounded,
                            title: 'Mindful Flow / No Task',
                            subtitle: 'Open-ended focus without targeting a specific task',
                            selected: isNone,
                            onTap: () {
                              widget.state.focus.selectTask(-1);
                              Navigator.pop(ctx);
                            },
                          );
                        }
                        final task = pendingTasks[index - 1];
                        final isSelected = task.id == _selectedTaskId;
                        return _FocusTargetOptionCard(
                          icon: Icons.task_alt_rounded,
                          title: task.title,
                          subtitle:
                              '${task.category.isNotEmpty ? task.category : "General"} • ${task.priority.toUpperCase()} priority',
                          selected: isSelected,
                          onTap: () {
                            widget.state.focus.selectTask(task.id);
                            Navigator.pop(ctx);
                          },
                        );
                      },
                    ),
                  ),
            footer: WorkMindSecondaryButton(
              label: 'Close',
              onTap: () => Navigator.pop(ctx),
            ),
          );
        },
      ),
    );
  }

  void _showFinishedDialog(String? completedMode) {
    final wasFocus = completedMode == 'work' || completedMode == 'flow';
    final palette = wasFocus
        ? WorkMindModalPalette.warning
        : WorkMindModalPalette.success;
    showWorkMindModalCard<void>(
      context,
      barrierLabel: wasFocus ? 'Focus Session Complete' : 'Break Finished',
      builder: (ctx) => WorkMindModalCard(
        badgeLabel: wasFocus ? 'SESSION COMPLETE' : 'BREAK FINISHED',
        title: wasFocus ? '🎉 Focus Session Complete!' : '☕ Break Finished!',
        subtitle: wasFocus
            ? 'Incredible focus! Take a short 5-minute break to hydrate, stretch, and let your mind recharge.'
            : 'Break time is over. Ready to dive into another high-value deep work block?',
        icon: wasFocus ? Icons.emoji_events_rounded : Icons.coffee_rounded,
        palette: palette,
        showSparkles: wasFocus,
        maxWidth: 360,
        footer: WorkMindGradientButton(
          label: wasFocus ? 'Take Break (5m)' : 'Start Next Focus',
          palette: palette,
          onTap: () {
            HapticFeedback.lightImpact();
            Navigator.pop(ctx);
            if (wasFocus) {
              _setMode('short_break');
            } else {
              _setMode('work');
            }
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.state.focus.loading) {
      return const FocusLoadingSkeleton();
    }
    if (_isZenMode) {
      return _buildZenMode();
    }

    final pendingTasks = widget.state.tasks.where((t) => !t.completed).toList();
    final selectedTask = _selectedTaskId == -1
        ? null
        : (_selectedTaskId != null
              ? pendingTasks
                    .where((task) => task.id == _selectedTaskId)
                    .firstOrNull
              : pendingTasks.firstOrNull);

    final wm = context.wm;
    final displaySeconds = _isFlowMode ? _flowSeconds : _remainingSeconds;
    final minutes = (displaySeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (displaySeconds % 60).toString().padLeft(2, '0');

    final progress = _isFlowMode
        ? 1.0
        : (_totalSeconds > 0
              ? (_totalSeconds - _remainingSeconds) / _totalSeconds
              : 0.0);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 6),
          // 1. Top Bar: Badge & Actions
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: wm.brandSoftBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedBuilder(
                      animation: _pulseController,
                      builder: (context, _) => Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: _isRunning ? _currentModeColor : wm.brand,
                          shape: BoxShape.circle,
                          boxShadow: _isRunning
                              ? [
                                  BoxShadow(
                                    color: _currentModeColor.withValues(
                                      alpha: _pulseController.value * 0.8,
                                    ),
                                    blurRadius: 6,
                                    spreadRadius: 1,
                                  ),
                                ]
                              : null,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'DEEP WORK & TIMER',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: wm.brandForeground,
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(
                      CupertinoIcons.slider_horizontal_3,
                      size: 19,
                    ),
                    tooltip: 'Adjust Duration',
                    style: IconButton.styleFrom(
                      foregroundColor: wm.textSecondary,
                      backgroundColor: wm.bgElevated,
                      padding: const EdgeInsets.all(7),
                      minimumSize: const Size(38, 38),
                      side: BorderSide(color: wm.border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _showCustomDurationDialog,
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(CupertinoIcons.fullscreen, size: 19),
                    tooltip: 'Zen Mode',
                    style: IconButton.styleFrom(
                      foregroundColor: wm.brandForeground,
                      backgroundColor: wm.brandSoftBg,
                      padding: const EdgeInsets.all(7),
                      minimumSize: const Size(38, 38),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      setState(() => _isZenMode = true);
                    },
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Focus Session',
            style: TextStyle(
              fontSize: 27,
              fontWeight: FontWeight.w800,
              color: wm.textPrimary,
              letterSpacing: -0.6,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Stay in the zone with interval timers & deep flow tools',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w400,
              color: wm.textMuted,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 18),

          // 2. iOS-style Sliding Capsule Segmented Control
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: wm.bgMuted,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: wm.border, width: 1.0),
            ),
            child: Row(
              children: [
                _buildModeTab('work', 'Focus (${_session.workMinutes}m)'),
                _buildModeTab('short_break', 'Short (5m)'),
                _buildModeTab('long_break', 'Long (15m)'),
                _buildModeTab('flow', 'Flow ⏱'),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 3. Quick Preset Pills (for Work Mode)
          if (_mode == 'work') ...[
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: [
                  Text(
                    'Presets: ',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: wm.textMuted,
                    ),
                  ),
                  const SizedBox(width: 4),
                  _buildPresetChip(15, 'Sprint', Icons.bolt_rounded),
                  _buildPresetChip(25, 'Pomodoro', Icons.timer_rounded),
                  _buildPresetChip(45, 'Deep Work', Icons.psychology_rounded),
                  _buildPresetChip(
                    60,
                    'Ultradian',
                    Icons.local_fire_department_rounded,
                  ),
                  ActionChip(
                    avatar: Icon(
                      Icons.tune_rounded,
                      size: 14,
                      color: wm.brandForeground,
                    ),
                    label: const Text('Custom'),
                    labelStyle: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: wm.brandForeground,
                    ),
                    backgroundColor: wm.bgElevated,
                    side: BorderSide(color: wm.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    onPressed: _showCustomDurationDialog,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ] else
            const SizedBox(height: 10),

          // 4. Hero Apple-style Circular Countdown Dial
          Center(
            child: SizedBox(
              width: 260,
              height: 260,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Outer Glow & Shadow
                  AnimatedBuilder(
                    animation: _pulseController,
                    builder: (context, child) {
                      final glowVal = _isRunning ? _pulseController.value : 0.0;
                      return Container(
                        width: 240,
                        height: 240,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: wm.bgElevated,
                          border: Border.all(
                            color: wm.isDark ? wm.border : Colors.transparent,
                            width: 1.2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: _currentModeColor.withValues(
                                alpha:
                                    (wm.isDark ? 0.16 : 0.08) +
                                    (glowVal * 0.14),
                              ),
                              blurRadius: 36 + (glowVal * 12),
                              spreadRadius: glowVal * 4,
                              offset: const Offset(0, 8),
                            ),
                            BoxShadow(
                              color: wm.cardShadowColor.withValues(
                                alpha: wm.shadowOpacity,
                              ),
                              blurRadius: 12,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                      );
                    },
                  ),

                  // Circular Progress Indicator Ring
                  SizedBox(
                    width: 226,
                    height: 226,
                    child: _isFlowMode
                        ? AnimatedBuilder(
                            animation: _pulseController,
                            builder: (context, _) => CircularProgressIndicator(
                              value: null,
                              strokeWidth: 10,
                              strokeCap: StrokeCap.round,
                              backgroundColor: _modeTintBg(wm),
                              valueColor: AlwaysStoppedAnimation(
                                _currentModeColor,
                              ),
                            ),
                          )
                        : CircularProgressIndicator(
                            value: progress,
                            strokeWidth: 10,
                            strokeCap: StrokeCap.round,
                            backgroundColor: _modeTintBg(wm),
                            valueColor: AlwaysStoppedAnimation(
                              _currentModeColor,
                            ),
                          ),
                  ),

                  // Center Time & Mode Information
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Status Pill Badge
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: _modeTintBg(wm),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: _isRunning
                                    ? const Color(0xFF10B981)
                                    : wm.textFaint,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              _isRunning
                                  ? (_mode == 'work' ? 'FOCUSING' : 'RESTING')
                                  : 'PAUSED',
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.6,
                                color: _currentModeColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '$minutes:$seconds',
                        style: TextStyle(
                          fontSize: 50,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -1.2,
                          color: wm.textPrimary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _modeTitle,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: wm.textMuted,
                        ),
                      ),
                      if (!_isFlowMode) ...[
                        const SizedBox(height: 8),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _buildMicroAdjustButton(
                              '-5m',
                              () => _adjustMinutes(-5),
                            ),
                            const SizedBox(width: 8),
                            _buildMicroAdjustButton(
                              '+5m',
                              () => _adjustMinutes(5),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 22),

          // 5. Tactile iPhone Action Buttons (Play/Pause/Reset) - Perfectly Centered
          Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Reset Button (iOS circular frosted glass)
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: wm.bgElevated,
                      shape: BoxShape.circle,
                      border: Border.all(color: wm.border, width: 1.2),
                      boxShadow: wm.softShadow,
                    ),
                    child: IconButton(
                      onPressed: _resetTimer,
                      iconSize: 22,
                      color: wm.textSecondary,
                      icon: const Icon(
                        CupertinoIcons.arrow_counterclockwise,
                        size: 20,
                      ),
                      tooltip: 'Reset timer',
                    ),
                  ),
                  const SizedBox(width: 16),

                  // Hero Capsule Action Button (Apple iOS Style)
                  Container(
                    height: 56,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: _isRunning
                            ? [const Color(0xFFF59E0B), const Color(0xFFD97706)]
                            : (_mode == 'work'
                                  ? [
                                      const Color(0xFF6366F1),
                                      const Color(0xFF4F46E5),
                                    ]
                                  : (_mode == 'flow'
                                        ? [
                                            const Color(0xFFF59E0B),
                                            const Color(0xFFD97706),
                                          ]
                                        : [
                                            const Color(0xFF10B981),
                                            const Color(0xFF059669),
                                          ])),
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(100),
                      boxShadow: [
                        BoxShadow(
                          color:
                              (_isRunning
                                      ? const Color(0xFFF59E0B)
                                      : _currentModeColor)
                                  .withValues(alpha: 0.38),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: ElevatedButton.icon(
                      onPressed: _isRunning ? _pauseTimer : _startTimer,
                      icon: Icon(
                        _isRunning
                            ? CupertinoIcons.pause_fill
                            : CupertinoIcons.play_fill,
                        size: 21,
                        color: Colors.white,
                      ),
                      label: Text(
                        _isRunning
                            ? 'Pause'
                            : (_mode == 'work'
                                  ? 'Start Focus'
                                  : (_mode == 'flow'
                                        ? 'Start Flow'
                                        : 'Start Break')),
                        style: const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: 0.3,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 36,
                          vertical: 15,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(100),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),

                  // Skip / Finish Early Button (iOS circular frosted glass)
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: wm.bgElevated,
                      shape: BoxShape.circle,
                      border: Border.all(color: wm.border, width: 1.2),
                      boxShadow: wm.softShadow,
                    ),
                    child: IconButton(
                      onPressed: () {
                        HapticFeedback.mediumImpact();
                        _session.finishSessionEarly();
                      },
                      iconSize: 22,
                      color: wm.textSecondary,
                      icon: const Icon(
                        CupertinoIcons.forward_end_fill,
                        size: 19,
                      ),
                      tooltip: 'Finish / Skip interval',
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // 6. Target Focus Task Card (Integrated iOS Reminders Anchor)
          _buildTargetTaskCard(selectedTask, pendingTasks),
          const SizedBox(height: 20),

          // 7. Brain Dump & Distraction Pad (iOS Quick Notes Tool)
          _buildBrainDumpCard(),
          const SizedBox(height: 20),

          // 8. Daily Focus Target & Activity Stats (Apple Fitness Style)
          _buildDailyGoalsCard(),
          const SizedBox(height: 20),

          // 9. Motivational Quote Card
          _buildMotivationalQuoteCard(),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}
