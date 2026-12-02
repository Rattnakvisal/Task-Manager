<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Task;
use App\Services\FcmNotificationService;
use App\Services\TaskAlertDispatcher;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Notifications\DatabaseNotification;
use Illuminate\Support\Facades\DB;

class TaskAlertController extends Controller
{
    public function index(Request $request, FcmNotificationService $fcm): JsonResponse
    {
        $user = $request->user();
        $unreadCount = $user->unreadNotifications()->count();
        $reminderTasks = $this->reminderTasks($request)
            ->orderBy('end_date')
            ->orderByDesc('created_at')
            ->get();

        $unreadReminderCount = $reminderTasks
            ->filter(fn (Task $task) => ! $task->reminder_read_at || $task->reminder_read_at->lt($task->updated_at))
            ->count();

        $notifications = $user->notifications()
            ->reorder('created_at', 'desc')
            ->orderByDesc('id')
            ->cursorPaginate(25);

        return response()->json([
            'success' => true,
            'fcm_configured' => $fcm->isConfigured(),
            'device_count' => $user->deviceTokens()->count(),
            'unread_count' => $unreadCount,
            'unread_reminder_count' => $unreadReminderCount,
            'notifications' => $notifications->getCollection()->map(fn (DatabaseNotification $notification) => $this->serializeNotification($notification))->values(),
            'next_cursor' => $notifications->nextCursor()?->encode(),
            'reminders' => $reminderTasks->map(function (Task $task) {
                $read = $task->reminder_read_at !== null && $task->reminder_read_at->gte($task->updated_at);

                return [
                    'task_id' => $task->id,
                    'title' => $task->title,
                    'priority' => $task->priority,
                    'status' => $task->status,
                    'end_date' => $task->end_date?->format('Y-m-d'),
                    'ends_today' => $task->end_date?->isToday() ?? false,
                    'read' => $read,
                ];
            })->values(),
        ]);
    }

    public function markRead(Request $request, string $notification): JsonResponse
    {
        $alert = $request->user()->notifications()->whereKey($notification)->firstOrFail();
        $alert->markAsRead();

        return response()->json([
            'success' => true,
            'unread_count' => $request->user()->unreadNotifications()->count(),
        ]);
    }

    public function markAllRead(Request $request): JsonResponse
    {
        DB::transaction(function () use ($request) {
            $request->user()->unreadNotifications()->update(['read_at' => now()]);
            $this->reminderTasks($request)->toBase()->update(['reminder_read_at' => now()]);
        });

        return response()->json([
            'success' => true,
            'unread_count' => 0,
            'unread_reminder_count' => 0,
        ]);
    }

    public function markReminderRead(Request $request, string $task): JsonResponse
    {
        $updated = $this->reminderTasks($request)
            ->whereKey($task)
            ->toBase()
            ->update(['reminder_read_at' => now()]);

        abort_unless($updated === 1, 404);

        return response()->json([
            'success' => true,
            'unread_reminder_count' => $this->reminderTasks($request)
                ->where(function ($query) {
                    $query->whereNull('reminder_read_at')
                        ->orWhereColumn('reminder_read_at', '<', 'updated_at');
                })
                ->count(),
        ]);
    }

    public function sendTest(Request $request, TaskAlertDispatcher $dispatcher): JsonResponse
    {
        $source = $request->is('api/mobile/*') ? 'mobile' : 'web';
        $token = $source === 'mobile' ? trim((string) $request->header('X-FCM-Token')) : '';
        $result = $dispatcher->sendTestAlert($request->user(), $source, $token === '' ? null : $token);

        return response()->json([
            'success' => true,
            'notification' => $this->serializeNotification($result['notification']),
            'push' => $result['push'],
        ]);
    }

    public function syncReminders(Request $request, TaskAlertDispatcher $dispatcher): JsonResponse
    {
        $sent = $dispatcher->sendDueRemindersForUser($request->user());

        return response()->json([
            'success' => true,
            'reminders_sent' => $sent,
        ]);
    }

    public function cronReminders(Request $request, TaskAlertDispatcher $dispatcher): JsonResponse
    {
        $secret = (string) config('services.fcm.cron_secret', '');
        $provided = (string) ($request->bearerToken() ?: $request->header('X-Cron-Secret', ''));

        if ($secret === '' || $provided === '' || ! hash_equals($secret, $provided)) {
            return response()->json([
                'success' => false,
                'message' => 'Unauthorized cron request.',
            ], 403);
        }

        $summary = $dispatcher->sendDueRemindersForAllUsers();

        return response()->json([
            'success' => true,
            ...$summary,
        ]);
    }

    private function serializeNotification(DatabaseNotification $notification): array
    {
        return [
            'notification_id' => $notification->id,
            ...$notification->data,
            'read' => $notification->read_at !== null,
            'created_at' => $notification->created_at?->toIso8601String(),
            'time_ago' => $notification->created_at?->diffForHumans(),
        ];
    }

    private function reminderTasks(Request $request)
    {
        return $request->user()->tasks()
            ->whereNotNull('end_date')
            ->where('status', '!=', 'completed')
            ->where(function ($query) {
                $query->whereDate('end_date', now()->toDateString())
                    ->orWhereDate('end_date', now()->addDay()->toDateString());
            });
    }
}
