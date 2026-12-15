part of 'task_detail_screen.dart';

extension _TaskDetailHero on _TaskDetailScreenState {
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
                      statusColors.tintBg.withValues(
                        alpha: isDark ? 0.55 : 0.9,
                      ),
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
                          // Interactive Priority Badge (tap to open dropdown)
                          Builder(
                            builder: (anchorCtx) => InkWell(
                              onTap: busy
                                  ? null
                                  : () => _showPriorityPicker(anchorCtx, current),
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
                          ),
                          if (catName.isNotEmpty)
                            Builder(
                              builder: (anchorCtx) => InkWell(
                                onTap: busy
                                    ? null
                                    : () =>
                                          _showCategoryPicker(anchorCtx, current),
                                borderRadius: BorderRadius.circular(999),
                              child: Container(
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
                                    const SizedBox(width: 3),
                                    Icon(
                                      CupertinoIcons.chevron_down,
                                      size: 9.5,
                                      color: wm.categoryFg(catName),
                                    ),
                                  ],
                                ),
                              ),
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
                              icon:
                                  CupertinoIcons.exclamationmark_triangle_fill,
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
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: SelectableText(
                            current.title,
                            style: TextStyle(
                              fontSize: 22.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.55,
                              height: 1.24,
                              decoration: isDone
                                  ? TextDecoration.lineThrough
                                  : null,
                              color: isDone ? wm.textFaint : wm.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Tooltip(
                          message: 'Rename title',
                          child: InkWell(
                            onTap: busy
                                ? null
                                : () => _showRenameDialog(current),
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: wm.bgSubtle,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: wm.border),
                              ),
                              child: Icon(
                                CupertinoIcons.pencil,
                                size: 14,
                                color: wm.textMuted,
                              ),
                            ),
                          ),
                        ),
                      ],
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
                                  colors: [
                                    Color(0xFF4F46E5),
                                    Color(0xFF7C3AED),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(
                                      0xFF4F46E5,
                                    ).withValues(alpha: isDark ? 0.35 : 0.24),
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
}
