<?php

namespace App\Models;

use App\Services\WorkspaceSyncService;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Task extends Model
{
    use HasFactory;

    protected $fillable = [
        'user_id',
        'ai_request_id',
        'title',
        'description',
        'priority',
        'status',
        'due_date',
        'end_date',
        'category',
        'subtasks',
        'tags',
        'is_pinned',
        'reminder_read_at',
        'reminder_notified_date',
    ];

    protected $casts = [
        'due_date' => 'date:Y-m-d',
        'end_date' => 'date:Y-m-d',
        'completed_at' => 'datetime',
        'subtasks' => 'array',
        'tags' => 'array',
        'is_pinned' => 'boolean',
        'reminder_read_at' => 'datetime',
        'reminder_notified_date' => 'date:Y-m-d',
    ];

    protected static function booted(): void
    {
        static::saving(function (Task $task) {
            if ($task->isDirty('status')) {
                $task->completed_at = $task->status === 'completed' ? now() : null;
            }
        });

        static::saved(function (Task $task) {
            if ($task->status === 'completed' && ($task->wasRecentlyCreated || $task->wasChanged('status'))) {
                app(WorkspaceSyncService::class)->recordActivityDay(
                    $task->user_id,
                    ($task->completed_at ?? now())->toDateString(),
                    'task_completed',
                );
            }
        });
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function scopeOverdue($query)
    {
        return $query->where('status', '!=', 'completed')
            ->whereNotNull('due_date')
            ->where('due_date', '<', now()->toDateString());
    }

    public function scopeDueReminders($query)
    {
        return $query->whereNotNull('end_date')
            ->where('status', '!=', 'completed')
            ->where(function ($builder) {
                $builder->whereDate('end_date', now()->toDateString())
                    ->orWhereDate('end_date', now()->addDay()->toDateString());
            });
    }

    public function getIsReminderUnreadAttribute(): bool
    {
        return ! $this->reminder_read_at || $this->reminder_read_at->lt($this->updated_at);
    }

    public function getSubtasksCountAttribute(): int
    {
        return is_array($this->subtasks) ? count($this->subtasks) : 0;
    }

    public function getCompletedSubtasksCountAttribute(): int
    {
        if (! is_array($this->subtasks)) {
            return 0;
        }

        return count(array_filter($this->subtasks, fn ($st) => ! empty($st['completed'])));
    }

    public function getSubtasksProgressAttribute(): int
    {
        $total = $this->subtasks_count;
        if ($total === 0) {
            return 0;
        }

        return (int) round(($this->completed_subtasks_count / $total) * 100);
    }

    public function getIsOverdueAttribute(): bool
    {
        return $this->status !== 'completed' && $this->due_date && $this->due_date->isPast() && ! $this->due_date->isToday();
    }
}
