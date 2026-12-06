<?php

namespace App\Http\Controllers\Web\Tasks;

use App\Http\Controllers\Controller;
use App\Http\Controllers\Web\Tasks\Concerns\ChecksTaskOwnership;
use App\Models\Task;
use App\Services\TaskAlertDispatcher;
use Carbon\Carbon;
use Illuminate\Http\Request;
use Illuminate\Validation\ValidationException;

class TaskController extends Controller
{
    use ChecksTaskOwnership;

    /**
     * Show the form for creating a new resource.
     */
    public function create()
    {
        return view('tasks.create');
    }

    /**
     * Store a newly created resource in storage.
     */
    public function store(Request $request)
    {
        $validated = $this->validateTask($request);
        $validated['user_id'] = $request->user()->id;

        $task = Task::create($validated);
        app(TaskAlertDispatcher::class)->notifyTaskCreated($request->user(), $task, 'web');

        if ($request->wantsJson()) {
            return response()->json([
                'success' => true,
                'message' => 'Task created successfully.',
                'task' => $task,
            ], 201);
        }

        return redirect()
            ->route('tasks.index')
            ->with('success', 'Task created successfully.')
            ->with('created_task_id', $task->id);
    }

    /**
     * Quick store from inline task bar
     */
    public function quickStore(Request $request)
    {
        $validated = $request->validate([
            'title' => 'required|string|max:255',
            'priority' => 'nullable|in:low,medium,high',
            'due_date' => 'nullable|date',
            'category' => 'nullable|string|max:50',
            'tags' => 'nullable|array|max:10',
            'tags.*' => 'string|max:30|distinct',
        ]);

        $task = Task::create([
            'user_id' => $request->user()->id,
            'title' => $validated['title'],
            'priority' => $validated['priority'] ?? 'medium',
            'status' => 'pending',
            'due_date' => $validated['due_date'] ?? null,
            'category' => $validated['category'] ?? null,
            'subtasks' => [],
            'tags' => $validated['tags'] ?? [],
        ]);
        app(TaskAlertDispatcher::class)->notifyTaskCreated($request->user(), $task, 'web');

        if ($request->wantsJson()) {
            return response()->json([
                'success' => true,
                'message' => 'Task created.',
                'task' => $task,
            ]);
        }

        return back()->with('success', 'Task created successfully.');
    }

    /**
     * Display the specified resource.
     */
    public function show(Request $request, Task $task)
    {
        $this->ensureTaskOwner($request, $task);

        if ($request->wantsJson()) {
            return response()->json(['task' => $task]);
        }

        return view('tasks.show', compact('task'));
    }

    /**
     * Show the form for editing the specified resource.
     */
    public function edit(Request $request, Task $task)
    {
        $this->ensureTaskOwner($request, $task);

        return view('tasks.edit', compact('task'));
    }

    /**
     * Update the specified resource in storage.
     */
    public function update(Request $request, Task $task)
    {
        $this->ensureTaskOwner($request, $task);
        $validated = $this->validateTask($request);
        $this->validateTaskDateRange($task, $validated);

        $task->update($validated);
        $this->dispatchTaskChangeAlert($request, $task);

        if ($request->wantsJson()) {
            return response()->json([
                'success' => true,
                'message' => 'Task updated successfully.',
                'task' => $task->fresh(),
            ]);
        }

        return redirect()->route('tasks.index')->with('success', 'Task Updated Successfully.');
    }

    /**
     * Toggle status (e.g. pending <-> completed, or set specific status)
     */
    public function toggleStatus(Request $request, Task $task)
    {
        $this->ensureTaskOwner($request, $task);

        $validated = $request->validate(['status' => 'sometimes|required|in:pending,in_progress,completed']);
        $task->status = $validated['status'] ?? ($task->status === 'completed' ? 'pending' : 'completed');

        $task->save();
        $this->dispatchTaskChangeAlert($request, $task);

        if ($request->wantsJson()) {
            return response()->json([
                'success' => true,
                'status' => $task->status,
                'task' => $task,
                'message' => 'Task status updated.',
            ]);
        }

        return back()->with('success', 'Task status updated.');
    }

    /**
     * Toggle pinned state
     */
    public function togglePin(Request $request, Task $task)
    {
        $this->ensureTaskOwner($request, $task);

        $task->is_pinned = ! $task->is_pinned;
        $task->save();

        if ($request->wantsJson()) {
            return response()->json([
                'success' => true,
                'is_pinned' => $task->is_pinned,
                'message' => $task->is_pinned ? 'Task pinned to top.' : 'Task unpinned.',
            ]);
        }

        return back()->with('success', $task->is_pinned ? 'Task pinned.' : 'Task unpinned.');
    }

    /**
     * Quick partial update for inline editing on task detail page
     */
    public function quickUpdate(Request $request, Task $task)
    {
        $this->ensureTaskOwner($request, $task);
        $validated = $request->validate([
            'title' => 'nullable|string|max:255',
            'description' => 'nullable|string',
            'priority' => 'nullable|in:low,medium,high',
            'status' => 'nullable|in:pending,in_progress,completed',
            'category' => 'nullable|string|max:50',
            'tags' => 'nullable',
            'due_date' => 'nullable|date',
            'end_date' => 'nullable|date',
        ]);
        $this->validateTaskDateRange($task, $validated);

        if (array_key_exists('tags', $validated)) {
            if (is_string($validated['tags'])) {
                $decoded = json_decode($validated['tags'], true);
                if (is_array($decoded)) {
                    $validated['tags'] = $decoded;
                } else {
                    $validated['tags'] = array_values(array_filter(array_map('trim', explode(',', $validated['tags']))));
                }
            } elseif (! is_array($validated['tags'])) {
                $validated['tags'] = [];
            }
        }

        $task->fill(array_filter($validated, fn ($val, $key) => $val !== null || in_array($key, ['description', 'category', 'due_date', 'end_date']), ARRAY_FILTER_USE_BOTH));
        $task->save();
        $this->dispatchTaskChangeAlert($request, $task);

        if ($request->wantsJson()) {
            return response()->json([
                'success' => true,
                'task' => $task->fresh(),
                'message' => 'Task updated.',
            ]);
        }

        return back()->with('success', 'Task updated.');
    }

    /**
     * Remove the specified resource from storage.
     */
    public function destroy(Request $request, Task $task)
    {
        $this->ensureTaskOwner($request, $task);
        $task->delete();

        if ($request->wantsJson()) {
            return response()->json(['success' => true, 'message' => 'Task deleted successfully.']);
        }

        return redirect()->route('tasks.index')->with('success', 'Task Deleted Successfully.');
    }

    private function validateTask(Request $request): array
    {
        $validated = $request->validate([
            'title' => 'required|string|max:255',
            'description' => 'nullable|string',
            'priority' => 'required|in:low,medium,high',
            'status' => 'required|in:pending,in_progress,completed',
            'due_date' => 'nullable|date',
            'end_date' => 'nullable|date|after_or_equal:due_date',
            'category' => 'nullable|string|max:50',
            'subtasks' => 'nullable',
            'tags' => 'nullable',
            'is_pinned' => 'nullable|boolean',
        ]);

        // Process subtasks if provided as JSON string
        if (isset($validated['subtasks']) && is_string($validated['subtasks'])) {
            $decoded = json_decode($validated['subtasks'], true);
            $validated['subtasks'] = is_array($decoded) ? $decoded : [];
        }

        // Process tags if provided as JSON string or comma-separated string
        if (isset($validated['tags'])) {
            if (is_string($validated['tags'])) {
                $decoded = json_decode($validated['tags'], true);
                if (is_array($decoded)) {
                    $validated['tags'] = $decoded;
                } else {
                    $validated['tags'] = array_values(array_filter(array_map('trim', explode(',', $validated['tags']))));
                }
            }
        }

        return $validated;
    }

    private function validateTaskDateRange(Task $task, array $dates): void
    {
        if (! array_key_exists('due_date', $dates) && ! array_key_exists('end_date', $dates)) {
            return;
        }

        $dueDate = array_key_exists('due_date', $dates) ? $dates['due_date'] : $task->due_date;
        $endDate = array_key_exists('end_date', $dates) ? $dates['end_date'] : $task->end_date;

        if ($dueDate !== null && $endDate !== null && Carbon::parse($endDate)->startOfDay()->lt(Carbon::parse($dueDate)->startOfDay())) {
            throw ValidationException::withMessages(['end_date' => __('The end date must be a date after or equal to the due date.')]);
        }
    }

    private function dispatchTaskChangeAlert(Request $request, Task $task): void
    {
        $dispatcher = app(TaskAlertDispatcher::class);

        if ($task->wasChanged('status') && $task->status === 'completed') {
            $dispatcher->notifyTaskCompleted($request->user(), $task, 'web');

            return;
        }

        if ($task->wasChanged(['title', 'priority', 'status', 'due_date', 'end_date'])) {
            $dispatcher->notifyTaskUpdated($request->user(), $task, 'web');
        }
    }
}
