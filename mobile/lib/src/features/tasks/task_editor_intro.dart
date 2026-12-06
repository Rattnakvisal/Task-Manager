part of 'task_editor.dart';

extension _TaskEditorIntro on _TaskEditorState {
  Widget _buildFormModeBanner() {
    final wm = context.wm;
    final isNew = widget.task == null;
    final statusStyle = TaskStatusStyle.themed(_status, wm);
    final priorityColor = wm.priorityFg(_priority);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: wm.isDark
              ? [wm.bgElevated, wm.brandSoftBg]
              : const [Color(0xFFEEF2FF), Color(0xFFF5F3FF)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: wm.brandSoftBorder),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: _dirty ? wm.warningFg : wm.brandForeground,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  isNew ? 'PLANNING NEW TASK' : 'EDITING #${widget.task!.id}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.9,
                    color: wm.brandForeground,
                  ),
                ),
              ),
            ],
          ),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: wm.bgElevated,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: priorityColor.withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  '${_priority[0].toUpperCase()}${_priority.substring(1)}',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: priorityColor,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: statusStyle.bgColor,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: statusStyle.borderColor),
                ),
                child: Text(
                  statusStyle.label,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: statusStyle.color,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // 1. Hero Card: Title & Notes
  Widget _buildHeroCard() {
    final wm = context.wm;
    return _customCard(
      padding: const EdgeInsets.all(18),
      children: [
        Row(
          children: [
            Icon(Icons.title_rounded, size: 14, color: wm.brandForeground),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'TASK TITLE *',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.9,
                  color: wm.textMuted,
                ),
              ),
            ),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _title,
              builder: (_, value, _) => Text(
                '${value.text.length}/255',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: wm.textFaint,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 2),
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: _priority == 'high'
                      ? const [Color(0xFFEF4444), Color(0xFFDC2626)]
                      : _priority == 'low'
                      ? const [Color(0xFF10B981), Color(0xFF059669)]
                      : const [_TaskEditorState.brandPurple, Color(0xFF4F46E5)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color:
                        (_priority == 'high'
                                ? const Color(0xFFDC2626)
                                : wm.brand)
                            .withValues(alpha: 0.25),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: const Icon(
                Icons.edit_note_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: ValueListenableBuilder<TextEditingValue>(
                valueListenable: _title,
                builder: (_, value, _) => TextFormField(
                  controller: _title,
                  maxLength: 255,
                  textCapitalization: TextCapitalization.sentences,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: wm.textPrimary,
                    letterSpacing: -0.35,
                  ),
                  decoration: InputDecoration(
                    hintText: 'What needs to get done?',
                    hintStyle: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w400,
                      color: wm.textFaint,
                    ),
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                    counterText: '',
                    suffixIcon: value.text.isNotEmpty
                        ? IconButton(
                            icon: Icon(
                              Icons.cancel_rounded,
                              size: 18,
                              color: wm.textFaint,
                            ),
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              _updateView(() {
                                _title.clear();
                                _dirty = true;
                              });
                            },
                          )
                        : null,
                  ),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Please give your task a title.'
                      : null,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ActionChip(
              onPressed: (_aiBusy || _busy) ? null : _runAiParse,
              avatar: Icon(
                CupertinoIcons.wand_stars,
                size: 15,
                color: wm.violetFg,
              ),
              backgroundColor: wm.violetBg,
              side: BorderSide(color: wm.violetBorder),
              label: Text(
                wmText(widget.state.isKhmer, 'AI Parse', 'វិភាគ AI'),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: wm.violetFg,
                ),
              ),
            ),
            ActionChip(
              onPressed: (_aiBusy || _busy) ? null : _runAiBreakdown,
              avatar: _aiBusy
                  ? SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation(wm.brandForeground),
                      ),
                    )
                  : Icon(
                      CupertinoIcons.sparkles,
                      size: 15,
                      color: wm.brandForeground,
                    ),
              backgroundColor: wm.brandSoftBg,
              side: BorderSide(color: wm.brandSoftBorder),
              label: Text(
                wmText(widget.state.isKhmer, 'AI Breakdown', 'បំបែកជំហាន AI'),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: wm.brandForeground,
                ),
              ),
            ),
          ],
        ),
        if (_aiSummary != null && _aiSummary!.trim().isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: wm.brandSoftBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: wm.brandSoftBorder),
            ),
            child: Text(
              _aiSummary!,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: wm.brandForeground,
              ),
            ),
          ),
        ],
        const SizedBox(height: 14),
        Divider(height: 1, thickness: 1, color: wm.divider),
        const SizedBox(height: 12),
        Text(
          'DESCRIPTION & NOTES',
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.9,
            color: wm.textMuted,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: wm.inputFill,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: wm.inputBorder),
          ),
          child: TextFormField(
            controller: _description,
            minLines: 2,
            maxLines: 6,
            style: TextStyle(fontSize: 14, color: wm.textPrimary, height: 1.45),
            decoration: InputDecoration(
              hintText: 'Add notes, goals, links, or execution context...',
              hintStyle: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w400,
                color: wm.textFaint,
              ),
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 8),
            ),
          ),
        ),
      ],
    );
  }

  // 2. Priority Selector (1-Tap Segmented Chips with Tactile Bounce)
}
