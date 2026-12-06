part of 'task_editor.dart';

extension _TaskEditorChecklist on _TaskEditorState {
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
                  color: allDone ? wm.successFg : wm.brandSoftBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  allDone
                      ? Icons.check_circle_rounded
                      : Icons.checklist_rounded,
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
                            color: allDone ? wm.successFg : wm.textPrimary,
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
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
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
                    style: TextStyle(fontSize: 12, color: wm.textFaint),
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
                    .map(
                      (p) => p is Map
                          ? Map<String, dynamic>.from(p)
                          : {'title': '$p', 'completed': false},
                    )
                    .toList();
                final isAddingPoint = _activeSubPointInputs.contains(i);

                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isStepDone
                        ? (stepWm.isDark
                              ? stepWm.successBg.withValues(alpha: 0.45)
                              : const Color(0xFFF9FBF9))
                        : stepWm.bgSubtle,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isStepDone ? stepWm.successBorder : stepWm.border,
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
                              _updateView(() {
                                if (isAddingPoint) {
                                  _activeSubPointInputs.remove(i);
                                } else {
                                  _activeSubPointInputs.add(i);
                                }
                              });
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 4,
                              ),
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
                            constraints: const BoxConstraints(
                              minWidth: 28,
                              minHeight: 28,
                            ),
                            icon: Icon(
                              Icons.close_rounded,
                              size: 17,
                              color: stepWm.textFaint,
                            ),
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              _updateView(() {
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
                          margin: const EdgeInsets.only(
                            left: 11,
                            top: 6,
                            bottom: 2,
                          ),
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
                              for (
                                var pIdx = 0;
                                pIdx < points.length;
                                pIdx++
                              ) ...[
                                Builder(
                                  builder: (context) {
                                    final ptWm = context.wm;
                                    final isPtDone =
                                        points[pIdx]['completed'] == true;
                                    return Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 3,
                                      ),
                                      child: Row(
                                        children: [
                                          // Mini Circular Checkbox (iOS Style)
                                          GestureDetector(
                                            behavior: HitTestBehavior.opaque,
                                            onTap: () =>
                                                _toggleSubPoint(i, pIdx),
                                            child: AnimatedContainer(
                                              duration: const Duration(
                                                milliseconds: 160,
                                              ),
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
                                              onTap: () =>
                                                  _toggleSubPoint(i, pIdx),
                                              child: Text(
                                                '${points[pIdx]['title'] ?? ''}',
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w500,
                                                  decoration: isPtDone
                                                      ? TextDecoration
                                                            .lineThrough
                                                      : null,
                                                  decorationColor:
                                                      ptWm.textMuted,
                                                  color: isPtDone
                                                      ? ptWm.textMuted
                                                      : ptWm.textSecondary,
                                                ),
                                              ),
                                            ),
                                          ),

                                          // Remove sub-point
                                          InkWell(
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                            onTap: () =>
                                                _removeSubPoint(i, pIdx),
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
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: stepWm.bgElevated,
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          border: Border.all(
                                            color: stepWm.inputBorder,
                                          ),
                                        ),
                                        child: TextField(
                                          controller: _getPointController(i),
                                          onSubmitted: (_) => _addSubPoint(i),
                                          textCapitalization:
                                              TextCapitalization.sentences,
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: stepWm.textPrimary,
                                          ),
                                          decoration: InputDecoration(
                                            hintText:
                                                'Add detail or sub-point...',
                                            hintStyle: TextStyle(
                                              fontSize: 12.5,
                                              color: stepWm.textFaint,
                                            ),
                                            border: InputBorder.none,
                                            enabledBorder: InputBorder.none,
                                            focusedBorder: InputBorder.none,
                                            isDense: true,
                                            contentPadding:
                                                const EdgeInsets.symmetric(
                                                  vertical: 6,
                                                ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    BouncingInteractive(
                                      scaleFactor: 0.92,
                                      onTap: () => _addSubPoint(i),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 11,
                                          vertical: 7,
                                        ),
                                        decoration: BoxDecoration(
                                          color: stepWm.brand,
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: stepWm.brand.withValues(
                                                alpha: 0.28,
                                              ),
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
                _updateView(() {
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
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: wm.bgSubtle,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: wm.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.add_rounded,
                      size: 13,
                      color: wm.brandForeground,
                    ),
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 7,
                  ),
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
}
