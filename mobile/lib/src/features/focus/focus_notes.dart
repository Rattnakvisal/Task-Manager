part of 'focus_view.dart';

extension _FocusNotes on _FocusViewState {
  Widget _buildBrainDumpCard() {
    final wm = context.wm;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: wm.cardDecoration(radius: 22, borderWidth: 1.2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: wm.warningBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.lightbulb_outline_rounded,
                  color: wm.warningFg,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'BRAIN DUMP & DISTRACTION PAD',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                        color: wm.textMuted,
                      ),
                    ),
                    Text(
                      'Capture stray thoughts without breaking flow',
                      style: TextStyle(fontSize: 12.5, color: wm.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _scratchpadController,
                  focusNode: _scratchpadFocusNode,
                  onSubmitted: (_) => _addDistractionNote(),
                  style: TextStyle(fontSize: 13.5, color: wm.textPrimary),
                  decoration: InputDecoration(
                    hintText: 'Quick idea, to-do, or stray thought…',
                    hintStyle: TextStyle(fontSize: 13, color: wm.textFaint),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    filled: true,
                    fillColor: wm.bgSubtle,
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
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: wm.isDark
                      ? wm.brand
                      : const Color(0xFF1B1D28),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  minimumSize: const Size(46, 46),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: _addDistractionNote,
                child: const Icon(Icons.add_rounded, size: 20),
              ),
            ],
          ),
          if (_distractionNotes.isNotEmpty) ...[
            const SizedBox(height: 12),
            ..._distractionNotes.map(
              (note) => Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: wm.subtleDecoration(radius: 12),
                child: Row(
                  children: [
                    Icon(Icons.circle, size: 6, color: wm.textFaint),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        note,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: wm.textSecondary,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        Icons.add_task_rounded,
                        size: 18,
                        color: wm.brandForeground,
                      ),
                      tooltip: 'Convert to Task',
                      onPressed: _convertingNotes.contains(note)
                          ? null
                          : () => _convertNoteToTask(note),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                    const SizedBox(width: 10),
                    IconButton(
                      icon: Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: wm.textFaint,
                      ),
                      tooltip: 'Dismiss',
                      onPressed: _convertingNotes.contains(note)
                          ? null
                          : () => widget.state.focus.removeNote(note),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
