<?php

namespace App\Http\Controllers\Web\Tasks;

use App\Http\Controllers\Controller;
use App\Http\Controllers\Web\Tasks\Concerns\ChecksTaskOwnership;
use App\Models\Task;
use Illuminate\Http\Request;
use Illuminate\Support\Str;

class TaskChecklistController extends Controller
{
    use ChecksTaskOwnership;

    /**
     * Toggle individual subtask item
     */
    public function toggleSubtask(Request $request, Task $task, string $subtaskId)
    {
        $this->ensureTaskOwner($request, $task);

        $subtasks = $task->subtasks ?? [];
        $found = false;

        foreach ($subtasks as &$item) {
            if ((string) ($item['id'] ?? '') === $subtaskId) {
                $item['completed'] = ! ($item['completed'] ?? false);
                $found = true;
                break;
            }
        }

        if ($found) {
            $task->subtasks = $subtasks;
            $task->save();
        }

        if (! $request->wantsJson()) {
            abort_unless($found, 404);

            return back()->with('success', 'Checklist updated.');
        }

        return response()->json([
            'success' => $found,
            'subtasks' => $task->subtasks,
            'progress' => $task->subtasks_progress,
            'completed_count' => $task->completed_subtasks_count,
            'total_count' => $task->subtasks_count,
        ]);
    }

    /**
     * Add a new subtask checklist item
     */
    public function storeSubtask(Request $request, Task $task)
    {
        $this->ensureTaskOwner($request, $task);
        $validated = $request->validate([
            'title' => 'required|string|max:255',
        ]);

        $subtasks = is_array($task->subtasks) ? $task->subtasks : [];
        $newSubtask = [
            'id' => (string) Str::uuid(),
            'title' => trim($validated['title']),
            'completed' => false,
        ];
        $subtasks[] = $newSubtask;
        $task->subtasks = $subtasks;
        $task->save();

        if ($request->wantsJson()) {
            return response()->json([
                'success' => true,
                'subtask' => $newSubtask,
                'subtasks' => $task->subtasks,
                'progress' => $task->subtasks_progress,
                'completed_count' => $task->completed_subtasks_count,
                'total_count' => $task->subtasks_count,
            ]);
        }

        return back()->with('success', 'Checklist item added.');
    }

    /**
     * Remove a subtask checklist item
     */
    public function destroySubtask(Request $request, Task $task, string $subtaskId)
    {
        $this->ensureTaskOwner($request, $task);
        $subtasks = is_array($task->subtasks) ? $task->subtasks : [];
        $filtered = array_values(array_filter($subtasks, fn ($st) => (string) ($st['id'] ?? '') !== $subtaskId));

        $task->subtasks = $filtered;
        $task->save();

        if ($request->wantsJson()) {
            return response()->json([
                'success' => true,
                'subtasks' => $task->subtasks,
                'progress' => $task->subtasks_progress,
                'completed_count' => $task->completed_subtasks_count,
                'total_count' => $task->subtasks_count,
            ]);
        }

        return back()->with('success', 'Checklist item removed.');
    }
}
