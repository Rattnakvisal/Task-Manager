part of 'task_detail_screen.dart';

extension _TaskDetailChecklist on _TaskDetailScreenState {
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
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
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
                  ),
                  const SizedBox(width: 10),
                  InkWell(
                    onTap: (busy || _aiBreakingDown)
                        ? null
                        : () => _runAiBreakdown(current),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: wm.violetBg,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: wm.violetBorder, width: 0.9),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_aiBreakingDown)
                            SizedBox(
                              width: 11,
                              height: 11,
                              child: CircularProgressIndicator(
                                strokeWidth: 1.8,
                                color: wm.violetFg,
                              ),
                            )
                          else
                            Icon(
                              CupertinoIcons.sparkles,
                              size: 12,
                              color: wm.violetFg,
                            ),
                          const SizedBox(width: 4),
                          Text(
                            'AI',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: wm.violetFg,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Checklist Filter Pills (All / Remaining / Done)
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: wm.bgMuted,
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: wm.border),
                ),
                child: Row(
                  children: [
                    for (final entry in [
                      ('all', 'All ($totalSteps)'),
                      ('remaining', 'Remaining (${totalSteps - completedSteps})'),
                      ('done', 'Done ($completedSteps)'),
                    ])
                      Expanded(
                        child: InkWell(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            _updateDetail(() => _checklistFilter = entry.$1);
                          },
                          borderRadius: BorderRadius.circular(8),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            decoration: BoxDecoration(
                              color: _checklistFilter == entry.$1
                                  ? wm.bgElevated
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              entry.$2,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: _checklistFilter == entry.$1
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                                color: _checklistFilter == entry.$1
                                    ? wm.brandForeground
                                    : wm.textMuted,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Builder(
                builder: (context) {
                  final visibleSubtasks = [
                    for (var i = 0; i < current.subtasks.length; i++)
                      if (_checklistFilter == 'all' ||
                          (_checklistFilter == 'remaining' &&
                              current.subtasks[i]['completed'] != true) ||
                          (_checklistFilter == 'done' &&
                              current.subtasks[i]['completed'] == true))
                        (index: i, step: current.subtasks[i]),
                  ];
                  if (visibleSubtasks.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Center(
                        child: Text(
                          _checklistFilter == 'done'
                              ? 'No completed steps yet.'
                              : 'All checklist steps are complete!',
                          style: TextStyle(fontSize: 12.5, color: wm.textMuted),
                        ),
                      ),
                    );
                  }
                  return TaskChecklistSection(
                    subtasks: [for (final item in visibleSubtasks) item.step],
                    initiallyExpanded: true,
                    onToggleSubtask: (filteredIdx) {
                      if (!busy) {
                        final origIdx = visibleSubtasks[filteredIdx].index;
                        _runAction(
                          () => widget.state.toggleSubtask(current, origIdx),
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
                        : (filteredIdx, pointIndex) => _runAction(
                            () => widget.state.toggleSubPoint(
                              current,
                              visibleSubtasks[filteredIdx].index,
                              pointIndex,
                            ),
                          ),
                  );
                },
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
                    icon: const Icon(
                      CupertinoIcons.slider_horizontal_3,
                      size: 14,
                    ),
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
}
