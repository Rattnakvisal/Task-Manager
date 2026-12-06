part of 'task_editor.dart';

extension _TaskEditorFooter on _TaskEditorState {
  Widget _buildPreferencesCard() {
    final wm = context.wm;
    return _customCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      children: [
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          secondary: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: wm.warningBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: wm.warningBorder.withValues(alpha: 0.5),
              ),
            ),
            child: Icon(Icons.push_pin_rounded, color: wm.warningFg, size: 18),
          ),
          title: Text(
            'Pin this task',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: wm.textPrimary,
            ),
          ),
          subtitle: Text(
            'Keeps this task at the top of your lists',
            style: TextStyle(fontSize: 12, color: wm.textMuted),
          ),
          activeTrackColor: wm.brand,
          value: _pinned,
          onChanged: (v) {
            HapticFeedback.selectionClick();
            _updateView(() {
              _pinned = v;
              _dirty = true;
            });
          },
        ),
      ],
    );
  }

  // 9. Sticky Bottom Bar with Simple, Clean iOS Buttons
  Widget _buildStickyBottomBar() {
    final wm = context.wm;
    return Container(
      decoration: BoxDecoration(
        color: wm.bgElevated.withValues(alpha: 0.94),
        border: Border(top: BorderSide(color: wm.border, width: 0.8)),
        boxShadow: [
          BoxShadow(
            color: wm.cardShadowColor.withValues(alpha: wm.shadowOpacity),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: SafeArea(
            top: false,
            child: Center(
              heightFactor: 1.0,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: widget.task == null
                      ? _buildSubmitButton()
                      : Row(
                          children: [
                            Expanded(flex: 2, child: _buildDeleteButton()),
                            const SizedBox(width: 10),
                            Expanded(flex: 3, child: _buildSubmitButton()),
                          ],
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Primary Action Button (WorkMind Gradient CTA)
  Widget _buildSubmitButton() {
    final isNew = widget.task == null;
    final label = _busy
        ? 'Saving...'
        : (isNew ? 'Create Task' : 'Save Changes');

    return BouncingInteractive(
      scaleFactor: 0.97,
      onTap: _busy ? null : _save,
      child: Container(
        height: 50,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF5B4DFF), Color(0xFF4F46E5), Color(0xFF6D28D9)],
          ),
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(
              color: _TaskEditorState.brandPurple.withValues(alpha: 0.28),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: _busy ? null : _save,
            child: Center(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_busy) ...[
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation(Colors.white),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ] else ...[
                    Icon(
                      isNew
                          ? Icons.add_task_rounded
                          : Icons.check_circle_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Delete Button (Matched 50px Height & Border Radius)
  Widget _buildDeleteButton() {
    final wm = context.wm;
    return BouncingInteractive(
      scaleFactor: 0.97,
      onTap: _busy ? null : _delete,
      child: Container(
        height: 50,
        decoration: BoxDecoration(
          color: wm.dangerBg,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: wm.dangerBorder),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(15),
            onTap: _busy ? null : _delete,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.delete_outline_rounded,
                  color: wm.dangerFg,
                  size: 18,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'Delete Task',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: wm.dangerFg,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
