part of 'focus_view.dart';

extension _FocusDailyGoals on _FocusViewState {
  void _showDailyGoalDialog() {
    var goal = _session.dailyGoalSessions;
    showWorkMindModalCard<void>(
      context,
      barrierLabel: 'Daily Focus Target',
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final wm = ctx.wm;
          return WorkMindModalCard(
            badgeLabel: 'DAILY TARGET',
            title: 'Daily Focus Target',
            subtitle: 'Set how many Pomodoro sessions you want each day',
            icon: Icons.track_changes_rounded,
            palette: WorkMindModalPalette.success,
            maxWidth: 380,
            body: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 14,
                    horizontal: 20,
                  ),
                  decoration: wm.subtleDecoration(radius: 20, borderWidth: 1.2),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 220),
                            transitionBuilder: (child, anim) => FadeTransition(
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
                              '$goal',
                              key: ValueKey<int>(goal),
                              style: TextStyle(
                                fontSize: 44,
                                fontWeight: FontWeight.w900,
                                color: wm.successFg,
                                letterSpacing: -1.0,
                                height: 1.0,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'BLOCKS / DAY',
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
                      Text(
                        '≈ ${(goal * _session.workMinutes / 60).toStringAsFixed(1)} hours of deep focus',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: wm.successFg,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                SliderTheme(
                  data: SliderTheme.of(ctx).copyWith(
                    trackHeight: 6,
                    activeTrackColor: const Color(0xFF10B981),
                    inactiveTrackColor: wm.bgMuted,
                    thumbColor: const Color(0xFF10B981),
                    thumbShape: const RoundSliderThumbShape(
                      enabledThumbRadius: 10,
                    ),
                    overlayColor: const Color(0xFF10B981)
                        .withValues(alpha: 0.18),
                  ),
                  child: Slider(
                    value: goal.toDouble(),
                    min: 1,
                    max: 24,
                    divisions: 23,
                    onChanged: (v) {
                      final rounded = v.round();
                      if (rounded != goal) {
                        HapticFeedback.selectionClick();
                        setDialogState(() => goal = rounded);
                      }
                    },
                  ),
                ),
              ],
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
                    label: 'Save Target',
                    palette: WorkMindModalPalette.success,
                    onTap: () {
                      HapticFeedback.lightImpact();
                      unawaited(widget.state.updateDailyFocusTarget(goal));
                      Navigator.pop(ctx);
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // Daily Goals & Productivity Stats Card
  Widget _buildDailyGoalsCard() {
    final wm = context.wm;
    final dailyGoal = _session.dailyGoalSessions;
    final completed = math.max(
      _session.completedSessions,
      widget.state.syncedFocusSessionsToday,
    );
    final progress = (completed / dailyGoal.clamp(1, 24)).clamp(0.0, 1.0);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: wm.cardDecoration(radius: 22, borderWidth: 1.2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: wm.successBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.emoji_events_rounded,
                        color: wm.successFg,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'DAILY FOCUS TARGET',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                              color: wm.textMuted,
                            ),
                          ),
                          Text(
                            'Consistency builds mastery',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: wm.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: _showDailyGoalDialog,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: wm.brandSoftBg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '$completed / $dailyGoal Blocks',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: wm.brandForeground,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Visual Pomodoro Tomato / Dot Indicators
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: List.generate(dailyGoal, (index) {
              final done = index < completed;
              final boxWidth = dailyGoal <= 4
                  ? 64.0
                  : (dailyGoal <= 6 ? 44.0 : 38.0);
              return Container(
                width: boxWidth,
                height: 38,
                decoration: BoxDecoration(
                  color: done ? wm.brand : wm.bgMuted,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: done ? wm.brand : wm.border),
                ),
                child: Center(
                  child: Icon(
                    done ? Icons.check_rounded : Icons.timer_outlined,
                    size: 18,
                    color: done ? Colors.white : wm.textFaint,
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 14),

          // Linear Progress Bar
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: wm.bgMuted,
              valueColor: AlwaysStoppedAnimation(wm.brand),
            ),
          ),
          const SizedBox(height: 16),

          // Stats Metric Row
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  'Sessions finished',
                  '${_session.completedSessions}',
                  Icons.check_circle_outline_rounded,
                  wm.successFg,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  'Focus time today',
                  '${_session.completedMinutes}m',
                  Icons.timer_outlined,
                  wm.brandForeground,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Motivational Quote Card
}
