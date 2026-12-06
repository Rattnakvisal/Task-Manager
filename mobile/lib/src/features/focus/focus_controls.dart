part of 'focus_view.dart';

extension _FocusControls on _FocusViewState {
  Widget _buildMicroAdjustButton(String label, VoidCallback onTap) {
    final wm = context.wm;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: wm.bgMuted,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: wm.border, width: 1.0),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: wm.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildModeTab(String modeKey, String label) {
    final wm = context.wm;
    final active = _mode == modeKey;
    return Expanded(
      child: GestureDetector(
        onTap: () => _setMode(modeKey),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 2),
          decoration: BoxDecoration(
            color: active ? wm.bgElevated : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: active && wm.isDark ? Border.all(color: wm.border) : null,
            boxShadow: active
                ? [
                    BoxShadow(
                      color: wm.cardShadowColor.withValues(
                        alpha: wm.isDark ? 0.25 : 0.08,
                      ),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                  color: active ? _currentModeColor : wm.textMuted,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPresetChip(int minutes, String label, IconData icon) {
    final wm = context.wm;
    final active = _session.workMinutes == minutes;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        avatar: Icon(
          icon,
          size: 14,
          color: active ? Colors.white : wm.textMuted,
        ),
        label: Text('$minutes min ($label)'),
        selected: active,
        selectedColor: wm.brand,
        labelStyle: TextStyle(
          fontSize: 11,
          fontWeight: active ? FontWeight.w700 : FontWeight.w500,
          color: active ? Colors.white : wm.textSecondary,
        ),
        backgroundColor: wm.bgElevated,
        side: BorderSide(color: active ? wm.brand : wm.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        onSelected: (_) => _setCustomMinutes(minutes),
      ),
    );
  }

  // Target Focus Task Card
}
