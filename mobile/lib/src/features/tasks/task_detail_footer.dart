part of 'task_detail_screen.dart';

extension _TaskDetailFooter on _TaskDetailScreenState {
  Widget _buildBottomBar(Task current, bool busy, bool isDone) => Builder(
    builder: (context) {
      final wm = context.wm;
      final isDark = context.isDark;
      return ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            decoration: BoxDecoration(
              color: wm.bgElevated.withValues(alpha: isDark ? 0.88 : 0.92),
              border: Border(top: BorderSide(color: wm.border)),
            ),
            child: SafeArea(
              top: false,
              child: Center(
                heightFactor: 1.0,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 680),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: busy
                                ? null
                                : () => _runAction(
                                    () => widget.state.toggleTask(current),
                                  ),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 48),
                              backgroundColor: isDone
                                  ? Colors.transparent
                                  : wm.successBg.withValues(alpha: 0.45),
                              foregroundColor: isDone
                                  ? wm.textSecondary
                                  : wm.successFg,
                              side: BorderSide(
                                color: isDone
                                    ? wm.borderStrong
                                    : wm.successBorder,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            icon: Icon(
                              isDone
                                  ? CupertinoIcons.arrow_counterclockwise
                                  : CupertinoIcons.checkmark_circle_fill,
                              size: 18,
                            ),
                            label: Text(
                              isDone ? 'Reopen' : 'Mark Done',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            key: const ValueKey('task-detail-edit-button'),
                            onPressed: busy ? null : () => _openEdit(current),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 48),
                              backgroundColor: wm.brand,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            icon: const Icon(CupertinoIcons.pencil, size: 18),
                            label: const Text(
                              'Edit Task',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
