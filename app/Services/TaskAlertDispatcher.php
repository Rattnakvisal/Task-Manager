<?php

namespace App\Services;

use App\Models\Task;
use App\Models\User;
use App\Notifications\TaskActivityNotification;
use Illuminate\Notifications\DatabaseNotification;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

class TaskAlertDispatcher
{
    public function __construct(
        private readonly FcmNotificationService $fcm,
    ) {}

    public function notifyTaskCreated(
        User $user,
        Task $task,
        string $source = 'web',
        ?string $excludeDeviceToken = null,
    ): DatabaseNotification {
        $priorityLabel = ucfirst($task->priority);
        $message = $task->due_date
            ? "New {$priorityLabel} priority task · Due {$task->due_date->format('M d, Y')}"
            : "New {$priorityLabel} priority task created";

        return $this->dispatch(
            user: $user,
            event: 'task_created',
            title: $task->title,
            message: $message,
            pushTitle: "New Task: {$task->title}",
            pushBody: $message,
            task: $task,
            source: $source,
            excludeDeviceToken: $excludeDeviceToken,
        );
    }

    public function notifyTaskUpdated(
        User $user,
        Task $task,
        string $source = 'web',
        ?string $excludeDeviceToken = null,
    ): DatabaseNotification {
        $statusText = match ($task->status) {
            'completed' => 'Completed',
            'in_progress' => 'In Progress',
            default => 'Pending',
        };
        $message = "Task updated · {$statusText}";

        return $this->dispatch(
            user: $user,
            event: 'task_updated',
            title: $task->title,
            message: $message,
            pushTitle: "Task Updated: {$task->title}",
            pushBody: $message,
            task: $task,
            source: $source,
            excludeDeviceToken: $excludeDeviceToken,
        );
    }

    public function notifyTaskCompleted(
        User $user,
        Task $task,
        string $source = 'web',
        ?string $excludeDeviceToken = null,
    ): DatabaseNotification {
        $message = 'Marked as completed';

        return $this->dispatch(
            user: $user,
            event: 'task_completed',
            title: $task->title,
            message: $message,
            pushTitle: "Task Completed: {$task->title}",
            pushBody: 'Great job! Task marked as completed.',
            task: $task,
            source: $source,
            excludeDeviceToken: $excludeDeviceToken,
        );
    }

    public function pushExistingAiTaskNotification(User $user, Task $task, ?DatabaseNotification $notification = null): array
    {
        $message = $task->due_date
            ? "Created by Nova · Due {$task->due_date->format('M d, Y')}"
            : 'Created by Nova AI';

        return $this->fcm->sendToUser(
            user: $user,
            title: "Nova Task: {$task->title}",
            body: $message,
            data: $this->pushData(
                event: 'ai_task_created',
                notificationId: $notification?->id ?? '',
                title: $task->title,
                message: $message,
                task: $task,
                source: 'nova',
            ),
        );
    }

    public function sendDueRemindersForUser(User $user, bool $force = false): int
    {
        $today = now()->toDateString();
        $tomorrow = now()->addDay()->toDateString();

        $query = $user->tasks()
            ->whereNotNull('end_date')
            ->where('status', '!=', 'completed')
            ->where(function ($builder) use ($today, $tomorrow) {
                $builder->whereDate('end_date', $today)
                    ->orWhereDate('end_date', $tomorrow);
            });

        if (! $force) {
            $query->where(function ($builder) use ($today) {
                $builder->whereNull('reminder_notified_date')
                    ->orWhereDate('reminder_notified_date', '!=', $today);
            });
        }

        $tasks = $query->orderBy('end_date')->get();
        $sentCount = 0;

        foreach ($tasks as $task) {
            $endsToday = $task->end_date?->isToday() ?? false;
            $message = $endsToday
                ? 'Due today — finish this task on time.'
                : 'Due tomorrow — stay ahead of your schedule.';

            $notification = DB::transaction(function () use ($query, $task, $user, $today, $message) {
                $claimed = (clone $query)->whereKey($task->id)->toBase()
                    ->update(['reminder_notified_date' => $today]);

                if ($claimed === 0) {
                    return null;
                }

                return $this->createDatabaseNotification(
                    user: $user,
                    event: 'task_reminder',
                    title: $task->title,
                    message: $message,
                    task: $task,
                    source: 'system',
                );
            });

            if ($notification === null) {
                continue;
            }

            $this->fcm->sendToUser(
                user: $user,
                title: $endsToday ? "Due Today: {$task->title}" : "Due Tomorrow: {$task->title}",
                body: $message,
                data: $this->pushData('task_reminder', $notification->id, $task->title, $message, $task, 'system'),
            );
            $sentCount++;
        }

        return $sentCount;
    }

    /**
     * @return array{users: int, reminders_sent: int}
     */
    public function sendDueRemindersForAllUsers(): array
    {
        $today = now()->toDateString();
        $tomorrow = now()->addDay()->toDateString();

        $userIds = Task::query()
            ->whereNotNull('end_date')
            ->where('status', '!=', 'completed')
            ->where(function ($query) use ($today, $tomorrow) {
                $query->whereDate('end_date', $today)
                    ->orWhereDate('end_date', $tomorrow);
            })
            ->where(function ($query) use ($today) {
                $query->whereNull('reminder_notified_date')
                    ->orWhereDate('reminder_notified_date', '!=', $today);
            })
            ->distinct()
            ->pluck('user_id');

        $remindersSent = 0;
        $usersProcessed = 0;

        foreach (User::whereIn('id', $userIds)->cursor() as $user) {
            $usersProcessed++;
            $remindersSent += $this->sendDueRemindersForUser($user);
        }

        return [
            'users' => $usersProcessed,
            'reminders_sent' => $remindersSent,
        ];
    }

    /**
     * @return array{notification: DatabaseNotification, push: array{configured: bool, device_count: int, sent: int, failed: int, removed: int}}
     */
    public function sendTestAlert(User $user, string $source = 'web', ?string $deviceToken = null): array
    {
        $title = 'WorkMind Real-Time Alert';
        $message = 'This is a test notification from Work-Mind.';

        $notification = $this->createDatabaseNotification(
            user: $user,
            event: 'test_alert',
            title: $title,
            message: $message,
            task: null,
            source: $source,
        );

        $push = $this->fcm->sendToUser(
            user: $user,
            title: $title,
            body: $message,
            data: $this->pushData(
                event: 'test_alert',
                notificationId: $notification->id,
                title: $title,
                message: $message,
                task: null,
                source: $source,
            ),
            onlyToken: $deviceToken,
        );

        return [
            'notification' => $notification,
            'push' => $push,
        ];
    }

    private function dispatch(
        User $user,
        string $event,
        string $title,
        string $message,
        string $pushTitle,
        string $pushBody,
        ?Task $task,
        string $source,
        ?string $excludeDeviceToken = null,
    ): DatabaseNotification {
        $notification = $this->createDatabaseNotification(
            user: $user,
            event: $event,
            title: $title,
            message: $message,
            task: $task,
            source: $source,
        );

        $this->fcm->sendToUser(
            user: $user,
            title: $pushTitle,
            body: $pushBody,
            data: $this->pushData(
                event: $event,
                notificationId: $notification->id,
                title: $title,
                message: $message,
                task: $task,
                source: $source,
            ),
            excludeToken: $excludeDeviceToken,
        );

        return $notification;
    }

    private function createDatabaseNotification(
        User $user,
        string $event,
        string $title,
        string $message,
        ?Task $task,
        string $source,
    ): DatabaseNotification {
        $notification = new TaskActivityNotification(
            event: $event,
            title: $title,
            message: $message,
            task: $task,
            source: $source,
        );
        $notification->id = (string) Str::uuid();

        $user->notify($notification);

        return $user->notifications()->whereKey($notification->id)->firstOrFail();
    }

    /**
     * @return array<string, string>
     */
    private function pushData(
        string $event,
        string $notificationId,
        string $title,
        string $message,
        ?Task $task,
        string $source,
    ): array {
        return [
            'event' => $event,
            'notification_id' => $notificationId,
            'task_id' => $task?->id ? (string) $task->id : '',
            'title' => $title,
            'body' => $message,
            'status' => (string) ($task?->status ?? ''),
            'priority' => (string) ($task?->priority ?? ''),
            'category' => (string) ($task?->category ?? ''),
            'source' => $source,
            'sent_at' => now()->toIso8601String(),
        ];
    }
}
