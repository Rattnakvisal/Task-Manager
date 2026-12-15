part of 'task_detail_screen.dart';

extension _TaskDetailSchedule on _TaskDetailScreenState {
  Widget _buildScheduleMetadataCard(Task current) => Builder(
    builder: (context) {
      final wm = context.wm;
      final priorityFg = wm.priorityFg(current.priority);
      final priorityBg = wm.priorityBg(current.priority);
      final catName = current.category.trim().isEmpty
          ? 'Uncategorized'
          : current.category.trim();

      final tiles = [
        Builder(
          builder: (anchorCtx) => _BentoMetadataTile(
            icon: CupertinoIcons.flag_fill,
            iconColor: priorityFg,
            iconBg: priorityBg,
            label: 'Priority',
            value: _priorityLabel(current.priority),
            subtitle: 'Tap to change',
            onTap: () => _showPriorityPicker(anchorCtx, current),
          ),
        ),
        Builder(
          builder: (anchorCtx) => _BentoMetadataTile(
            icon: categoryIcon(catName),
            iconColor: wm.categoryFg(catName),
            iconBg: wm.categoryBg(catName),
            label: 'Category',
            value: catName,
            subtitle: 'Tap to change',
            onTap: () => _showCategoryPicker(anchorCtx, current),
          ),
        ),
        _BentoMetadataTile(
          icon: CupertinoIcons.calendar,
          iconColor: current.overdue ? wm.dangerFg : wm.infoFg,
          iconBg: current.overdue ? wm.dangerBg : wm.infoBg,
          label: 'Due date',
          value: _formatShortDate(current.dueDate),
          subtitle: _dateSubtitle(current.dueDate, isEndDate: false),
          highlightValue: current.overdue,
          onTap: () => _pickInlineDate(current, isEndDate: false),
        ),
        _BentoMetadataTile(
          icon: CupertinoIcons.clock_fill,
          iconColor: wm.violetFg,
          iconBg: wm.violetBg,
          label: 'End date',
          value: _formatShortDate(current.endDate),
          subtitle: _dateSubtitle(current.endDate, isEndDate: true),
          onTap: () => _pickInlineDate(current, isEndDate: true),
        ),
      ];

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
                    color: wm.infoBg,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: wm.infoBorder, width: 0.8),
                  ),
                  child: Icon(
                    CupertinoIcons.calendar_today,
                    size: 15,
                    color: wm.infoFg,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'SCHEDULE & METADATA',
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
              ],
            ),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, constraints) {
                final textScale = MediaQuery.textScalerOf(context).scale(1);
                final useSingleCol =
                    constraints.maxWidth < 260 ||
                    (textScale > 1.25 && constraints.maxWidth < 310);

                if (useSingleCol) {
                  return Column(
                    children: [
                      for (var i = 0; i < tiles.length; i++) ...[
                        tiles[i],
                        if (i < tiles.length - 1) const SizedBox(height: 10),
                      ],
                    ],
                  );
                }

                return Column(
                  children: [
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: tiles[0]),
                          const SizedBox(width: 10),
                          Expanded(child: tiles[1]),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: tiles[2]),
                          const SizedBox(width: 10),
                          Expanded(child: tiles[3]),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 16),
            Divider(height: 1, color: wm.divider),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'TAGS',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                    color: wm.textMuted,
                  ),
                ),
                InkWell(
                  onTap: () => _showAddTagDialog(current),
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: wm.brandSoftBg,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: wm.brandSoftBorder),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          CupertinoIcons.plus,
                          size: 11,
                          color: wm.brandForeground,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Add Tag',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: wm.brandForeground,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (current.tags.isEmpty)
              Text(
                'No tags attached yet.',
                style: TextStyle(fontSize: 12.5, color: wm.textFaint),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final tag in current.tags)
                    Container(
                      padding: const EdgeInsets.fromLTRB(11, 6, 7, 6),
                      decoration: BoxDecoration(
                        color: wm.brandSoftBg,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: wm.brandSoftBorder),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              '#${tag.trim()}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: wm.brandForeground,
                              ),
                            ),
                          ),
                          const SizedBox(width: 5),
                          InkWell(
                            onTap: () => _removeTag(current, tag),
                            borderRadius: BorderRadius.circular(999),
                            child: Icon(
                              CupertinoIcons.xmark,
                              size: 12,
                              color: wm.brandForeground,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
          ],
        ),
      );
    },
  );
}
