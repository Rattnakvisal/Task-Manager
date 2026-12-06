part of 'task_detail_screen.dart';

extension _TaskDetailDescription on _TaskDetailScreenState {
  Widget _buildDescriptionCard(Task current, bool busy) {
    final wm = context.wm;
    final desc = current.description.trim();
    return Container(
      decoration: wm.cardDecoration(radius: 22, borderWidth: 1.1),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: wm.brandSoftBg,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: wm.brandSoftBorder, width: 0.8),
                ),
                child: Icon(
                  CupertinoIcons.doc_text_fill,
                  size: 15,
                  color: wm.brandForeground,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'DESCRIPTION',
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
              if (desc.isNotEmpty)
                IconButton(
                  tooltip: 'Copy description',
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: desc));
                    HapticFeedback.selectionClick();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        behavior: SnackBarBehavior.floating,
                        content: Text('Description copied to clipboard'),
                      ),
                    );
                  },
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    CupertinoIcons.doc_on_doc,
                    size: 16,
                    color: wm.textMuted,
                  ),
                )
              else
                TextButton(
                  onPressed: busy ? null : () => _openEdit(current),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    'Add details',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (desc.isEmpty)
            InkWell(
              onTap: busy ? null : () => _openEdit(current),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: wm.bgSubtle,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: wm.border),
                ),
                child: Text(
                  'No description provided yet. Tap Edit Task to add goals, notes, or instructions.',
                  style: TextStyle(
                    fontSize: 13.5,
                    color: wm.textFaint,
                    height: 1.5,
                  ),
                ),
              ),
            )
          else
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: wm.bgSubtle,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: wm.border),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(13),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(width: 4, color: wm.brand),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(13, 12, 14, 12),
                          child: SelectableText(
                            desc,
                            style: TextStyle(
                              fontSize: 14.5,
                              color: wm.textSecondary,
                              height: 1.58,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
