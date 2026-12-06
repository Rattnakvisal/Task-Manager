<?php

namespace App\Services\Ai\Concerns;

use App\Models\Task;
use App\Models\User;
use App\Notifications\AiTaskCreatedNotification;
use App\Services\TaskAlertDispatcher;
use Carbon\Carbon;
use Illuminate\Database\QueryException;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

trait ManagesTaskDrafts
{
    /**
     * Persist an AI-created task and its generated checklist as one atomic operation.
     */
    protected function createTaskWithAutoBreakdown(User $user, array $attributes, array $breakdown): Task
    {
        $attributes['user_id'] = $user->id;
        $attributes['subtasks'] = array_values($breakdown['subtasks'] ?? []);

        if (empty($attributes['category']) && ! empty($breakdown['suggested_category'])) {
            $attributes['category'] = $breakdown['suggested_category'];
        }

        $attributes['tags'] = collect($attributes['tags'] ?? [])
            ->merge($breakdown['suggested_tags'] ?? [])
            ->filter(fn ($tag) => is_string($tag) && trim($tag) !== '')
            ->map(fn ($tag) => mb_substr(trim(strip_tags($tag)), 0, 30))
            ->unique(fn ($tag) => Str::lower($tag))
            ->take(10)
            ->values()
            ->all();

        $notificationId = (string) Str::uuid();
        $task = DB::transaction(function () use ($user, $attributes, $notificationId) {
            $task = Task::create($attributes);
            $notification = new AiTaskCreatedNotification($task);
            $notification->id = $notificationId;
            $user->notify($notification);

            return $task;
        });

        $savedNotification = $user->notifications()->whereKey($notificationId)->first();
        app(TaskAlertDispatcher::class)->pushExistingAiTaskNotification($user, $task, $savedNotification);

        return $task;
    }

    /**
     * Confirm a server-side AI draft. The draft ID doubles as an idempotency key,
     * so browser retries and double-clicks return the original task.
     */
    public function confirmTaskDraft(User $user, string $draftId, array $draft): Task
    {
        $existing = $user->tasks()->where('ai_request_id', $draftId)->first();
        if ($existing) {
            return $existing;
        }

        $attributes = [
            'ai_request_id' => $draftId,
            'title' => $draft['title'] ?? 'New Task',
            'description' => $draft['description'] ?? 'Created via Nova in WorkMind.',
            'priority' => $draft['priority'] ?? 'medium',
            'status' => 'pending',
            'due_date' => $draft['due_date_value'] ?? null,
            'category' => $draft['category'] ?? 'Work',
            'tags' => $draft['tags'] ?? [],
        ];
        $breakdown = is_array($draft['breakdown'] ?? null) ? $draft['breakdown'] : [];
        $breakdown['subtasks'] = is_array($draft['subtasks'] ?? null) ? $draft['subtasks'] : [];

        try {
            return $this->createTaskWithAutoBreakdown($user, $attributes, $breakdown);
        } catch (QueryException $exception) {
            $existing = $user->tasks()->where('ai_request_id', $draftId)->first();
            if ($existing) {
                return $existing;
            }

            throw $exception;
        }
    }

    /**
     * Convert a safe draft payload into the response used by the confirmed card.
     */
    public function confirmedTaskActionData(Task $task, array $draft): array
    {
        $breakdown = is_array($draft['breakdown'] ?? null) ? $draft['breakdown'] : [];

        return array_merge($this->taskCreatedActionData($task, $breakdown), [
            'undo_url' => route('tasks.ai.undo', $task, false),
            'undo_until' => now()->addMinutes(10)->toIso8601String(),
        ]);
    }

    protected function taskDraftActionData(array $attributes, array $breakdown): array
    {
        $dueDateValue = is_string($attributes['due_date'] ?? null) ? $attributes['due_date'] : null;
        $dueDate = null;
        if ($dueDateValue) {
            try {
                $dueDate = Carbon::parse($dueDateValue)->format('M d, Y');
            } catch (\Throwable) {
                $dueDateValue = null;
            }
        }

        return [
            'title' => mb_substr(trim(strip_tags((string) ($attributes['title'] ?? 'New Task'))), 0, 255),
            'description' => mb_substr(trim(strip_tags((string) ($attributes['description'] ?? ''))), 0, 5000),
            'priority' => in_array($attributes['priority'] ?? null, ['low', 'medium', 'high'], true) ? $attributes['priority'] : 'medium',
            'category' => mb_substr(trim(strip_tags((string) ($attributes['category'] ?? 'Work'))), 0, 50),
            'due_date' => $dueDate,
            'due_date_value' => $dueDateValue,
            'tags' => array_values($attributes['tags'] ?? []),
            'subtasks' => array_values($breakdown['subtasks'] ?? []),
            'subtasks_count' => count($breakdown['subtasks'] ?? []),
            'breakdown' => [
                'plan_type' => $breakdown['plan_type'] ?? 'task',
                'summary' => $breakdown['summary'] ?? null,
                'estimated_minutes' => $breakdown['estimated_minutes'] ?? null,
                'source' => $breakdown['source'] ?? 'smart_heuristic',
            ],
            'source' => 'nova',
        ];
    }

    protected function taskDraftReply(array $draft, bool $isKhmer): string
    {
        $count = count($draft['subtasks'] ?? []);

        return $isKhmer
            ? "ខ្ញុំបានរៀបចំ Draft សម្រាប់ **{$draft['title']}** ជាមួយ {$count} ជំហាន។ សូមពិនិត្យមើល រួចចុច Confirm ដើម្បីបង្កើតកិច្ចការ។"
            : "I prepared a draft for **{$draft['title']}** with {$count} steps. Review it, then confirm to create the task.";
    }

    protected function taskCreatedActionData(Task $task, array $breakdown): array
    {
        return [
            'task_id' => $task->id,
            'title' => $task->title,
            'priority' => $task->priority,
            'category' => $task->category,
            'due_date' => $task->due_date?->format('M d, Y'),
            'tags' => $task->tags ?? [],
            'subtasks' => $task->subtasks ?? [],
            'subtasks_count' => $task->subtasks_count,
            'breakdown' => [
                'plan_type' => $breakdown['plan_type'] ?? 'task',
                'summary' => $breakdown['summary'] ?? null,
                'estimated_minutes' => $breakdown['estimated_minutes'] ?? null,
                'source' => $breakdown['source'] ?? 'smart_heuristic',
            ],
            'task_url' => route('tasks.show', $task, false),
            'source' => 'nova',
        ];
    }

    protected function taskCreatedReply(Task $task, bool $isKhmer): string
    {
        $subtaskCount = $task->subtasks_count;

        if ($isKhmer) {
            return "✅ បានបង្កើតកិច្ចការថ្មី **{$task->title}** ដោយជោគជ័យ!\n\n"
                .'• **កម្រិតអាទិភាព**៖ '.strtoupper($task->priority)."\n"
                ."• **ប្រភេទ**៖ {$task->category}\n"
                .($task->due_date ? '• **ថ្ងៃផុតកំណត់**៖ '.$task->due_date->format('M d, Y')."\n" : '')
                ."• **Magic Breakdown**៖ {$subtaskCount} ជំហានត្រូវបានបន្ថែមដោយស្វ័យប្រវត្តិ\n\n"
                .'📋 អ្នកអាចចាប់ផ្ដើមអនុវត្ត checklist នៅលើ task នេះភ្លាមៗ។';
        }

        return "✅ Task **{$task->title}** created successfully!\n\n"
            .'• **Priority**: '.strtoupper($task->priority)."\n"
            ."• **Category**: {$task->category}\n"
            .($task->due_date ? '• **Due Date**: '.$task->due_date->format('M d, Y')."\n" : '')
            ."• **Magic Breakdown**: {$subtaskCount} steps added automatically\n\n"
            .'📋 The task is ready to start with its actionable checklist.';
    }

    /**
     * Normalize untrusted model tool arguments before they reach the task table.
     */
    protected function normalizeTaskToolArguments(array $arguments, string $fallbackTitle): array
    {
        $rawTitle = is_string($arguments['title'] ?? null) ? $arguments['title'] : $fallbackTitle;
        $title = mb_substr($this->canonicalizeTechnologyNames(trim(strip_tags($rawTitle))), 0, 255);
        if ($title === '') {
            $title = 'New Task';
        }

        $rawPriority = is_string($arguments['priority'] ?? null)
            ? strtolower(trim($arguments['priority']))
            : '';
        $priority = in_array($rawPriority, ['low', 'medium', 'high'], true) ? $rawPriority : 'medium';

        $allowedCategories = ['Work', 'Personal', 'Dev', 'Design', 'Study', 'Urgent', 'Finance'];
        $rawCategory = is_string($arguments['category'] ?? null) ? trim($arguments['category']) : '';
        $category = collect($allowedCategories)->first(
            fn (string $candidate) => strcasecmp($candidate, $rawCategory) === 0
        ) ?? 'Work';

        $dueDate = null;
        $rawDueDate = $arguments['due_date'] ?? null;
        if (is_string($rawDueDate) && preg_match('/^\d{4}-\d{2}-\d{2}$/', $rawDueDate)) {
            try {
                $parsedDate = Carbon::createFromFormat('!Y-m-d', $rawDueDate);
                if ($parsedDate !== false && $parsedDate->format('Y-m-d') === $rawDueDate) {
                    $dueDate = $rawDueDate;
                }
            } catch (\Throwable) {
                $dueDate = null;
            }
        }

        $rawDescription = is_string($arguments['description'] ?? null)
            ? $arguments['description']
            : 'Created via Nova in WorkMind.';
        $description = mb_substr(trim(strip_tags($rawDescription)), 0, 5000);

        $tags = collect(is_array($arguments['tags'] ?? null) ? $arguments['tags'] : [])
            ->filter(fn ($tag) => is_string($tag) && trim($tag) !== '')
            ->map(fn ($tag) => mb_substr(trim(strip_tags($tag)), 0, 30))
            ->filter()
            ->unique(fn ($tag) => Str::lower($tag))
            ->take(10)
            ->values()
            ->all();

        return [
            'title' => $title,
            'priority' => $priority,
            'category' => $category,
            'due_date' => $dueDate,
            'description' => $description,
            'tags' => $tags,
        ];
    }
}
