<?php

namespace App\Http\Controllers\Web\Tasks;

use App\Http\Controllers\Controller;
use App\Models\Task;
use App\Services\WorkspaceSyncService;
use Carbon\Carbon;
use Illuminate\Http\Request;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\Validator;

class WorkspacePageController extends Controller
{
    public function dashboard(Request $request)
    {
        $tasks = $request->user()
            ? $request->user()->tasks()->orderBy('due_date')->orderByDesc('created_at')->get()
            : collect();
        $total = $tasks->count();
        $completed = $tasks->where('status', 'completed')->count();
        $pending = $tasks->where('status', 'pending')->count();
        $inProgress = $tasks->where('status', 'in_progress')->count();
        $overdueCount = $tasks->filter->is_overdue->count();
        $completionRate = $total > 0 ? (int) round(($completed / $total) * 100) : 0;

        $stats = [
            'Total Tasks' => ['value' => $total, 'label' => 'All tasks', 'icon' => 'clipboard', 'tone' => 'bg-blue-50 text-blue-600 dark:bg-blue-950/60 dark:text-blue-400'],
            'Pending' => ['value' => $pending, 'label' => 'Needs attention', 'icon' => 'clock', 'tone' => 'bg-amber-50 text-amber-600 dark:bg-amber-950/60 dark:text-amber-400'],
            'In Progress' => ['value' => $inProgress, 'label' => 'Active work', 'icon' => 'play-circle', 'tone' => 'bg-cyan-50 text-cyan-600 dark:bg-cyan-950/60 dark:text-cyan-400'],
            'Completed' => ['value' => $completed, 'label' => 'Tasks done', 'icon' => 'badge-check', 'tone' => 'bg-emerald-50 text-emerald-600 dark:bg-emerald-950/60 dark:text-emerald-400'],
        ];

        $todayTasks = $tasks->filter(fn (Task $task) => $task->due_date?->isToday())->values();
        $upcomingTasks = $tasks->filter(fn (Task $task) => $task->due_date && $task->due_date->gte(Carbon::today()) && $task->status !== 'completed')->take(3);
        $priorityTasks = $tasks->whereIn('priority', ['high', 'medium'])->where('status', '!=', 'completed')
            ->sortBy(fn (Task $task) => $task->priority === 'high' ? 0 : 1)->take(3);
        $recentTasks = $tasks->sortByDesc('updated_at')->take(3)->values();
        $calendarEvents = $tasks->filter(fn (Task $task) => $task->due_date || $task->end_date)
            ->groupBy(fn (Task $task) => ($task->due_date ?? $task->end_date)->toDateString())
            ->map(fn ($items) => $items->pluck('priority')->unique()->values());
        $calendarMonth = Carbon::today()->startOfMonth();

        // Compare task creation in the last seven days with the preceding seven days.
        foreach ($stats as $label => &$stat) {
            $status = match ($label) {
                'Pending' => 'pending', 'In Progress' => 'in_progress', 'Completed' => 'completed', default => null,
            };
            $matchingTasks = $status ? $tasks->where('status', $status) : $tasks;
            $currentWeek = $matchingTasks->filter(fn (Task $task) => $task->created_at->gte(Carbon::today()->subDays(6)))->count();
            $previousWeek = $matchingTasks->filter(fn (Task $task) => $task->created_at->gte(Carbon::today()->subDays(13)) && $task->created_at->lt(Carbon::today()->subDays(6)))->count();
            $stat['change'] = $previousWeek > 0 ? (int) round(($currentWeek - $previousWeek) / $previousWeek * 100) : null;
            $stat['series'] = collect(range(6, 0))->map(fn ($days) => $matchingTasks->filter(fn (Task $task) => $task->created_at->isSameDay(Carbon::today()->subDays($days)))->count())->all();
        }
        unset($stat);
        $pinnedTasks = $tasks->where('is_pinned', true);
        $overdueTasks = $tasks->filter->is_overdue->take(5);

        $weeklyActivity = $this->weeklyActivity($tasks);
        $syncSummary = $request->user()
            ? app(WorkspaceSyncService::class)->summary($request->user())
            : [
                'streak' => [
                    'current_streak' => 0,
                    'longest_streak' => 0,
                    'total_active_days' => 0,
                    'active_today' => false,
                    'weekly_status' => [],
                ],
                'focus' => [
                    'daily_target' => 4,
                    'today_sessions' => 0,
                    'today_minutes' => 0,
                    'total_sessions' => 0,
                    'total_minutes' => 0,
                ],
            ];

        return view('tasks.dashboard', compact(
            'stats',
            'todayTasks',
            'calendarEvents',
            'calendarMonth',
            'upcomingTasks',
            'priorityTasks',
            'recentTasks',
            'pinnedTasks',
            'overdueTasks',
            'overdueCount',
            'completionRate',
            'weeklyActivity',
            'syncSummary',
        ));
    }

    public function focus(Request $request)
    {
        $user = $request->user();
        $tasks = $user->tasks()
            ->orderByRaw("CASE WHEN status = 'completed' THEN 1 ELSE 0 END")
            ->orderByDesc('is_pinned')
            ->orderBy('due_date')
            ->orderByDesc('created_at')
            ->get();
        $syncSummary = app(WorkspaceSyncService::class)->summary($user);

        return view('tasks.focus', compact('tasks', 'syncSummary'));
    }

    public function calendar(Request $request)
    {
        $allTasks = $request->user()->tasks()->get();
        $tasks = $allTasks->filter(fn (Task $task) => $task->due_date !== null || $task->end_date !== null)
            ->sortBy(fn (Task $task) => $task->due_date ?? $task->end_date);
        $groupedTasks = $tasks->groupBy(fn (Task $task) => ($task->due_date ?? $task->end_date)->format('Y-m-d'));
        $unscheduledTasks = $allTasks->filter(fn (Task $task) => $task->due_date === null && $task->end_date === null)
            ->sortByDesc('created_at')->values();
        $date = Validator::make($request->query(), ['date' => 'required|date_format:Y-m-d']);
        $month = Validator::make($request->query(), ['month' => 'required|date_format:Y-m']);
        $selectedDate = $date->passes() ? Carbon::parse($date->validated()['date']) : null;
        $calendarMonth = match (true) {
            $selectedDate !== null => $selectedDate->copy()->startOfMonth(),
            $month->passes() => Carbon::parse($month->validated()['month'].'-01'),
            default => Carbon::today()->startOfMonth(),
        };
        $selectedDate ??= $calendarMonth->isCurrentMonth() ? Carbon::today() : $calendarMonth->copy();

        return view('tasks.calendar', compact('groupedTasks', 'unscheduledTasks', 'calendarMonth', 'selectedDate', 'allTasks'));
    }

    public function priority(Request $request)
    {
        $tasks = $request->user()->tasks()
            ->orderByDesc('is_pinned')
            ->orderBy('due_date')
            ->orderByDesc('created_at')
            ->get();

        $tasksByPriority = [
            'high' => $tasks->where('priority', 'high')->values(),
            'medium' => $tasks->where('priority', 'medium')->values(),
            'low' => $tasks->where('priority', 'low')->values(),
        ];

        return view('tasks.priority', compact('tasksByPriority'));
    }

    public function projects(Request $request)
    {
        $tasks = $request->user()->tasks()->orderBy('due_date')->orderByDesc('created_at')->get();

        $defaultCategories = ['Work', 'Dev', 'Design', 'Personal', 'Urgent', 'Finance', 'Study'];
        $userCategories = $tasks->pluck('category')->filter()->unique()->values();
        $allCategories = $userCategories->merge($defaultCategories)->unique()->values();

        $projects = [];
        foreach ($allCategories as $category) {
            $catTasks = $tasks->where('category', $category)->values();
            $catTotal = $catTasks->count();
            $catCompleted = $catTasks->where('status', 'completed')->count();
            $catInProgress = $catTasks->where('status', 'in_progress')->count();
            $catPending = $catTasks->where('status', 'pending')->count();
            $catOverdue = $catTasks->filter->is_overdue->count();
            $catHighPriority = $catTasks->where('priority', 'high')->where('status', '!=', 'completed')->count();
            $progress = $catTotal > 0 ? (int) round(($catCompleted / $catTotal) * 100) : 0;

            $projects[] = [
                'name' => $category,
                'total' => $catTotal,
                'completed' => $catCompleted,
                'in_progress' => $catInProgress,
                'pending' => $catPending,
                'overdue' => $catOverdue,
                'high_priority' => $catHighPriority,
                'progress' => $progress,
                'tasks' => $catTasks->take(3),
            ];
        }

        $totalProjects = count($projects);
        $totalTasks = $tasks->count();
        $overallCompleted = $tasks->where('status', 'completed')->count();
        $overallProgress = $totalTasks > 0 ? (int) round(($overallCompleted / $totalTasks) * 100) : 0;

        return view('tasks.projects', compact(
            'projects',
            'totalProjects',
            'totalTasks',
            'overallCompleted',
            'overallProgress'
        ));
    }

    public function analytics(Request $request)
    {
        $tasks = $request->user()->tasks()->get();
        $total = $tasks->count();
        $completed = $tasks->where('status', 'completed')->count();
        $inProgress = $tasks->where('status', 'in_progress')->count();
        $pending = $tasks->where('status', 'pending')->count();
        $overdueCount = $tasks->filter->is_overdue->count();
        $completionRate = $total > 0 ? (int) round(($completed / $total) * 100) : 0;

        $highCount = $tasks->where('priority', 'high')->count();
        $mediumCount = $tasks->where('priority', 'medium')->count();
        $lowCount = $tasks->where('priority', 'low')->count();

        $weeklyActivity = $this->weeklyActivity($tasks);

        // Category breakdown
        $categories = ['Work', 'Personal', 'Dev', 'Design', 'Urgent', 'Finance', 'Study'];
        $existingCategories = $tasks->pluck('category')->filter()->unique()->values();
        $allCategories = $existingCategories->merge($categories)->unique()->values();

        $categoryStats = [];
        foreach ($allCategories as $cat) {
            $catTasks = $tasks->where('category', $cat);
            if ($catTasks->isEmpty() && ! in_array($cat, ['Work', 'Personal', 'Dev', 'Design'])) {
                continue;
            }
            $catTotal = $catTasks->count();
            $catCompleted = $catTasks->where('status', 'completed')->count();
            $catRate = $catTotal > 0 ? (int) round(($catCompleted / $catTotal) * 100) : 0;
            $categoryStats[] = [
                'name' => $cat,
                'total' => $catTotal,
                'completed' => $catCompleted,
                'in_progress' => $catTasks->where('status', 'in_progress')->count(),
                'pending' => $catTasks->where('status', 'pending')->count(),
                'overdue' => $catTasks->filter->is_overdue->count(),
                'rate' => $catRate,
            ];
        }

        // On-time performance and productivity score
        $completedWithDeadline = $tasks->where('status', 'completed')->whereNotNull('completed_at')->whereNotNull('due_date');
        $onTimeTasks = $completedWithDeadline->filter(fn (Task $task) => $task->completed_at->lte($task->due_date->endOfDay()))->count();
        $onTimeRate = $completedWithDeadline->isEmpty() ? null : (int) round(($onTimeTasks / $completedWithDeadline->count()) * 100);
        $productivityScore = $total > 0
            ? min(100, (int) round(($completionRate * 0.6) + (($onTimeRate ?? 0) * 0.25) + min(15, $inProgress * 3)))
            : 0;
        $syncSummary = app(WorkspaceSyncService::class)->summary($request->user());

        return view('tasks.analytics', compact(
            'total',
            'completed',
            'inProgress',
            'pending',
            'overdueCount',
            'completionRate',
            'onTimeRate',
            'productivityScore',
            'highCount',
            'mediumCount',
            'lowCount',
            'weeklyActivity',
            'categoryStats',
            'syncSummary',
        ));
    }

    private function weeklyActivity(Collection $tasks): array
    {
        $created = $tasks->whereNotNull('created_at')->countBy(fn (Task $task) => $task->created_at->toDateString());
        $completed = $tasks->where('status', 'completed')->whereNotNull('completed_at')->countBy(fn (Task $task) => $task->completed_at->toDateString());
        $today = Carbon::today();

        return array_map(function (int $days) use ($today, $created, $completed) {
            $date = $today->copy()->subDays($days);
            $key = $date->toDateString();

            return ['day' => $date->format('D'), 'date' => $date->format('M d'), 'created' => $created->get($key, 0), 'completed' => $completed->get($key, 0)];
        }, range(6, 0));
    }
}
