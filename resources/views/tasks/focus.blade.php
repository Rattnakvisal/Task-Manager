@extends('layouts.app')

@section('title', 'Focus Mode - WorkMind')

@section('content')
    @php
        $streak = $syncSummary['streak'] ?? [
            'current_streak' => 0,
            'longest_streak' => 0,
            'total_active_days' => 0,
            'active_today' => false,
            'weekly_status' => [],
        ];
        $focus = $syncSummary['focus'] ?? [
            'daily_target' => 4,
            'today_sessions' => 0,
            'today_minutes' => 0,
            'total_sessions' => 0,
            'total_minutes' => 0,
            'recent_sessions' => [],
        ];
        $openTasks = $tasks->where('status', '!=', 'completed')->values();
        $focusTasksPayload = $openTasks->map(fn ($task) => [
            'id' => $task->id,
            'title' => $task->title,
            'priority' => $task->priority,
            'status' => $task->status,
            'category' => $task->category,
            'due_date' => $task->due_date?->format('Y-m-d'),
            'subtasks_count' => $task->subtasks_count,
            'completed_subtasks_count' => $task->completed_subtasks_count,
            'show_url' => route('tasks.show', $task),
            'toggle_url' => route('tasks.toggle-status', $task),
        ])->values();
    @endphp

    <script id="focus-workspace-data" type="application/json" nonce="{{ Vite::cspNonce() }}">
        {!! json_encode([
            'tasks' => $focusTasksPayload,
            'summary' => $syncSummary,
            'endpoints' => [
                'summary' => route('api.focus.summary'),
                'sessions' => route('api.focus.sessions.store'),
                'preferences' => route('api.preferences.update'),
                'quick_task' => route('tasks.quick-store'),
            ],
        ]) !!}
    </script>

    <div class="mx-auto max-w-[1500px] space-y-6 pb-12" id="focus-workspace" data-focus-page>
        {{-- Hero Header --}}
        <section class="relative overflow-hidden rounded-3xl border border-slate-200/80 bg-white p-6 shadow-sm sm:p-8 dark:border-slate-800 dark:bg-slate-900">
            <div class="pointer-events-none absolute -right-20 -top-24 h-64 w-64 rounded-full bg-indigo-100/70 blur-3xl dark:bg-indigo-900/20"></div>
            <div class="pointer-events-none absolute right-52 top-12 h-36 w-36 rounded-full bg-amber-100/60 blur-3xl dark:bg-amber-900/15"></div>

            <div class="relative flex flex-col gap-5 lg:flex-row lg:items-center lg:justify-between">
                <div>
                    <div class="mb-3 flex flex-wrap items-center gap-2">
                        <span class="inline-flex items-center gap-2 rounded-full bg-indigo-50 px-3 py-1.5 text-xs font-bold text-indigo-700 dark:bg-indigo-950/70 dark:text-indigo-300">
                            <span class="h-2 w-2 rounded-full bg-indigo-500 animate-pulse"></span>
                            <span data-i18n="focus_badge">DEEP WORK & SYNCED STREAK</span>
                        </span>
                        <span class="inline-flex items-center gap-1.5 rounded-full bg-amber-50 px-3 py-1 text-xs font-bold text-amber-700 dark:bg-amber-950/50 dark:text-amber-300">
                            <x-icon name="flame" class="h-3.5 w-3.5 text-orange-500" />
                            <span data-focus-streak-count>{{ $streak['current_streak'] }}</span>
                            <span data-i18n="focus_day_streak">Day Streak</span>
                        </span>
                        <span class="inline-flex items-center gap-1.5 rounded-full bg-emerald-50 px-3 py-1 text-xs font-bold text-emerald-700 dark:bg-emerald-950/50 dark:text-emerald-300">
                            <x-icon name="timer" class="h-3.5 w-3.5" />
                            <span data-focus-today-sessions>{{ $focus['today_sessions'] }}</span> / <span data-focus-daily-target>{{ $focus['daily_target'] }}</span>
                            <span data-i18n="focus_sessions_today">sessions today</span>
                        </span>
                    </div>

                    <h1 class="text-3xl font-extrabold tracking-tight text-slate-950 sm:text-4xl dark:text-white" data-i18n="focus_mode">
                        Focus Mode
                    </h1>
                    <p class="mt-2 max-w-2xl text-sm leading-6 text-slate-500 sm:text-base dark:text-slate-400" data-i18n="focus_sub">
                        Run distraction-free Pomodoro or Flow sessions synced automatically with your mobile app and daily streak.
                    </p>
                </div>

                <div class="flex flex-wrap items-center gap-3">
                    <button type="button" id="focus-zen-open-btn"
                        class="inline-flex h-11 items-center justify-center gap-2 rounded-xl border border-slate-200 bg-white px-4 text-sm font-semibold text-slate-700 shadow-sm transition hover:bg-slate-50 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-200 dark:hover:bg-slate-700">
                        <x-icon name="eye" class="h-4 w-4 text-indigo-500" />
                        <span data-i18n="focus_zen_mode">Zen Mode</span>
                    </button>
                    <a href="{{ route('tasks.index') }}"
                        class="inline-flex h-11 items-center justify-center gap-2 rounded-xl bg-blue-950 px-5 text-sm font-semibold text-white shadow-lg shadow-blue-950/10 transition hover:-translate-y-0.5 hover:bg-blue-900 dark:bg-blue-600 dark:hover:bg-blue-500">
                        <x-icon name="kanban" class="h-4 w-4" />
                        <span data-i18n="my_tasks">My Tasks</span>
                    </a>
                </div>
            </div>
        </section>

        {{-- Main Two-Column Grid --}}
        <div class="grid grid-cols-1 gap-6 xl:grid-cols-[1.2fr_0.85fr]">
            {{-- LEFT: Focus Timer & Active Task --}}
            <div class="space-y-6">
                <section class="rounded-3xl border border-slate-200/80 bg-white p-6 shadow-sm sm:p-8 dark:border-slate-800 dark:bg-slate-900">
                    {{-- Mode Switcher --}}
                    <div class="flex flex-wrap items-center justify-center gap-2 rounded-2xl bg-slate-100/90 p-1.5 dark:bg-slate-800/80" role="tablist" aria-label="Focus Timer Modes">
                        <button type="button" data-focus-mode="work"
                            class="focus-mode-btn flex-1 min-w-[110px] rounded-xl px-3 py-2 text-xs font-bold transition bg-white text-indigo-600 shadow-sm dark:bg-slate-900 dark:text-indigo-400">
                            <span data-i18n="focus_deep_work">Deep Work</span> (25m)
                        </button>
                        <button type="button" data-focus-mode="flow"
                            class="focus-mode-btn flex-1 min-w-[110px] rounded-xl px-3 py-2 text-xs font-bold transition text-slate-600 hover:text-slate-900 dark:text-slate-300 dark:hover:text-white">
                            <span data-i18n="focus_flow_state">Flow State</span>
                        </button>
                        <button type="button" data-focus-mode="short_break"
                            class="focus-mode-btn flex-1 min-w-[110px] rounded-xl px-3 py-2 text-xs font-bold transition text-slate-600 hover:text-slate-900 dark:text-slate-300 dark:hover:text-white">
                            <span data-i18n="focus_short_break">Short (5m)</span>
                        </button>
                        <button type="button" data-focus-mode="long_break"
                            class="focus-mode-btn flex-1 min-w-[110px] rounded-xl px-3 py-2 text-xs font-bold transition text-slate-600 hover:text-slate-900 dark:text-slate-300 dark:hover:text-white">
                            <span data-i18n="focus_long_break">Long (15m)</span>
                        </button>
                    </div>

                    {{-- Circular SVG Timer Display --}}
                    <div class="mt-8 flex flex-col items-center">
                        <div class="relative flex h-64 w-64 items-center justify-center sm:h-72 sm:w-72">
                            <svg class="h-full w-full -rotate-90" viewBox="0 0 240 240" aria-hidden="true">
                                <circle cx="120" cy="120" r="106" fill="none" stroke="currentColor" stroke-width="10"
                                    class="text-slate-100 dark:text-slate-800" />
                                <circle id="focus-progress-ring" cx="120" cy="120" r="106" fill="none" stroke="currentColor" stroke-width="10"
                                    stroke-linecap="round"
                                    stroke-dasharray="666.02"
                                    stroke-dashoffset="0"
                                    class="text-indigo-600 transition-all duration-300 dark:text-indigo-400" />
                            </svg>

                            <div class="absolute inset-0 flex flex-col items-center justify-center text-center">
                                <span id="focus-mode-label" class="rounded-full bg-indigo-50 px-3 py-1 text-[11px] font-bold uppercase tracking-wider text-indigo-700 dark:bg-indigo-950/70 dark:text-indigo-300">
                                    Deep Work
                                </span>
                                <div id="focus-timer-display" class="mt-2 font-mono text-5xl font-black tracking-tight text-slate-950 sm:text-6xl dark:text-white">
                                    25:00
                                </div>
                                <span id="focus-timer-hint" class="mt-1.5 text-xs font-medium text-slate-400">
                                    Ready to focus
                                </span>
                            </div>
                        </div>

                        {{-- Preset Durations (shown for Deep Work mode) --}}
                        <div id="focus-presets-row" class="mt-6 flex flex-wrap items-center justify-center gap-2">
                            @foreach ([15, 25, 45, 60] as $mins)
                                <button type="button" data-focus-preset="{{ $mins }}"
                                    class="focus-preset-btn rounded-xl border px-3.5 py-1.5 text-xs font-bold transition {{ $mins === 25 ? 'border-indigo-500 bg-indigo-50 text-indigo-700 dark:border-indigo-500 dark:bg-indigo-950/60 dark:text-indigo-300' : 'border-slate-200 bg-white text-slate-600 hover:border-slate-300 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300' }}">
                                    {{ $mins }}m
                                </button>
                            @endforeach
                        </div>

                        {{-- Controls --}}
                        <div class="mt-6 flex flex-wrap items-center justify-center gap-3">
                            <button type="button" id="focus-reset-btn"
                                class="inline-flex h-12 items-center justify-center gap-2 rounded-2xl border border-slate-200 bg-white px-5 text-sm font-bold text-slate-600 transition hover:bg-slate-50 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300 dark:hover:bg-slate-700">
                                <x-icon name="refresh-cw" class="h-4 w-4" />
                                <span data-i18n="focus_reset">Reset</span>
                            </button>

                            <button type="button" id="focus-toggle-btn"
                                class="inline-flex h-12 min-w-[168px] items-center justify-center gap-2 rounded-2xl bg-indigo-600 px-7 text-sm font-extrabold text-white shadow-lg shadow-indigo-600/25 transition hover:bg-indigo-700 active:scale-95">
                                <x-icon name="play-circle" class="h-5 w-5" />
                                <span id="focus-toggle-label" data-i18n="focus_start">Start Focus</span>
                            </button>

                            <button type="button" id="focus-finish-btn"
                                class="hidden inline-flex h-12 items-center justify-center gap-2 rounded-2xl border border-emerald-200 bg-emerald-50 px-5 text-sm font-bold text-emerald-700 transition hover:bg-emerald-100 dark:border-emerald-900/60 dark:bg-emerald-950/40 dark:text-emerald-300">
                                <x-icon name="check" class="h-4 w-4" />
                                <span data-i18n="focus_finish_log">Finish & Save</span>
                            </button>
                        </div>
                    </div>
                </section>

                {{-- Active Focus Task Selector --}}
                <section class="rounded-3xl border border-slate-200/80 bg-white p-6 shadow-sm dark:border-slate-800 dark:bg-slate-900">
                    <div class="flex flex-wrap items-center justify-between gap-3">
                        <div>
                            <h2 class="text-base font-bold text-slate-950 dark:text-white" data-i18n="focus_active_task">
                                Focusing On Task
                            </h2>
                            <p class="text-xs text-slate-500 dark:text-slate-400" data-i18n="focus_active_task_sub">
                                Link a task to this session so your completion and focus time stay connected.
                            </p>
                        </div>
                        <a id="focus-task-detail-link" href="{{ route('tasks.index') }}" class="hidden text-xs font-bold text-indigo-600 hover:underline dark:text-indigo-400">
                            <span data-i18n="ai_task_created_view">View Task</span> →
                        </a>
                    </div>

                    <div class="mt-4 flex flex-col gap-3 sm:flex-row sm:items-center">
                        <select id="focus-task-select"
                            class="h-11 flex-1 rounded-xl border border-slate-200 bg-slate-50 px-3.5 text-sm font-semibold text-slate-800 outline-none transition focus:border-indigo-500 focus:bg-white dark:border-slate-700 dark:bg-slate-800 dark:text-slate-100">
                            <option value="">-- Free Focus (No specific task) --</option>
                            @foreach ($openTasks as $task)
                                <option value="{{ $task->id }}">
                                    {{ $task->title }} ({{ ucfirst($task->priority) }}{{ $task->category ? ' · '.$task->category : '' }})
                                </option>
                            @endforeach
                        </select>

                        <button type="button" id="focus-complete-task-btn" disabled
                            class="inline-flex h-11 items-center justify-center gap-2 rounded-xl bg-emerald-600 px-4 text-xs font-bold text-white shadow-sm transition hover:bg-emerald-700 disabled:cursor-not-allowed disabled:opacity-45">
                            <x-icon name="check" class="h-4 w-4" />
                            <span data-i18n="mark_done_btn">Mark Done</span>
                        </button>
                    </div>
                </section>
            </div>

            {{-- RIGHT: Synced Streak, Brain Dump & Recent History --}}
            <div class="space-y-6">
                {{-- Synced Daily Streak & Focus Target Card --}}
                <section class="rounded-3xl border border-slate-200/80 bg-gradient-to-br from-slate-900 via-indigo-950 to-slate-900 p-6 text-white shadow-xl">
                    <div class="flex items-start justify-between gap-4">
                        <div>
                            <span class="inline-flex items-center gap-1.5 rounded-full bg-white/10 px-2.5 py-1 text-[10px] font-bold uppercase tracking-wider text-amber-300">
                                <x-icon name="flame" class="h-3.5 w-3.5 text-orange-400" />
                                <span data-i18n="focus_synced_streak">SYNCED WEB + MOBILE STREAK</span>
                            </span>
                            <div class="mt-3 flex items-baseline gap-2">
                                <span class="text-4xl font-black tracking-tight" data-focus-streak-count>{{ $streak['current_streak'] }}</span>
                                <span class="text-sm font-bold text-slate-300" data-i18n="day_streak">Day Productivity Streak!</span>
                            </div>
                            <p class="mt-1 text-xs text-slate-300">
                                <span data-i18n="focus_best_streak">Longest</span>: <strong data-focus-longest-streak>{{ $streak['longest_streak'] }}</strong> ·
                                <span data-i18n="focus_total_active">Active Days</span>: <strong data-focus-active-days>{{ $streak['total_active_days'] }}</strong>
                            </p>
                        </div>
                        <div class="flex h-12 w-12 items-center justify-center rounded-2xl bg-orange-500/20 text-2xl ring-1 ring-orange-400/30">
                            🔥
                        </div>
                    </div>

                    {{-- Weekly M-S Dots --}}
                    <div class="mt-5 grid grid-cols-7 gap-2" data-focus-weekly-dots>
                        @foreach (($streak['weekly_status'] ?? []) as $day)
                            <div class="flex flex-col items-center gap-1.5">
                                <span class="text-[10px] font-bold {{ $day['is_today'] ? 'text-amber-300' : 'text-slate-400' }}">
                                    {{ $day['day_label'] }}
                                </span>
                                <span class="flex h-8 w-8 items-center justify-center rounded-xl text-xs font-extrabold {{ $day['is_completed'] ? 'bg-emerald-500 text-white shadow-md shadow-emerald-500/30' : ($day['is_today'] ? 'border border-amber-400/60 bg-white/10 text-white' : 'bg-white/5 text-slate-400') }}">
                                    {{ $day['is_completed'] ? '✓' : $day['day_number'] }}
                                </span>
                            </div>
                        @endforeach
                    </div>

                    {{-- Daily Target Progress --}}
                    @php
                        $targetTotal = max(1, (int) ($focus['daily_target'] ?? 4));
                        $targetPct = min(100, (int) round((($focus['today_sessions'] ?? 0) / $targetTotal) * 100));
                    @endphp
                    <div class="mt-6 rounded-2xl bg-white/10 p-4 backdrop-blur-sm">
                        <div class="flex items-center justify-between text-xs font-bold">
                            <span data-i18n="focus_daily_target">Daily Focus Target</span>
                            <span>
                                <span data-focus-today-sessions>{{ $focus['today_sessions'] }}</span> /
                                <span data-focus-daily-target>{{ $focus['daily_target'] }}</span>
                                (<span data-focus-today-minutes>{{ $focus['today_minutes'] }}</span>m)
                            </span>
                        </div>
                        <div class="mt-2.5 h-2.5 w-full overflow-hidden rounded-full bg-white/15">
                            <div id="focus-target-bar" class="h-full rounded-full bg-gradient-to-r from-amber-400 to-emerald-400 transition-all duration-500" style="width: {{ $targetPct }}%"></div>
                        </div>
                        <div class="mt-3 flex items-center justify-between text-[11px] text-slate-300">
                            <span data-i18n="focus_adjust_target">Adjust daily goal:</span>
                            <div class="flex items-center gap-1.5">
                                <button type="button" data-focus-target-step="-1" class="flex h-7 w-7 items-center justify-center rounded-lg bg-white/10 font-bold hover:bg-white/20">-</button>
                                <button type="button" data-focus-target-step="1" class="flex h-7 w-7 items-center justify-center rounded-lg bg-white/10 font-bold hover:bg-white/20">+</button>
                            </div>
                        </div>
                    </div>
                </section>

                {{-- Brain Dump / Distraction Scratchpad --}}
                <section class="rounded-3xl border border-slate-200/80 bg-white p-6 shadow-sm dark:border-slate-800 dark:bg-slate-900">
                    <div class="flex items-center justify-between">
                        <div>
                            <h2 class="text-base font-bold text-slate-950 dark:text-white" data-i18n="focus_brain_dump">
                                Brain Dump & Distraction Pad
                            </h2>
                            <p class="text-xs text-slate-500 dark:text-slate-400" data-i18n="focus_brain_dump_sub">
                                Park distracting thoughts fast and convert them into tasks later.
                            </p>
                        </div>
                    </div>

                    <form id="focus-note-form" class="mt-4 flex gap-2">
                        <input type="text" id="focus-note-input" maxlength="200"
                            placeholder="Write a quick thought..."
                            data-i18n-placeholder="focus_note_placeholder"
                            class="h-10 flex-1 rounded-xl border border-slate-200 bg-slate-50 px-3 text-xs font-medium text-slate-800 outline-none transition focus:border-indigo-500 focus:bg-white dark:border-slate-700 dark:bg-slate-800 dark:text-white">
                        <button type="submit"
                            class="inline-flex h-10 items-center justify-center gap-1 rounded-xl bg-indigo-600 px-3.5 text-xs font-bold text-white transition hover:bg-indigo-700">
                            <x-icon name="plus" class="h-3.5 w-3.5" />
                            <span data-i18n="add">Add</span>
                        </button>
                    </form>

                    <div id="focus-notes-list" class="mt-4 space-y-2">
                        <p class="py-3 text-center text-xs text-slate-400" data-i18n="focus_no_notes">
                            No parked thoughts yet. Stay in the zone!
                        </p>
                    </div>
                </section>

                {{-- Recent Synced Focus Sessions --}}
                <section class="rounded-3xl border border-slate-200/80 bg-white p-6 shadow-sm dark:border-slate-800 dark:bg-slate-900">
                    <div class="flex items-center justify-between">
                        <h2 class="text-base font-bold text-slate-950 dark:text-white" data-i18n="focus_recent_sessions">
                            Recent Focus Sessions
                        </h2>
                        <span class="text-xs font-semibold text-slate-400">
                            <span data-focus-total-minutes>{{ $focus['total_minutes'] }}</span>m total
                        </span>
                    </div>

                    <div id="focus-recent-list" class="mt-4 space-y-2.5">
                        @forelse (($focus['recent_sessions'] ?? []) as $session)
                            <div class="flex items-center justify-between rounded-2xl border border-slate-100 bg-slate-50/70 px-3.5 py-2.5 text-xs dark:border-slate-800 dark:bg-slate-800/40">
                                <div class="min-w-0 pr-3">
                                    <p class="truncate font-bold text-slate-800 dark:text-slate-100">
                                        {{ $session['task_title'] ?: ucfirst(str_replace('_', ' ', $session['mode'])) }}
                                    </p>
                                    <p class="text-[11px] text-slate-400">
                                        {{ $session['duration_minutes'] }}m · {{ strtoupper($session['source']) }}
                                    </p>
                                </div>
                                <span class="shrink-0 rounded-full bg-indigo-50 px-2.5 py-1 text-[10px] font-bold text-indigo-700 dark:bg-indigo-950/60 dark:text-indigo-300">
                                    {{ \Carbon\Carbon::parse($session['completed_at'])->diffForHumans() }}
                                </span>
                            </div>
                        @empty
                            <p class="py-3 text-center text-xs text-slate-400" data-i18n="focus_no_sessions">
                                Complete your first session to start tracking deep work across Web & Mobile.
                            </p>
                        @endforelse
                    </div>
                </section>
            </div>
        </div>
    </div>

    {{-- Zen Mode Overlay --}}
    <div id="focus-zen-overlay" class="fixed inset-0 z-50 hidden flex-col items-center justify-center bg-slate-950/95 p-6 text-white backdrop-blur-xl">
        <button type="button" id="focus-zen-close-btn"
            class="absolute right-6 top-6 inline-flex items-center gap-2 rounded-xl border border-white/15 bg-white/10 px-4 py-2 text-xs font-bold text-white transition hover:bg-white/20">
            <x-icon name="x" class="h-4 w-4" />
            <span>Exit Zen (Esc)</span>
        </button>
        <span id="focus-zen-mode-pill" class="rounded-full bg-indigo-500/20 px-4 py-1.5 text-xs font-bold uppercase tracking-widest text-indigo-300 ring-1 ring-indigo-400/30">
            Deep Work
        </span>
        <div id="focus-zen-timer" class="mt-6 font-mono text-7xl font-black tracking-tight sm:text-8xl">
            25:00
        </div>
        <p id="focus-zen-task-label" class="mt-4 max-w-md text-center text-sm text-slate-300">
            Free Focus Session
        </p>
        <div class="mt-8 flex items-center gap-3">
            <button type="button" id="focus-zen-toggle-btn"
                class="inline-flex h-12 min-w-[160px] items-center justify-center gap-2 rounded-2xl bg-indigo-600 px-6 text-sm font-extrabold text-white shadow-lg transition hover:bg-indigo-500">
                Start Focus
            </button>
        </div>
    </div>
@endsection
