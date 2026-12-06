<?php

namespace App\Services\Ai\Concerns;

use Illuminate\Support\Collection;

trait GeneratesStandupBriefs
{
    /**
     * Generate a personalized daily AI Standup Briefing based on user tasks.
     */
    public function generateStandupBrief(Collection $tasks, string $lang = 'en'): array
    {
        $total = $tasks->count();
        $completed = $tasks->where('status', 'completed')->count();
        $inProgress = $tasks->where('status', 'in_progress')->count();
        $pending = $tasks->where('status', 'pending')->count();
        $overdue = $tasks->filter->is_overdue->values();
        $highPriority = $tasks->where('priority', 'high')->where('status', '!=', 'completed')->values();
        $dueToday = $tasks->filter(fn ($t) => $t->due_date && $t->due_date->isToday() && $t->status !== 'completed')->values();

        $focusTask = $overdue->first() ?? $highPriority->first() ?? $dueToday->first() ?? $tasks->where('status', '!=', 'completed')->first();

        $isKhmer = ($lang === 'km');

        $completionRate = $total > 0 ? (int) round(($completed / $total) * 100) : 0;

        if ($total === 0) {
            return [
                'headline' => $isKhmer ? 'កន្លែងធ្វើការរបស់អ្នកទទេស្អាត!' : 'Your Workspace is Fresh & Ready!',
                'summary' => $isKhmer
                    ? 'អ្នកមិនទាន់មានកិច្ចការនៅឡើយទេ។ ចុចបង្កើតកិច្ចការថ្មី ឬប្រើ AI Magic Breakdown ដើម្បីចាប់ផ្តើម!'
                    : 'No tasks scheduled yet. Create your first task or use AI Magic Breakdown to plan your day!',
                'focus_task' => null,
                'total_count' => 0,
                'completion_rate' => 0,
                'overdue_count' => 0,
                'urgent_count' => 0,
                'due_today_count' => 0,
                'completed_count' => 0,
                'action_recommendation' => $isKhmer ? 'ចាប់ផ្តើមដោយការរៀបចំផែនការការងារសប្តាហ៍នេះ។' : 'Start by outlining 3 key outcomes you want to achieve today.',
            ];
        }

        if ($overdue->count() > 0) {
            $headline = $isKhmer
                ? "យកចិត្តទុកដាក់៖ មាន {$overdue->count()} កិច្ចការហួសកាលកំណត់!"
                : "Heads up: You have {$overdue->count()} overdue item".($overdue->count() > 1 ? 's' : '').'!';
            $recommendation = $isKhmer
                ? "សូមដោះស្រាយកិច្ចការ \"{$overdue->first()->title}\" ជាមុនសិន ឬពន្យារពេលកំណត់ដើម្បីកុំឱ្យរំខានកាលវិភាគ។"
                : "Knock out \"{$overdue->first()->title}\" first or reschedule its deadline to stay on track.";
        } elseif ($highPriority->count() > 0) {
            $headline = $isKhmer
                ? "ថ្ងៃនេះមាន {$highPriority->count()} កិច្ចការអាទិភាពខ្ពស់សំខាន់!"
                : "High-impact focus: {$highPriority->count()} critical task".($highPriority->count() > 1 ? 's' : '').' pending!';
            $recommendation = $isKhmer
                ? "ផ្ដោតកម្លាំងលើ \"{$highPriority->first()->title}\" មុនគេក្នុងម៉ោងផលិតភាពខ្ពស់បំផុតរបស់អ្នក។"
                : "Tackle \"{$highPriority->first()->title}\" during your peak focus window today.";
        } else {
            $headline = $isKhmer
                ? 'លំហូរការងាររបស់អ្នកមានស្ថិរភាពល្អប្រសើរ!'
                : 'Great momentum! Your tasks are well organized.';
            $recommendation = $isKhmer
                ? 'បន្តជំរុញកិច្ចការដែលកំពុងដំណើរការដើម្បីបញ្ចប់គោលដៅប្រចាំថ្ងៃ។'
                : 'Keep driving in-progress items forward to wrap up milestones ahead of time.';
        }

        $summary = $isKhmer
            ? "អ្នកបានបញ្ចប់ {$completed} ក្នុងចំណោម {$total} កិច្ចការ ({$inProgress} កំពុងធ្វើ, {$pending} មិនទាន់ធ្វើ)។"
            : "You have completed {$completed} of {$total} tasks ({$inProgress} in progress, {$pending} pending).";

        return [
            'headline' => $headline,
            'summary' => $summary,
            'focus_task' => $focusTask ? [
                'id' => $focusTask->id,
                'title' => $focusTask->title,
                'priority' => $focusTask->priority,
                'category' => $focusTask->category,
                'due_date' => $focusTask->due_date?->format('M d, Y'),
            ] : null,
            'total_count' => $total,
            'completion_rate' => $completionRate,
            'overdue_count' => $overdue->count(),
            'urgent_count' => $highPriority->count(),
            'due_today_count' => $dueToday->count(),
            'completed_count' => $completed,
            'action_recommendation' => $recommendation,
        ];
    }
}
