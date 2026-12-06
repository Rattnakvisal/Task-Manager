part of 'task_editor.dart';

extension _TaskEditorSelectors on _TaskEditorState {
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
                _updateView(() {
                  _priority = opt.id;
                  _dirty = true;
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 8,
                ),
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
                          : wm.cardShadowColor.withValues(
                              alpha: wm.shadowOpacity,
                            ),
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
                        gradient: active
                            ? LinearGradient(colors: opt.gradient)
                            : null,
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
        _updateView(() {
          _status = newStatus;
          _dirty = true;
        });
      },
    );
  }

  // 4. Schedule & Dates Card
}
