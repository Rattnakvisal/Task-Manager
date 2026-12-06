<?php

namespace App\Http\Controllers\Web\Tasks;

use App\Http\Controllers\Controller;
use Carbon\Carbon;
use Illuminate\Http\Request;

class TaskListController extends Controller
{
    /**
     * Display a listing of the resource.
     */
    public function index(Request $request)
    {
        return $this->taskPage($request, [
            'section' => 'my-tasks',
            'title' => 'My Tasks',
            'subtitle' => 'Plan, prioritize, and track work from one clean board.',
            'eyebrow' => 'Workspace',
        ]);
    }

    public function allTasks(Request $request)
    {
        $request->validate([
            'q' => 'nullable|string|max:255',
            'status' => 'nullable|in:pending,in_progress,completed',
            'priority' => 'nullable|in:low,medium,high',
            'category' => 'nullable|string|max:50',
        ]);
        $query = $request->user()->tasks();

        if ($request->filled('status')) {
            $query->where('status', $request->status);
        }

        if ($request->filled('priority')) {
            $query->where('priority', $request->priority);
        }

        if ($request->filled('category')) {
            $query->where('category', $request->category);
        }

        if ($request->filled('q')) {
            $search = $request->q;
            $query->where(function ($builder) use ($search) {
                $builder->where('title', 'like', "%{$search}%")
                    ->orWhere('description', 'like', "%{$search}%")
                    ->orWhere('category', 'like', "%{$search}%");
            });
        }

        $tasks = $query->orderByDesc('is_pinned')->orderBy('due_date')->orderByDesc('created_at')->get();
        $categories = $request->user()->tasks()->whereNotNull('category')->distinct()->pluck('category');

        return view('tasks.all', compact('tasks', 'categories'));
    }

    public function today(Request $request)
    {
        return $this->focusedPage($request, 'today', 'Today', 'Your tasks scheduled for today.');
    }

    public function overdue(Request $request)
    {
        return $this->focusedPage($request, 'overdue', 'Overdue', 'Catch up on unfinished tasks whose due dates have passed.');
    }

    public function completed(Request $request)
    {
        return $this->focusedPage($request, 'completed', 'Completed', 'Review your finished work or reopen a task.');
    }

    private function focusedPage(Request $request, string $section, string $title, string $subtitle)
    {
        $filters = $request->validate([
            'q' => 'nullable|string|max:255',
            'priority' => 'nullable|in:low,medium,high',
        ]);
        $query = $request->user()->tasks();

        match ($section) {
            'today' => $query->whereDate('due_date', Carbon::today()),
            'overdue' => $query->overdue(),
            'completed' => $query->where('status', 'completed'),
        };

        $total = (clone $query)->count();

        if (! empty($filters['q'])) {
            $search = $filters['q'];
            $query->where(function ($builder) use ($search) {
                $builder->where('title', 'like', "%{$search}%")
                    ->orWhere('description', 'like', "%{$search}%")
                    ->orWhere('category', 'like', "%{$search}%");
            });
        }

        if (! empty($filters['priority'])) {
            $query->where('priority', $filters['priority']);
        }

        $query->orderByDesc('is_pinned');
        $section === 'completed' ? $query->latest('updated_at') : $query->orderBy('due_date');
        $tasks = $query->orderByDesc('id')->paginate(12)->withQueryString();

        return view('tasks.focused', compact('tasks', 'section', 'title', 'subtitle', 'total'));
    }

    private function taskPage(Request $request, array $page)
    {
        $request->validate([
            'q' => 'nullable|string|max:255',
            'status' => 'nullable|in:pending,in_progress,completed',
            'priority' => 'nullable|in:low,medium,high',
            'category' => 'nullable|string|max:50',
            'view' => 'nullable|in:kanban,list,grid',
        ]);
        $allTasks = $request->user()->tasks()->get();
        $query = $request->user()->tasks();

        $status = $page['status'] ?? $request->status;
        $priority = $page['priority'] ?? $request->priority;
        $category = $request->category;
        $view = $request->input('view') ?? 'kanban';

        if ($status) {
            $query->where('status', $status);
        }

        if ($priority) {
            $query->where('priority', $priority);
        }

        if ($category) {
            $query->where('category', $category);
        }

        if ($request->filled('due')) {
            if ($request->due === 'today') {
                $query->whereDate('due_date', Carbon::today());
            } elseif ($request->due === 'overdue') {
                $query->overdue();
            }
        }

        if ($request->boolean('pinned')) {
            $query->where('is_pinned', true);
        }

        if ($request->filled('q')) {
            $search = $request->q;
            $query->where(function ($builder) use ($search) {
                $builder->where('title', 'like', "%{$search}%")
                    ->orWhere('description', 'like', "%{$search}%")
                    ->orWhere('category', 'like', "%{$search}%");
            });
        }

        if ($page['with_due_date'] ?? false) {
            $query->whereNotNull('due_date');
        }

        $tasks = $query->orderByDesc('is_pinned')->orderBy('due_date')->orderByDesc('created_at')->get();
        $stats = [
            'Total' => ['value' => $allTasks->count(), 'label' => 'All tasks', 'icon' => 'clipboard', 'tone' => 'bg-blue-50 text-blue-600'],
            'In Progress' => ['value' => $allTasks->where('status', 'in_progress')->count(), 'label' => 'Active work', 'icon' => 'layers', 'tone' => 'bg-cyan-50 text-cyan-600'],
            'Completed' => ['value' => $allTasks->where('status', 'completed')->count(), 'label' => 'Tasks done', 'icon' => 'check-circle', 'tone' => 'bg-emerald-50 text-emerald-600'],
        ];
        $activeStatus = $status;
        $activePriority = $priority;
        $activeCategory = $category;
        $categories = $allTasks->pluck('category')->filter()->unique()->values();

        return view('tasks.index', compact('tasks', 'stats', 'page', 'activeStatus', 'activePriority', 'activeCategory', 'categories', 'view'));
    }
}
