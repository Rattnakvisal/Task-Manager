<?php

namespace App\Http\Controllers\Web;

use App\Http\Controllers\Controller;
use App\Models\Task;
use App\Services\FcmNotificationService;
use App\Services\TaskAlertDispatcher;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Notifications\DatabaseNotification;
use Illuminate\Pagination\LengthAwarePaginator;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;
use Illuminate\View\View;

class NotificationController extends Controller
{
    private const EVENT_TYPES = [
        'task_created',
        'task_updated',
        'task_completed',
        'task_reminder',
        'ai_task_created',
        'test_alert',
    ];

    private const SOURCES = [
        'web',
        'mobile',
        'nova',
        'system',
    ];

    public function index(Request $request, FcmNotificationService $fcm): View
    {
        $filters = $request->validate([
            'q' => 'nullable|string|max:255',
            'status' => 'nullable|in:all,unread,read',
            'event' => 'nullable|in:all,'.implode(',', self::EVENT_TYPES),
            'source' => 'nullable|in:all,'.implode(',', self::SOURCES),
        ]);

        $user = $request->user();
        $statusFilter = $filters['status'] ?? 'all';
        $eventFilter = $filters['event'] ?? 'all';
        $sourceFilter = $filters['source'] ?? 'all';
        $search = trim((string) ($filters['q'] ?? ''));

        $reminderTasks = $user->tasks()
            ->dueReminders()
            ->orderBy('end_date')
            ->orderByDesc('created_at')
            ->get();

        $unreadRemindersCount = $reminderTasks->filter->is_reminder_unread->count();

        $visibleReminders = $reminderTasks->filter(function (Task $task) use ($statusFilter, $eventFilter, $sourceFilter, $search) {
            if ($eventFilter !== 'all' && $eventFilter !== 'task_reminder') {
                return false;
            }
            if ($sourceFilter !== 'all' && $sourceFilter !== 'system') {
                return false;
            }
            if ($statusFilter === 'unread' && ! $task->is_reminder_unread) {
                return false;
            }
            if ($statusFilter === 'read' && $task->is_reminder_unread) {
                return false;
            }
            if ($search !== '') {
                $needle = mb_strtolower($search);
                $haystack = mb_strtolower(trim($task->title.' '.($task->category ?? '')));

                return str_contains($haystack, $needle);
            }

            return true;
        })->values();

        $allNotifications = $user->notifications()
            ->select(['id', 'type', 'data', 'read_at', 'created_at'])
            ->reorder('created_at', 'desc')
            ->orderByDesc('id')
            ->get();

        $totalNotificationsCount = $allNotifications->count();
        $unreadAlertsCount = $allNotifications->whereNull('read_at')->count();
        $readAlertsCount = $totalNotificationsCount - $unreadAlertsCount;
        $todayAlertsCount = $allNotifications
            ->filter(fn (DatabaseNotification $n) => $n->created_at?->isToday() ?? false)
            ->count();

        $eventCounts = array_fill_keys(self::EVENT_TYPES, 0);
        foreach ($allNotifications as $item) {
            $itemEvent = (string) ($item->data['event'] ?? 'ai_task_created');
            if (array_key_exists($itemEvent, $eventCounts)) {
                $eventCounts[$itemEvent]++;
            }
        }

        $filteredNotifications = $allNotifications->filter(function (DatabaseNotification $item) use ($statusFilter, $eventFilter, $sourceFilter, $search) {
            $data = $item->data;
            $itemEvent = (string) ($data['event'] ?? 'ai_task_created');
            $itemSource = (string) ($data['source'] ?? ($itemEvent === 'ai_task_created' ? 'nova' : 'web'));

            if ($statusFilter === 'unread' && $item->read_at !== null) {
                return false;
            }
            if ($statusFilter === 'read' && $item->read_at === null) {
                return false;
            }
            if ($eventFilter !== 'all' && $itemEvent !== $eventFilter) {
                return false;
            }
            if ($sourceFilter !== 'all' && $itemSource !== $sourceFilter) {
                return false;
            }
            if ($search !== '') {
                $needle = mb_strtolower($search);
                $meta = self::eventMeta($itemEvent);
                $haystack = mb_strtolower(implode(' ', array_filter([
                    $data['title'] ?? '',
                    $data['message'] ?? '',
                    $data['category'] ?? '',
                    $meta['label'],
                    $itemSource,
                ])));

                return str_contains($haystack, $needle);
            }

            return true;
        })->values();

        $perPage = 15;
        $currentPage = LengthAwarePaginator::resolveCurrentPage();
        $pageItems = $filteredNotifications->forPage($currentPage, $perPage)->values();

        $pageTaskIds = $pageItems
            ->map(fn (DatabaseNotification $item) => $item->data['task_id'] ?? null)
            ->filter()
            ->unique()
            ->values();

        $existingTaskIds = $pageTaskIds->isNotEmpty()
            ? $user->tasks()->whereIn('id', $pageTaskIds)->pluck('id')->flip()
            : collect();

        $presentedItems = $pageItems->map(
            fn (DatabaseNotification $item) => $this->presentNotification($item, $existingTaskIds)
        );

        $notifications = new LengthAwarePaginator(
            $presentedItems,
            $filteredNotifications->count(),
            $perPage,
            $currentPage,
            [
                'path' => $request->url(),
                'query' => $request->query(),
            ]
        );

        return view('notifications.index', [
            'notifications' => $notifications,
            'reminderTasks' => $reminderTasks,
            'visibleReminders' => $visibleReminders,
            'totalUnread' => $unreadAlertsCount + $unreadRemindersCount,
            'unreadAlertsCount' => $unreadAlertsCount,
            'readAlertsCount' => $readAlertsCount,
            'unreadRemindersCount' => $unreadRemindersCount,
            'totalNotificationsCount' => $totalNotificationsCount,
            'todayAlertsCount' => $todayAlertsCount,
            'eventCounts' => $eventCounts,
            'deviceCount' => $user->deviceTokens()->count(),
            'fcmConfigured' => $fcm->isConfigured(),
            'filters' => [
                'q' => $search,
                'status' => $statusFilter,
                'event' => $eventFilter,
                'source' => $sourceFilter,
            ],
            'hasActiveFilters' => $search !== '' || $statusFilter !== 'all' || $eventFilter !== 'all' || $sourceFilter !== 'all',
        ]);
    }

    public function markRead(Request $request, string $notification): RedirectResponse|JsonResponse
    {
        $alert = $request->user()->notifications()->whereKey($notification)->firstOrFail();
        $alert->markAsRead();

        if ($request->wantsJson()) {
            return response()->json([
                'success' => true,
                'unread_count' => $request->user()->unreadNotifications()->count(),
            ]);
        }

        return back()->with('success', 'Notification marked as read.');
    }

    public function markAllRead(Request $request): RedirectResponse|JsonResponse
    {
        DB::transaction(function () use ($request) {
            $request->user()->unreadNotifications()->update(['read_at' => now()]);
            $request->user()->tasks()->dueReminders()->toBase()->update(['reminder_read_at' => now()]);
        });

        if ($request->wantsJson()) {
            return response()->json([
                'success' => true,
                'unread_count' => 0,
                'unread_reminder_count' => 0,
            ]);
        }

        return back()->with('success', 'All notifications marked as read.');
    }

    public function markReminderRead(Request $request, string $task): RedirectResponse|JsonResponse
    {
        $updated = $request->user()->tasks()
            ->dueReminders()
            ->whereKey($task)
            ->toBase()
            ->update(['reminder_read_at' => now()]);

        abort_unless($updated === 1, 404);

        if ($request->wantsJson()) {
            return response()->json([
                'success' => true,
                'unread_reminder_count' => $request->user()->tasks()
                    ->dueReminders()
                    ->where(function ($query) {
                        $query->whereNull('reminder_read_at')
                            ->orWhereColumn('reminder_read_at', '<', 'updated_at');
                    })
                    ->count(),
            ]);
        }

        return back()->with('success', 'Due reminder marked as read.');
    }

    public function syncReminders(Request $request, TaskAlertDispatcher $dispatcher): RedirectResponse|JsonResponse
    {
        $sent = $dispatcher->sendDueRemindersForUser($request->user());

        $message = $sent > 0
            ? "Synced {$sent} due-date reminder".($sent === 1 ? '' : 's').'.'
            : 'Due-date reminders are already up to date.';

        if ($request->wantsJson()) {
            return response()->json([
                'success' => true,
                'reminders_sent' => $sent,
                'message' => $message,
            ]);
        }

        return back()->with('success', $message);
    }

    public function sendTest(Request $request, TaskAlertDispatcher $dispatcher): RedirectResponse|JsonResponse
    {
        $result = $dispatcher->sendTestAlert($request->user(), 'web');

        if ($request->wantsJson()) {
            return response()->json([
                'success' => true,
                'notification_id' => $result['notification']->id,
                'push' => $result['push'],
            ]);
        }

        return back()->with('success', 'Test notification sent.');
    }

    public function destroy(Request $request, string $notification): RedirectResponse|JsonResponse
    {
        $deleted = $request->user()->notifications()->whereKey($notification)->delete();
        abort_unless($deleted > 0, 404);

        if ($request->wantsJson()) {
            return response()->json(['success' => true]);
        }

        return back()->with('success', 'Notification deleted.');
    }

    public function clearRead(Request $request): RedirectResponse|JsonResponse
    {
        $count = $request->user()->notifications()->whereNotNull('read_at')->delete();

        $message = $count > 0
            ? "Cleared {$count} read notification".($count === 1 ? '' : 's').'.'
            : 'No read notifications to clear.';

        if ($request->wantsJson()) {
            return response()->json([
                'success' => true,
                'cleared' => $count,
                'message' => $message,
            ]);
        }

        return back()->with('success', $message);
    }

    /**
     * Format a database notification row for display in the notifications center.
     *
     * @return array<string, mixed>
     */
    private function presentNotification(DatabaseNotification $notification, Collection $existingTaskIds): array
    {
        $data = $notification->data;
        $event = (string) ($data['event'] ?? 'ai_task_created');
        $meta = self::eventMeta($event);
        $source = (string) ($data['source'] ?? ($event === 'ai_task_created' ? 'nova' : 'web'));
        $taskId = $data['task_id'] ?? null;
        $hasExistingTask = $taskId !== null && $existingTaskIds->has($taskId);

        $message = match ($event) {
            'ai_task_created' => ! empty($data['due_date'])
                ? 'Created by Nova · Due '.$data['due_date']
                : 'Created by Nova AI',
            default => (string) ($data['message'] ?? 'Task update received'),
        };

        return [
            'id' => $notification->id,
            'event' => $event,
            'event_label' => $meta['label'],
            'icon' => $meta['icon'],
            'icon_tone_class' => $meta['icon_tone_class'],
            'badge_class' => $meta['badge_class'],
            'title' => (string) ($data['title'] ?? 'Task notification'),
            'message' => $message,
            'source' => $source,
            'source_label' => self::sourceLabel($source),
            'priority' => $data['priority'] ?? null,
            'status' => $data['status'] ?? null,
            'category' => $data['category'] ?? null,
            'due_date' => $data['due_date'] ?? null,
            'end_date' => $data['end_date'] ?? null,
            'task_id' => $taskId,
            'task_deleted' => $taskId !== null && ! $hasExistingTask,
            'task_url' => $hasExistingTask ? route('tasks.show', $taskId) : null,
            'read' => $notification->read_at !== null,
            'time_ago' => $notification->created_at?->diffForHumans() ?? 'Just now',
            'timestamp' => $notification->created_at?->format('M d, Y · h:i A') ?? '',
        ];
    }

    /**
     * @return array{label: string, icon: string, icon_tone_class: string, badge_class: string}
     */
    private static function eventMeta(string $event): array
    {
        return match ($event) {
            'task_completed' => [
                'label' => 'Completed',
                'icon' => 'check-circle',
                'icon_tone_class' => 'bg-emerald-50 text-emerald-600 dark:bg-emerald-950/60 dark:text-emerald-400',
                'badge_class' => 'bg-emerald-50 text-emerald-700 ring-emerald-600/15 dark:bg-emerald-950/60 dark:text-emerald-300 dark:ring-emerald-500/20',
            ],
            'task_reminder' => [
                'label' => 'Due Reminder',
                'icon' => 'clock',
                'icon_tone_class' => 'bg-amber-50 text-amber-600 dark:bg-amber-950/60 dark:text-amber-400',
                'badge_class' => 'bg-amber-50 text-amber-700 ring-amber-600/15 dark:bg-amber-950/60 dark:text-amber-300 dark:ring-amber-500/20',
            ],
            'ai_task_created' => [
                'label' => 'Nova AI',
                'icon' => 'sparkles',
                'icon_tone_class' => 'bg-violet-50 text-violet-600 dark:bg-violet-950/60 dark:text-violet-400',
                'badge_class' => 'bg-violet-50 text-violet-700 ring-violet-600/15 dark:bg-violet-950/60 dark:text-violet-300 dark:ring-violet-500/20',
            ],
            'task_updated' => [
                'label' => 'Task Updated',
                'icon' => 'edit',
                'icon_tone_class' => 'bg-indigo-50 text-indigo-600 dark:bg-indigo-950/60 dark:text-indigo-400',
                'badge_class' => 'bg-indigo-50 text-indigo-700 ring-indigo-600/15 dark:bg-indigo-950/60 dark:text-indigo-300 dark:ring-indigo-500/20',
            ],
            'test_alert' => [
                'label' => 'Test Alert',
                'icon' => 'zap',
                'icon_tone_class' => 'bg-cyan-50 text-cyan-600 dark:bg-cyan-950/60 dark:text-cyan-400',
                'badge_class' => 'bg-cyan-50 text-cyan-700 ring-cyan-600/15 dark:bg-cyan-950/60 dark:text-cyan-300 dark:ring-cyan-500/20',
            ],
            default => [
                'label' => 'New Task',
                'icon' => 'bell',
                'icon_tone_class' => 'bg-blue-50 text-blue-600 dark:bg-blue-950/60 dark:text-blue-400',
                'badge_class' => 'bg-blue-50 text-blue-700 ring-blue-600/15 dark:bg-blue-950/60 dark:text-blue-300 dark:ring-blue-500/20',
            ],
        };
    }

    private static function sourceLabel(string $source): string
    {
        return match ($source) {
            'mobile' => 'Mobile',
            'nova' => 'Nova AI',
            'system' => 'System',
            default => 'Web',
        };
    }
}
