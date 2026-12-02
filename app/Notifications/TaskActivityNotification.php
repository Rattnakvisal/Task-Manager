<?php

namespace App\Notifications;

use App\Models\Task;
use Illuminate\Bus\Queueable;
use Illuminate\Notifications\Notification;

class TaskActivityNotification extends Notification
{
    use Queueable;

    public function __construct(
        private readonly string $event,
        private readonly string $title,
        private readonly string $message,
        private readonly ?Task $task = null,
        private readonly string $source = 'web',
    ) {}

    public function via(object $notifiable): array
    {
        return ['database'];
    }

    public function toArray(object $notifiable): array
    {
        return [
            'event' => $this->event,
            'task_id' => $this->task?->id,
            'title' => $this->title,
            'message' => $this->message,
            'priority' => $this->task?->priority,
            'status' => $this->task?->status,
            'category' => $this->task?->category,
            'due_date' => $this->task?->due_date?->format('M d, Y'),
            'end_date' => $this->task?->end_date?->format('M d, Y'),
            'task_url' => $this->task
                ? route('tasks.show', $this->task, false)
                : route('tasks.index', [], false),
            'source' => $this->source,
        ];
    }
}
