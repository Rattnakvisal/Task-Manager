part of 'focus_view.dart';

extension _FocusTarget on _FocusViewState {
  Widget _buildTargetTaskCard(Task? selectedTask, List<Task> pendingTasks) {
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
                  color: wm.brandSoftBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.adjust_rounded,
                  color: wm.brandForeground,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TARGET FOCUS TASK',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                        color: wm.textMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      selectedTask?.title ??
                          (pendingTasks.isNotEmpty
                              ? pendingTasks.first.title
                              : 'Mindful breathing & deep flow'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: wm.textPrimary,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
              if (pendingTasks.isNotEmpty)
                IconButton(
                  icon: Icon(Icons.swap_horiz_rounded, color: wm.textMuted),
                  tooltip: 'Switch Task',
                  onPressed: () => _showTaskPicker(),
                ),
            ],
          ),
          if (selectedTask != null) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                if (selectedTask.category.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: wm.bgMuted,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      selectedTask.category,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: wm.textSecondary,
                      ),
                    ),
                  ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: wm.priorityBg(selectedTask.priority),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '${selectedTask.priority.toUpperCase()} priority',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: wm.priorityFg(selectedTask.priority),
                    ),
                  ),
                ),
                if (selectedTask.subtasks.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: wm.successBg,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '✓ ${selectedTask.completedSubtasks}/${selectedTask.subtasks.length} Subtasks',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: wm.successFg,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _completingTask
                        ? null
                        : () => _completeActiveTask(selectedTask),
                    icon: _completingTask
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.check_circle_rounded, size: 18),
                    label: const Text('Mark Done'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: wm.successFg,
                      side: BorderSide(color: wm.successFg, width: 1.2),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _showTaskPicker(),
                    icon: const Icon(Icons.list_alt_rounded, size: 18),
                    label: const Text('Change Task'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: wm.textSecondary,
                      side: BorderSide(color: wm.borderStrong, width: 1.2),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ] else ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: wm.subtleDecoration(radius: 14),
              child: Row(
                children: [
                  Icon(
                    Icons.self_improvement_rounded,
                    size: 20,
                    color: wm.brandForeground,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'No specific task selected. Focusing freely on deep flow.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: wm.textMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  if (pendingTasks.isNotEmpty)
                    TextButton(
                      onPressed: () => _showTaskPicker(),
                      child: const Text('Pick Task'),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // Distraction Pad / Brain Dump Tool
}
