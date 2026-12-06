part of 'task_editor.dart';

extension _TaskEditorSchedule on _TaskEditorState {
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
                  _updateView(() {
                    _dueDate = null;
                    _dirty = true;
                  });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: wm.dangerBg,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: wm.dangerBorder.withValues(alpha: 0.5),
                    ),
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
          onClear: () => _updateView(() {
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
          onClear: () => _updateView(() {
            _endDate = null;
            _dirty = true;
          }),
        ),
      ],
    );
  }

  Widget _quickDateChip(
    String label,
    VoidCallback onTap, {
    bool isSelected = false,
  }) {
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
          border: Border.all(color: isSelected ? wm.brand : wm.border),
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
                      fontWeight: date == null
                          ? FontWeight.w400
                          : FontWeight.w600,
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
                    date == null
                        ? 'Set Date'
                        : DateFormat('MMM d, yyyy').format(date),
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
                  child: Icon(
                    Icons.close_rounded,
                    size: 16,
                    color: wm.textMuted,
                  ),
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
}
