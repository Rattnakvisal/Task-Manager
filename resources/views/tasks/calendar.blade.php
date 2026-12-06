@extends('layouts.app')

@section('title', 'Calendar & Schedule - WorkMind')

@section('content')
    @php
        $priorityColors = [
            'low' => 'bg-emerald-50 text-emerald-700 ring-emerald-600/10 dark:bg-emerald-950/60 dark:text-emerald-400 dark:ring-emerald-500/20',
            'medium' => 'bg-amber-50 text-amber-700 ring-amber-600/10 dark:bg-amber-950/60 dark:text-amber-400 dark:ring-amber-500/20',
            'high' => 'bg-rose-50 text-rose-700 ring-rose-600/10 dark:bg-rose-950/60 dark:text-rose-400 dark:ring-rose-500/20',
        ];

        $priorityDots = [
            'low' => 'bg-emerald-500',
            'medium' => 'bg-amber-500',
            'high' => 'bg-rose-500',
        ];

        $categoryColors = [
            'Work' => 'bg-indigo-50 text-indigo-700 border-indigo-200 dark:bg-indigo-950/50 dark:text-indigo-300 dark:border-indigo-800',
            'Personal' => 'bg-purple-50 text-purple-700 border-purple-200 dark:bg-purple-950/50 dark:text-purple-300 dark:border-purple-800',
            'Urgent' => 'bg-rose-50 text-rose-700 border-rose-200 dark:bg-rose-950/50 dark:text-rose-300 dark:border-rose-800',
            'Design' => 'bg-pink-50 text-pink-700 border-pink-200 dark:bg-pink-950/50 dark:text-pink-300 dark:border-pink-800',
            'Dev' => 'bg-sky-50 text-sky-700 border-sky-200 dark:bg-sky-950/50 dark:text-sky-300 dark:border-sky-800',
            'Study' => 'bg-teal-50 text-teal-700 border-teal-200 dark:bg-teal-950/50 dark:text-teal-300 dark:border-teal-800',
            'Finance' => 'bg-emerald-50 text-emerald-700 border-emerald-200 dark:bg-emerald-950/50 dark:text-emerald-300 dark:border-emerald-800',
        ];

        $scheduledCount = $groupedTasks->sum(fn($tasks) => $tasks->count());
        $monthTaskCount = $groupedTasks->filter(fn ($tasks, $date) => str_starts_with($date, $calendarMonth->format('Y-m').'-'))->sum(fn ($tasks) => $tasks->count());
        $unscheduledCount = $unscheduledTasks->count();
        $totalCount = $allTasks->count();

        $todayDateStr = now()->toDateString();
        $todayCount = isset($groupedTasks[$todayDateStr]) ? $groupedTasks[$todayDateStr]->count() : 0;

        // Overdue calculation
        $overdueTasks = $allTasks->filter(function ($t) {
            $dueDate = $t->due_date ?? $t->end_date;
            return $dueDate && $dueDate->isPast() && !$dueDate->isToday() && $t->status !== 'completed';
        });
        $overdueCount = $overdueTasks->count();

        // Month grid calculations
        $monthStart = $calendarMonth->copy()->startOfMonth();
        $monthEnd = $calendarMonth->copy()->endOfMonth();
        $startDayOfWeek = ($monthStart->dayOfWeekIso - 1); // 0 = Mon, 6 = Sun
        $daysInMonth = $calendarMonth->daysInMonth;
        $prevMonth = $calendarMonth->copy()->subMonth();
        $nextMonth = $calendarMonth->copy()->addMonth();
        $prevMonthDays = $prevMonth->daysInMonth;

        $totalCellsNeeded = (int) ceil(($startDayOfWeek + $daysInMonth) / 7) * 7;
        $trailingDaysCount = $totalCellsNeeded - ($startDayOfWeek + $daysInMonth);

        // Unique categories for filtering
        $allCategories = $allTasks->pluck('category')->filter()->unique()->values();
    @endphp

    @include('tasks.calendar.data')

    <div class="mx-auto max-w-[1600px] space-y-6 pb-12" id="calendar-app" data-current-month="{{ $calendarMonth->format('Y-m') }}" data-selected-date="{{ $selectedDate->toDateString() }}" data-today="{{ $todayDateStr }}">

    @include('tasks.calendar.device-switcher')

    @include('tasks.calendar.mobile')

    @include('tasks.calendar.desktop')

    </div>

    @include('tasks.calendar.task-drawer')

    @include('tasks.calendar.script')

@endsection
