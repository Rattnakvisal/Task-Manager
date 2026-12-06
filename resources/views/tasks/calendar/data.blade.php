    {{-- JSON payload for interactive client-side operations --}}
    <script id="calendar-tasks-data" type="application/json" nonce="{{ Vite::cspNonce() }}">
        {!! json_encode($allTasks->map(function ($task) {
            $dueDate = $task->due_date ?? $task->end_date;
            return [
                'id' => $task->id,
                'title' => $task->title,
                'description' => $task->description,
                'priority' => $task->priority,
                'status' => $task->status,
                'category' => $task->category,
                'due_date' => $dueDate ? $dueDate->format('Y-m-d') : null,
                'has_due_date' => $task->due_date !== null,
                'end_date' => $task->end_date ? $task->end_date->format('Y-m-d') : null,
                'is_pinned' => (bool) $task->is_pinned,
                'subtasks' => $task->subtasks ?? [],
                'subtasks_count' => $task->subtasks_count,
                'completed_subtasks_count' => $task->completed_subtasks_count,
                'subtasks_progress' => $task->subtasks_progress,
                'is_overdue' => $task->is_overdue,
                'show_url' => route('tasks.show', $task),
                'edit_url' => route('tasks.edit', $task),
                'toggle_url' => route('tasks.toggle-status', $task),
                'quick_update_url' => route('tasks.quick-update', $task),
            ];
        })) !!}
    </script>
