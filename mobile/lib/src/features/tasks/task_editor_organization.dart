part of 'task_editor.dart';

extension _TaskEditorOrganization on _TaskEditorState {
  Widget _buildCategoryCard() {
    final wm = context.wm;
    return _customCard(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _TaskEditorState._presetCategories.map((cat) {
            final isSelected =
                _category.text.trim().toLowerCase() == cat.name.toLowerCase();
            final chipFg = wm.categoryFg(cat.name);
            return BouncingInteractive(
              scaleFactor: 0.94,
              onTap: () {
                HapticFeedback.selectionClick();
                _updateView(() {
                  if (isSelected) {
                    _category.clear();
                  } else {
                    _category.text = cat.name;
                  }
                  _dirty = true;
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? cat.color
                      : cat.color.withValues(alpha: wm.isDark ? 0.16 : 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isSelected
                        ? cat.color
                        : cat.color.withValues(alpha: wm.isDark ? 0.35 : 0.22),
                    width: 1.2,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: cat.color.withValues(alpha: 0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      cat.icon,
                      size: 15,
                      color: isSelected ? Colors.white : chipFg,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      cat.name,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w600,
                        color: isSelected ? Colors.white : wm.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 14),
        TextFormField(
          controller: _category,
          maxLength: 50,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: wm.textPrimary,
          ),
          decoration: InputDecoration(
            hintText: 'Or type custom category...',
            hintStyle: TextStyle(fontSize: 13, color: wm.textFaint),
            prefixIcon: Icon(
              Icons.drive_file_rename_outline_rounded,
              size: 18,
              color: wm.textMuted,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
            filled: true,
            fillColor: wm.inputFill,
            counterText: '',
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
      ],
    );
  }

  // 6. Interactive Tags Card
  Widget _buildTagsCard() {
    final wm = context.wm;
    return _customCard(
      padding: const EdgeInsets.all(16),
      children: [
        // Display current active tags
        if (_tagList.isNotEmpty) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _tagList
                .map(
                  (tag) => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: wm.brandSoftBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: wm.brandSoftBorder),
                      boxShadow: [
                        BoxShadow(
                          color: wm.brand.withValues(alpha: 0.08),
                          blurRadius: 4,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '#$tag',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: wm.brandForeground,
                          ),
                        ),
                        const SizedBox(width: 6),
                        GestureDetector(
                          onTap: () => _removeTag(tag),
                          child: Icon(
                            Icons.close_rounded,
                            size: 14,
                            color: wm.brandForeground,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 12),
        ],

        // Add tag input row
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _tagInput,
                onSubmitted: (_) => _addTagFromInput(),
                style: TextStyle(fontSize: 13.5, color: wm.textPrimary),
                decoration: InputDecoration(
                  hintText: 'Add a tag (e.g. mobile, design)...',
                  hintStyle: TextStyle(fontSize: 13, color: wm.textFaint),
                  prefixIcon: Icon(
                    Icons.tag_rounded,
                    size: 18,
                    color: wm.textFaint,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  filled: true,
                  fillColor: wm.inputFill,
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
            BouncingInteractive(
              scaleFactor: 0.94,
              onTap: _addTagFromInput,
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF5345FF), Color(0xFF6B5CFF)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: wm.brand.withValues(alpha: 0.28),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.add_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 10),
        // Suggested Tags Quick Add
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: _TaskEditorState._suggestedTags
              .where((t) => !_tagList.contains(t))
              .map(
                (sTag) => BouncingInteractive(
                  scaleFactor: 0.94,
                  onTap: () => _addTag(sTag),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: wm.bgSubtle,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: wm.border),
                    ),
                    child: Text(
                      '+ #$sTag',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: wm.textMuted,
                      ),
                    ),
                  ),
                ),
              )
              .toList(),
        ),
      ],
    );
  }

  // 7. Checklist / Subtasks Card with iPhone (iOS Reminders) Aesthetic & Micro-Steps (Sub-points)
}
