@extends('layouts.app')

@section('title', $task->title . ' - WorkMind')

@php
    $priorityConfig = [
        'high' => [
            'label' => 'High Priority',
            'short' => 'High',
            'badge' => 'bg-rose-50 text-rose-700 border-rose-200/80 dark:bg-rose-950/40 dark:text-rose-300 dark:border-rose-900/60',
            'dot' => 'bg-rose-500',
            'accent' => 'text-rose-600 dark:text-rose-400',
        ],
        'medium' => [
            'label' => 'Medium Priority',
            'short' => 'Medium',
            'badge' => 'bg-amber-50 text-amber-700 border-amber-200/80 dark:bg-amber-950/40 dark:text-amber-300 dark:border-amber-900/60',
            'dot' => 'bg-amber-500',
            'accent' => 'text-amber-600 dark:text-amber-400',
        ],
        'low' => [
            'label' => 'Low Priority',
            'short' => 'Low',
            'badge' => 'bg-emerald-50 text-emerald-700 border-emerald-200/80 dark:bg-emerald-950/40 dark:text-emerald-300 dark:border-emerald-900/60',
            'dot' => 'bg-emerald-500',
            'accent' => 'text-emerald-600 dark:text-emerald-400',
        ],
    ];

    $priority = $priorityConfig[$task->priority] ?? $priorityConfig['medium'];

    $statusConfig = [
        'pending' => [
            'label' => 'Pending',
            'badge' => 'bg-amber-50 text-amber-700 border-amber-200/80 dark:bg-amber-950/50 dark:text-amber-300 dark:border-amber-900/60',
            'dot' => 'bg-amber-500',
            'glow' => 'from-amber-400/15 via-transparent to-transparent',
        ],
        'in_progress' => [
            'label' => 'In Progress',
            'badge' => 'bg-blue-50 text-blue-700 border-blue-200/80 dark:bg-blue-950/50 dark:text-blue-300 dark:border-blue-900/60',
            'dot' => 'bg-blue-500',
            'glow' => 'from-blue-400/15 via-transparent to-transparent',
        ],
        'completed' => [
            'label' => 'Completed',
            'badge' => 'bg-emerald-50 text-emerald-700 border-emerald-200/80 dark:bg-emerald-950/50 dark:text-emerald-300 dark:border-emerald-900/60',
            'dot' => 'bg-emerald-500',
            'glow' => 'from-emerald-400/15 via-transparent to-transparent',
        ],
    ];

    $status = $statusConfig[$task->status] ?? $statusConfig['pending'];

    $categoryColors = [
        'Work' => 'bg-indigo-50 text-indigo-700 border-indigo-200/80 dark:bg-indigo-950/50 dark:text-indigo-300 dark:border-indigo-900/60',
        'Personal' => 'bg-purple-50 text-purple-700 border-purple-200/80 dark:bg-purple-950/50 dark:text-purple-300 dark:border-purple-900/60',
        'Urgent' => 'bg-rose-50 text-rose-700 border-rose-200/80 dark:bg-rose-950/50 dark:text-rose-300 dark:border-rose-900/60',
        'Design' => 'bg-pink-50 text-pink-700 border-pink-200/80 dark:bg-pink-950/50 dark:text-pink-300 dark:border-pink-900/60',
        'Dev' => 'bg-sky-50 text-sky-700 border-sky-200/80 dark:bg-sky-950/50 dark:text-sky-300 dark:border-sky-900/60',
        'Study' => 'bg-teal-50 text-teal-700 border-teal-200/80 dark:bg-teal-950/50 dark:text-teal-300 dark:border-teal-900/60',
        'Finance' => 'bg-emerald-50 text-emerald-700 border-emerald-200/80 dark:bg-emerald-950/50 dark:text-emerald-300 dark:border-emerald-900/60',
    ];

    $standardCategories = ['Work', 'Personal', 'Dev', 'Design', 'Urgent', 'Study', 'Finance'];
    if ($task->category && !in_array($task->category, $standardCategories, true)) {
        array_unshift($standardCategories, $task->category);
    }

    $catStyle = $categoryColors[$task->category] ?? 'bg-indigo-50 text-indigo-700 border-indigo-200/80 dark:bg-indigo-950/50 dark:text-indigo-300 dark:border-indigo-900/60';

    $hasSubtasks = $task->subtasks_count > 0;
    $progressPercent = $task->subtasks_progress;

    $subtaskIconPalette = [
        ['icon' => 'book', 'style' => 'bg-blue-50 text-blue-600 border border-blue-100/80 dark:bg-blue-950/50 dark:text-blue-300 dark:border-blue-900/50'],
        ['icon' => 'layers', 'style' => 'bg-purple-50 text-purple-600 border border-purple-100/80 dark:bg-purple-950/50 dark:text-purple-300 dark:border-purple-900/50'],
        ['icon' => 'zap', 'style' => 'bg-emerald-50 text-emerald-600 border border-emerald-100/80 dark:bg-emerald-950/50 dark:text-emerald-300 dark:border-emerald-900/50'],
        ['icon' => 'folder', 'style' => 'bg-amber-50 text-amber-600 border border-amber-100/80 dark:bg-amber-950/50 dark:text-amber-300 dark:border-amber-900/50'],
        ['icon' => 'flask', 'style' => 'bg-rose-50 text-rose-600 border border-rose-100/80 dark:bg-rose-950/50 dark:text-rose-300 dark:border-rose-900/50'],
    ];

    $dueCountdown = null;
    if ($task->due_date && $task->status !== 'completed' && !$task->is_overdue) {
        $today = now()->startOfDay();
        $dueDay = $task->due_date->copy()->startOfDay();
        $daysLeft = (int) $today->diffInDays($dueDay, false);
        if ($daysLeft === 0) {
            $dueCountdown = 'Due Today';
        } elseif ($daysLeft === 1) {
            $dueCountdown = 'Due Tomorrow';
        } elseif ($daysLeft > 1 && $daysLeft <= 14) {
            $dueCountdown = $daysLeft . ' days left';
        }
    }

    $hasCustomDescription = $task->description && $task->description !== 'Created via Nova in WorkMind.';
    $descriptionSummary = 'Keep the goal, requirements, and next steps together in one focused workspace.';
    if ($hasCustomDescription) {
        $cleanDesc = trim(preg_replace('/\s+/', ' ', $task->description));
        if (!empty($cleanDesc)) {
            $descriptionSummary = \Illuminate\Support\Str::limit($cleanDesc, 150);
        }
    }
@endphp

@section('content')
<div class="mx-auto max-w-[1440px] space-y-4" id="task-details-view" data-task-id="{{ $task->id }}" data-task-status="{{ $task->status }}">

    {{-- =========================================================
         1. TOP BREADCRUMB & QUICK ACTION TOOLBAR
    ========================================================== --}}
    <nav class="flex flex-wrap items-center justify-between gap-3">
        <div class="flex items-center gap-2.5">
            <a href="{{ route('tasks.index') }}"
                class="group inline-flex h-10 items-center gap-2 rounded-xl border border-slate-200/90 bg-white px-3.5 text-xs font-bold text-slate-700 shadow-2xs transition hover:border-slate-300 hover:bg-slate-50 dark:border-slate-800 dark:bg-slate-900 dark:text-slate-200 dark:hover:bg-slate-800">
                <x-icon name="arrow-left" class="h-3.5 w-3.5 transition group-hover:-translate-x-0.5" />
                <span data-i18n="back_to_tasks">Back to Tasks</span>
            </a>

            <span class="hidden items-center gap-1.5 rounded-xl border border-slate-200/70 bg-slate-100/70 px-3 py-1.5 font-mono text-xs font-bold text-slate-500 sm:inline-flex dark:border-slate-800 dark:bg-slate-800/70 dark:text-slate-400">
                #{{ $task->id }}
            </span>
        </div>

        <div class="flex flex-wrap items-center gap-2">
            {{-- Live Pin Toggle --}}
            <button type="button"
                data-detail-pin-task
                data-pinned="{{ $task->is_pinned ? 'true' : 'false' }}"
                class="inline-flex h-10 items-center gap-1.5 rounded-xl border px-3.5 text-xs font-bold shadow-2xs transition {{ $task->is_pinned ? 'border-amber-300 bg-amber-50 text-amber-700 dark:border-amber-800 dark:bg-amber-950/50 dark:text-amber-300' : 'border-slate-200/90 bg-white text-slate-600 hover:bg-slate-50 dark:border-slate-800 dark:bg-slate-900 dark:text-slate-300 dark:hover:bg-slate-800' }}">
                <x-icon name="pin" class="h-3.5 w-3.5 {{ $task->is_pinned ? 'text-amber-500' : '' }}" />
                <span class="detail-pin-text">{{ $task->is_pinned ? 'Pinned' : 'Pin' }}</span>
            </button>

            {{-- Focus Session Shortcut --}}
            <a href="{{ route('focus', ['task' => $task->id]) }}"
                class="inline-flex h-10 items-center gap-1.5 rounded-xl border border-indigo-200/90 bg-indigo-50/80 px-3.5 text-xs font-bold text-indigo-700 shadow-2xs transition hover:bg-indigo-100 dark:border-indigo-900/60 dark:bg-indigo-950/50 dark:text-indigo-300 dark:hover:bg-indigo-900/60">
                <x-icon name="timer" class="h-3.5 w-3.5" />
                <span data-i18n="start_focus_session">Start Focus</span>
            </a>

            {{-- Edit Task Button --}}
            <a href="{{ route('tasks.edit', $task) }}"
                data-edit-task-id="{{ $task->id }}"
                class="inline-flex h-10 items-center gap-1.5 rounded-xl border border-slate-200/90 bg-white px-3.5 text-xs font-bold text-slate-700 shadow-2xs transition hover:border-blue-300 hover:bg-blue-50/50 hover:text-blue-600 dark:border-slate-800 dark:bg-slate-900 dark:text-slate-200 dark:hover:border-blue-800 dark:hover:text-blue-400">
                <x-icon name="edit" class="h-3.5 w-3.5" />
                <span data-i18n="edit_task">Edit Task</span>
            </a>

            {{-- More Actions Dropdown --}}
            <div class="relative" data-dropdown>
                <button type="button"
                    data-dropdown-toggle
                    aria-haspopup="menu"
                    aria-expanded="false"
                    class="inline-flex h-10 items-center gap-1.5 rounded-xl border border-slate-200/90 bg-white px-3 text-xs font-bold text-slate-600 shadow-2xs transition hover:bg-slate-50 dark:border-slate-800 dark:bg-slate-900 dark:text-slate-300 dark:hover:bg-slate-800"
                    aria-label="More actions">
                    <x-icon name="more-horizontal" class="h-4 w-4" />
                    <svg viewBox="0 0 24 24" class="h-3 w-3 text-slate-400 transition-transform duration-200" data-dropdown-chevron fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m6 9 6 6 6-6" /></svg>
                </button>

                <div class="wm-dropdown-panel absolute right-0 top-11 z-40 hidden w-52" data-dropdown-menu role="menu">
                    <button type="button" role="menuitem" id="btn-dropdown-ai-breakdown" class="wm-dropdown-item">
                        <span class="wm-opt-badge wm-opt-badge--purple">
                            <x-icon name="sparkles" class="h-3.5 w-3.5" />
                        </span>
                        <span>AI Magic Breakdown</span>
                    </button>

                    <button type="button" role="menuitem" data-copy-task-url="{{ route('tasks.show', $task) }}" class="wm-dropdown-item">
                        <span class="wm-opt-badge wm-opt-badge--indigo">
                            <x-icon name="copy" class="h-3.5 w-3.5" />
                        </span>
                        <span data-i18n="copy_task_link">Copy Task Link</span>
                    </button>

                    <button type="button" role="menuitem" id="btn-dropdown-edit-title" class="wm-dropdown-item">
                        <span class="wm-opt-badge wm-opt-badge--blue">
                            <x-icon name="edit" class="h-3.5 w-3.5" />
                        </span>
                        <span>Rename Title Inline</span>
                    </button>

                    <div class="wm-dropdown-divider"></div>

                    <form method="POST" action="{{ route('tasks.destroy', $task) }}" data-confirm="Delete this task?">
                        @csrf
                        @method('DELETE')
                        <button type="submit" role="menuitem" class="wm-dropdown-item wm-dropdown-item--danger">
                            <x-icon name="trash" class="h-3.5 w-3.5" />
                            <span>Delete Task</span>
                        </button>
                    </form>
                </div>
            </div>
        </div>
    </nav>


    {{-- =========================================================
         2. HERO HEADER CARD WITH LIVE STATUS & 3D ILLUSTRATION
    ========================================================== --}}
    <section class="task-detail-card task-detail-hero task-detail-reveal relative rounded-[1.75rem] border border-slate-200/80 bg-white p-6 shadow-[0_8px_30px_-22px_rgba(15,23,42,0.35)] sm:p-7 lg:p-8 dark:border-slate-800 dark:bg-slate-900 dark:shadow-none" style="--task-card-index: 0">
        {{-- Clipped background ambient aura --}}
        <div class="pointer-events-none absolute inset-0 overflow-hidden rounded-[1.75rem]">
            <div id="hero-aura-glow" class="absolute -right-20 -top-20 h-80 w-80 rounded-full bg-gradient-to-br {{ $status['glow'] }} blur-3xl transition-all duration-700"></div>
        </div>

        <div class="relative flex flex-col justify-between gap-7 md:flex-row md:items-center lg:gap-10">
            {{-- Left: Badges, Inline-Editable Title, Summary & Status Switcher --}}
            <div class="min-w-0 flex-1 space-y-4">
                {{-- Badges Row --}}
                <div class="flex flex-wrap items-center gap-2">
                    {{-- Status Badge --}}
                    <span id="hero-status-badge"
                        class="inline-flex items-center gap-1.5 rounded-full border px-3 py-1 text-xs font-bold tracking-wide {{ $status['badge'] }}">
                        <span id="hero-status-dot" class="h-2 w-2 rounded-full {{ $status['dot'] }} animate-pulse"></span>
                        <span id="hero-status-text">{{ $status['label'] }}</span>
                    </span>

                    {{-- Priority Badge (Synced live with Properties dropdown) --}}
                    <span id="hero-priority-badge" class="inline-flex items-center gap-1.5 rounded-full border px-3 py-1 text-xs font-bold tracking-wide {{ $priority['badge'] }}">
                        <x-icon name="flag" class="h-3.5 w-3.5" />
                        <span id="hero-priority-text">{{ $priority['label'] }}</span>
                    </span>

                    {{-- Category Pill (Synced live with Properties dropdown) --}}
                    <span id="hero-category-badge" class="{{ $task->category ? 'inline-flex' : 'hidden' }} items-center gap-1.5 rounded-full border px-3 py-1 text-xs font-bold tracking-wide {{ $catStyle }}">
                        <x-icon name="layers" class="h-3 w-3" />
                        <span id="hero-category-text">{{ $task->category }}</span>
                    </span>

                    {{-- Overdue or Due Countdown Badge --}}
                    @if($task->is_overdue)
                        <span id="hero-due-badge" class="inline-flex items-center gap-1.5 rounded-full border border-rose-200 bg-rose-50 px-3 py-1 text-xs font-bold text-rose-700 dark:border-rose-900/60 dark:bg-rose-950/60 dark:text-rose-300">
                            <span class="h-1.5 w-1.5 rounded-full bg-rose-500 animate-ping"></span>
                            <span>Overdue</span>
                        </span>
                    @elseif($dueCountdown)
                        <span id="hero-due-badge" class="inline-flex items-center gap-1.5 rounded-full border border-sky-200 bg-sky-50 px-3 py-1 text-xs font-bold text-sky-700 dark:border-sky-900/60 dark:bg-sky-950/50 dark:text-sky-300">
                            <x-icon name="clock" class="h-3 w-3" />
                            <span>{{ $dueCountdown }}</span>
                        </span>
                    @endif
                </div>

                {{-- Task Title + Quick Inline Rename --}}
                <div id="hero-title-display-wrap" class="group/title flex items-start gap-2.5">
                    <h1 id="hero-task-title"
                        class="break-words text-2xl font-black tracking-tight text-slate-950 sm:text-3xl lg:text-4xl dark:text-white transition-colors duration-200 {{ $task->status === 'completed' ? 'line-through text-slate-400 dark:text-slate-500' : '' }}">
                        {{ $task->title }}
                    </h1>
                    <button type="button"
                        id="btn-trigger-edit-title"
                        class="mt-1.5 inline-flex h-8 w-8 shrink-0 items-center justify-center rounded-xl border border-transparent text-slate-400 opacity-0 transition group-hover/title:opacity-100 hover:border-slate-200 hover:bg-slate-50 hover:text-indigo-600 focus:opacity-100 dark:hover:border-slate-700 dark:hover:bg-slate-800 dark:hover:text-indigo-400"
                        title="Quick rename title">
                        <x-icon name="edit" class="h-4 w-4" />
                    </button>
                </div>

                <form id="form-edit-title" class="hidden max-w-2xl space-y-2.5">
                    <input type="text"
                        id="input-edit-title"
                        value="{{ $task->title }}"
                        maxlength="255"
                        required
                        class="h-12 w-full rounded-2xl border border-indigo-300 bg-white px-4 text-lg font-extrabold text-slate-950 outline-none ring-4 ring-indigo-100 dark:border-indigo-700 dark:bg-slate-800 dark:text-white dark:ring-indigo-900/40">
                    <div class="flex items-center gap-2">
                        <button type="submit" class="rounded-xl bg-indigo-600 px-4 py-1.5 text-xs font-bold text-white shadow-2xs hover:bg-indigo-700">
                            Save Title
                        </button>
                        <button type="button" id="btn-cancel-edit-title" class="rounded-xl border border-slate-200 bg-white px-3.5 py-1.5 text-xs font-bold text-slate-600 hover:bg-slate-50 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300">
                            Cancel
                        </button>
                    </div>
                </form>

                {{-- Subtitle / Summary snippet --}}
                <p id="hero-task-summary" class="max-w-3xl text-sm leading-6 text-slate-500 sm:text-[15px] dark:text-slate-400">
                    {{ $descriptionSummary }}
                </p>

                {{-- 1-Click Segmented Status Switcher & Primary Completion CTA --}}
                <div class="pt-1">
                    <p class="mb-2 text-[11px] font-extrabold uppercase tracking-wider text-slate-400 dark:text-slate-500">Workflow Stage</p>
                    <div class="flex flex-wrap items-center gap-3">
                        <div class="inline-flex max-w-full flex-wrap items-center rounded-2xl border border-slate-200/80 bg-slate-100/85 p-1 dark:border-slate-800 dark:bg-slate-800/85" role="group" aria-label="Task Status Selector">
                            <button type="button"
                                data-set-status="pending"
                                class="status-segment-btn flex items-center gap-1.5 rounded-xl px-3.5 py-2 text-xs font-bold transition-all duration-200 {{ $task->status === 'pending' ? 'bg-white text-amber-700 shadow-2xs border border-slate-200/80 dark:bg-slate-900 dark:text-amber-400 dark:border-slate-700' : 'text-slate-600 hover:text-slate-900 dark:text-slate-400 dark:hover:text-white' }}">
                                <span class="h-2 w-2 rounded-full bg-amber-500"></span>
                                <span data-i18n="pending">Pending</span>
                            </button>

                            <button type="button"
                                data-set-status="in_progress"
                                class="status-segment-btn flex items-center gap-1.5 rounded-xl px-3.5 py-2 text-xs font-bold transition-all duration-200 {{ $task->status === 'in_progress' ? 'bg-white text-blue-600 shadow-2xs border border-slate-200/80 dark:bg-slate-900 dark:text-blue-400 dark:border-slate-700' : 'text-slate-600 hover:text-slate-900 dark:text-slate-400 dark:hover:text-white' }}">
                                <span class="h-2 w-2 rounded-full bg-blue-500"></span>
                                <span data-i18n="in_progress">In Progress</span>
                            </button>

                            <button type="button"
                                data-set-status="completed"
                                class="status-segment-btn flex items-center gap-1.5 rounded-xl px-3.5 py-2 text-xs font-bold transition-all duration-200 {{ $task->status === 'completed' ? 'bg-white text-emerald-600 shadow-2xs border border-slate-200/80 dark:bg-slate-900 dark:text-emerald-400 dark:border-slate-700' : 'text-slate-600 hover:text-slate-900 dark:text-slate-400 dark:hover:text-white' }}">
                                <span class="h-2 w-2 rounded-full bg-emerald-500"></span>
                                <span data-i18n="completed">Completed</span>
                            </button>
                        </div>

                        @if ($task->status !== 'completed')
                            <div id="hero-mark-done-container">
                                <button
                                    type="button"
                                    id="btn-hero-mark-done"
                                    class="inline-flex h-10 items-center gap-1.5 rounded-xl bg-emerald-600 px-4 text-xs font-bold text-white shadow-md shadow-emerald-600/20 transition hover:bg-emerald-700 active:scale-95"
                                    title="Mark task as completed"
                                >
                                    <x-icon name="check-circle" class="h-4 w-4" />
                                    <span data-i18n="mark_done_btn">Mark as Done</span>
                                </button>
                            </div>
                        @endif
                    </div>
                </div>
            </div>

            {{-- Right: Layered 3D Isometric Productivity Visual --}}
            <div class="task-detail-visual relative hidden shrink-0 items-center justify-center p-2 sm:flex lg:p-4" aria-hidden="true">
                <div class="absolute inset-0 rounded-full bg-indigo-400/20 blur-2xl"></div>

                <div class="task-detail-visual-stage relative h-44 w-52 lg:h-48 lg:w-60">
                    <div class="task-detail-depth-layer task-detail-depth-layer--back absolute inset-0 rounded-2xl"></div>
                    <div class="task-detail-depth-layer task-detail-depth-layer--middle absolute inset-0 rounded-2xl"></div>

                    <div class="task-detail-visual-card absolute inset-0 rounded-2xl border border-white/70 bg-gradient-to-br from-white/95 via-blue-50/80 to-indigo-100/70 p-4 shadow-[0_24px_55px_-18px_rgba(37,99,235,0.42)] backdrop-blur-md dark:border-slate-700/70 dark:from-slate-800/95 dark:via-slate-850 dark:to-slate-900">
                        <div class="task-visual-header flex items-center justify-between border-b border-slate-100/80 pb-2.5 dark:border-slate-700/60">
                            <div class="flex items-center gap-1.5">
                                <span class="h-2 w-2 rounded-full bg-indigo-400/80"></span>
                                <span class="h-2 w-2 rounded-full bg-slate-300/70 dark:bg-slate-600"></span>
                                <span class="h-2 w-2 rounded-full bg-slate-200/70 dark:bg-slate-700"></span>
                            </div>
                            <span id="visual-progress-pill" class="rounded-full bg-indigo-500/10 px-2 py-0.5 text-[10px] font-extrabold text-indigo-600 dark:text-indigo-300">
                                {{ $hasSubtasks ? $progressPercent . '%' : 'Active' }}
                            </span>
                        </div>

                        <div class="task-visual-content mt-4 space-y-3">
                            <div class="flex items-center gap-3">
                                <span class="task-visual-check flex h-9 w-9 shrink-0 items-center justify-center rounded-xl bg-indigo-600 text-white shadow-lg shadow-indigo-500/25">
                                    <x-icon name="task-logo" class="h-5 w-5" />
                                </span>
                                <div class="min-w-0 flex-1 space-y-1.5">
                                    <span class="block h-2 w-4/5 rounded-full bg-indigo-200/90 dark:bg-indigo-800/70"></span>
                                    <span class="block h-1.5 w-3/5 rounded-full bg-slate-200/90 dark:bg-slate-700"></span>
                                </div>
                            </div>
                            <div class="flex items-center gap-3">
                                <span class="task-visual-check task-visual-check--second flex h-5 w-5 shrink-0 items-center justify-center rounded-full bg-emerald-500 text-white">
                                    <x-icon name="check" class="h-3 w-3 stroke-[3]" />
                                </span>
                                <span class="block h-2 flex-1 rounded-full bg-slate-200/80 dark:bg-slate-700"></span>
                            </div>
                            <div class="h-1.5 overflow-hidden rounded-full bg-slate-200/70 dark:bg-slate-700/80">
                                <span class="task-visual-progress block h-full rounded-full bg-gradient-to-r from-blue-500 to-indigo-500"></span>
                            </div>
                        </div>

                        <div class="task-visual-float-badge absolute -right-3 -top-3 flex h-9 w-9 items-center justify-center rounded-xl bg-gradient-to-br from-purple-500 to-indigo-600 text-white shadow-lg shadow-purple-500/30 ring-2 ring-white dark:ring-slate-900">
                            <x-icon name="sparkles" class="h-4 w-4" />
                        </div>

                        <div class="task-visual-success absolute -bottom-2 -right-2 flex h-8 w-8 items-center justify-center rounded-xl bg-gradient-to-br from-emerald-400 to-teal-500 text-white shadow-lg shadow-emerald-500/30 ring-2 ring-white dark:ring-slate-900">
                            <x-icon name="check" class="h-4 w-4 stroke-[3]" />
                        </div>
                    </div>
                </div>
            </div>
        </div>
    </section>


    {{-- =========================================================
         3. MAIN 2-COLUMN PRODUCTIVITY WORKSPACE
    ========================================================== --}}
    <div class="grid grid-cols-1 gap-4 lg:grid-cols-12">

        {{-- =====================================================
             LEFT COLUMN (8 cols): DESCRIPTION, TAGS & CHECKLIST
        ====================================================== --}}
        <div class="space-y-4 lg:col-span-8">

            {{-- 1. DESCRIPTION & TAGS CARD --}}
            <section class="task-detail-card task-detail-reveal rounded-[1.75rem] border border-slate-200/80 bg-white p-5 shadow-[0_8px_30px_-22px_rgba(15,23,42,0.35)] sm:p-6 lg:p-7 dark:border-slate-800 dark:bg-slate-900 dark:shadow-none" style="--task-card-index: 1">
                <div class="flex flex-wrap items-center justify-between gap-3 pb-4">
                    <div class="flex items-center gap-3">
                        <span class="flex h-9 w-9 items-center justify-center rounded-xl bg-indigo-50 text-indigo-600 dark:bg-indigo-950/60 dark:text-indigo-400">
                            <x-icon name="clipboard" class="h-4.5 w-4.5" />
                        </span>
                        <div>
                            <h2 class="text-base font-bold text-slate-950 dark:text-white" data-i18n="description">Description</h2>
                            <p class="text-xs text-slate-400 dark:text-slate-500">Context, requirements, notes, and helpful links.</p>
                        </div>
                    </div>

                    <div class="flex items-center gap-2">
                        <button type="button"
                            id="btn-copy-desc"
                            class="inline-flex items-center gap-1.5 rounded-xl border border-slate-200/80 bg-slate-50/70 px-3 py-1.5 text-xs font-bold text-slate-600 transition hover:bg-slate-100 hover:text-slate-900 dark:border-slate-800 dark:bg-slate-800/70 dark:text-slate-300 dark:hover:bg-slate-800"
                            title="Copy description">
                            <x-icon name="copy" class="h-3.5 w-3.5" />
                            <span id="copy-desc-label">Copy</span>
                        </button>
                        <button type="button"
                            id="btn-toggle-edit-desc"
                            class="inline-flex items-center gap-1.5 rounded-xl border border-indigo-200/80 bg-indigo-50/70 px-3 py-1.5 text-xs font-bold text-indigo-700 transition hover:bg-indigo-100 dark:border-indigo-900/50 dark:bg-indigo-950/40 dark:text-indigo-300 dark:hover:bg-indigo-900/60">
                            <x-icon name="edit" class="h-3.5 w-3.5" />
                            <span id="text-edit-desc-action">Edit</span>
                        </button>
                    </div>
                </div>

                {{-- Description Display View --}}
                <div id="desc-view-container" class="mt-1">
                    <div class="min-h-24 rounded-2xl border border-slate-100 border-l-4 border-l-indigo-500 bg-slate-50/70 p-4 text-sm leading-relaxed text-slate-700 sm:p-5 dark:border-slate-800/80 dark:border-l-indigo-400 dark:bg-slate-800/45 dark:text-slate-300">
                        <p id="desc-text-content" class="whitespace-pre-wrap break-words">{{ $task->description ?: 'No detailed description added yet. Click Edit to add notes, goals, or requirements.' }}</p>
                    </div>
                </div>

                {{-- Inline Edit Description Form --}}
                <form id="form-edit-description" class="mt-2 hidden space-y-3">
                    <textarea id="input-edit-description"
                        rows="5"
                        class="min-h-36 w-full resize-y rounded-2xl border border-slate-200 bg-white p-4 text-sm leading-6 text-slate-800 outline-none placeholder:text-slate-400 focus:border-indigo-500 focus:ring-4 focus:ring-indigo-100 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-200 dark:placeholder:text-slate-500 dark:focus:ring-indigo-900/40"
                        placeholder="Write task details, acceptance criteria, or notes... (Ctrl + Enter to save)">{{ $task->description }}</textarea>
                    <div class="flex items-center justify-between gap-2">
                        <span class="text-[11px] font-medium text-slate-400">Tip: Press Ctrl + Enter to save quickly</span>
                        <div class="flex items-center gap-2">
                            <button type="button" id="btn-cancel-desc" class="rounded-xl border border-slate-200 bg-white px-3.5 py-2 text-xs font-bold text-slate-600 hover:bg-slate-50 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300">
                                Cancel
                            </button>
                            <button type="submit" class="rounded-xl bg-indigo-600 px-4 py-2 text-xs font-bold text-white shadow-2xs hover:bg-indigo-700">
                                Save Description
                            </button>
                        </div>
                    </div>
                </form>

                {{-- Interactive Tags Section --}}
                <div class="mt-6 border-t border-slate-100 pt-5 dark:border-slate-800">
                    <div class="mb-3 flex items-center justify-between">
                        <div class="flex items-center gap-2">
                            <x-icon name="tag" class="h-3.5 w-3.5 text-indigo-500" />
                            <span class="text-xs font-extrabold uppercase tracking-wider text-slate-700 dark:text-slate-300">Tags</span>
                        </div>

                        <button type="button"
                            id="btn-add-tag-trigger"
                            class="inline-flex items-center gap-1 rounded-lg border border-slate-200/90 bg-white px-2.5 py-1 text-[11px] font-bold text-slate-600 transition hover:border-indigo-300 hover:text-indigo-600 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300"
                            title="Add tag">
                            <x-icon name="plus" class="h-3 w-3" />
                            <span>Add Tag</span>
                        </button>
                    </div>

                    {{-- Inline Add Tag Form --}}
                    <form id="form-inline-add-tag" class="mb-3 hidden flex-wrap items-center gap-2">
                        <input type="text"
                            id="input-inline-new-tag"
                            placeholder="Type tag name (e.g. backend, urgent)..."
                            class="h-9 flex-1 min-w-[180px] rounded-xl border border-slate-200 bg-white px-3 text-xs font-medium text-slate-800 outline-none focus:border-indigo-500 focus:ring-2 focus:ring-indigo-100 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-200">
                        <button type="submit" class="h-9 rounded-xl bg-indigo-600 px-3.5 text-xs font-bold text-white hover:bg-indigo-700">
                            Add
                        </button>
                        <button type="button" id="btn-cancel-inline-tag" class="h-9 rounded-xl border border-slate-200 px-2.5 text-xs font-bold text-slate-500 hover:bg-slate-50 dark:border-slate-700">
                            ✕
                        </button>
                    </form>

                    {{-- Tags Chips Container with Remove Support --}}
                    <div class="flex flex-wrap gap-2" id="detail-tags-container" aria-label="Tags">
                        @if($task->tags && count($task->tags) > 0)
                            @foreach($task->tags as $tag)
                                <span data-tag-chip="{{ $tag }}" class="group inline-flex items-center gap-1.5 rounded-xl border border-indigo-100 bg-indigo-50/75 px-3 py-1 text-xs font-bold text-indigo-700 transition hover:bg-indigo-100/80 dark:border-indigo-900/50 dark:bg-indigo-950/45 dark:text-indigo-300">
                                    <span class="text-indigo-400">#</span>
                                    <span class="tag-chip-text">{{ $tag }}</span>
                                    <button type="button" data-remove-detail-tag="{{ $tag }}" class="ml-0.5 rounded text-indigo-400 transition hover:text-rose-600 dark:hover:text-rose-400" title="Remove tag" aria-label="Remove tag {{ $tag }}">×</button>
                                </span>
                            @endforeach
                        @else
                            <span class="text-xs text-slate-400 dark:text-slate-500" id="tags-empty-hint">No tags attached yet. Click + Add Tag to organize.</span>
                        @endif
                    </div>
                </div>
            </section>


            {{-- 2. CHECKLIST & MILESTONES CARD --}}
            <section class="task-detail-card task-detail-reveal rounded-[1.75rem] border border-slate-200/80 bg-white p-5 shadow-[0_8px_30px_-22px_rgba(15,23,42,0.35)] sm:p-6 lg:p-7 dark:border-slate-800 dark:bg-slate-900 dark:shadow-none" id="checklist-card" style="--task-card-index: 2">
                <div class="flex flex-wrap items-center justify-between gap-3 pb-4">
                    <div class="flex items-center gap-3">
                        <span class="flex h-9 w-9 items-center justify-center rounded-xl bg-emerald-50 text-emerald-600 dark:bg-emerald-950/60 dark:text-emerald-400">
                            <x-icon name="check-circle" class="h-4.5 w-4.5" />
                        </span>
                        <div>
                            <div class="flex items-center gap-2">
                                <h2 class="text-base font-bold text-slate-950 dark:text-white">Checklist</h2>
                                <span id="checklist-counter-badge" class="rounded-full bg-slate-100 px-2.5 py-0.5 text-xs font-extrabold text-slate-600 dark:bg-slate-800 dark:text-slate-300">
                                    <span id="detail-completed-count">{{ $task->completed_subtasks_count }}</span>/<span id="detail-total-count">{{ $task->subtasks_count }}</span>
                                </span>
                            </div>
                            <p class="text-xs text-slate-400 dark:text-slate-500">Break work down into clear, actionable milestones.</p>
                        </div>
                    </div>

                    <div class="flex flex-wrap items-center gap-2">
                        {{-- Quick Checklist Filter Pills --}}
                        <div class="inline-flex items-center rounded-xl border border-slate-200/80 bg-slate-100/80 p-0.5 text-[11px] font-bold dark:border-slate-800 dark:bg-slate-800/80" id="checklist-filter-group">
                            <button type="button" data-subtask-filter="all" class="rounded-lg bg-white px-2.5 py-1 text-slate-800 shadow-2xs dark:bg-slate-900 dark:text-white" data-i18n="all_items">All</button>
                            <button type="button" data-subtask-filter="remaining" class="rounded-lg px-2.5 py-1 text-slate-500 hover:text-slate-800 dark:text-slate-400 dark:hover:text-white" data-i18n="remaining_items">Remaining</button>
                            <button type="button" data-subtask-filter="done" class="rounded-lg px-2.5 py-1 text-slate-500 hover:text-slate-800 dark:text-slate-400 dark:hover:text-white" data-i18n="completed_items">Done</button>
                        </div>

                        {{-- AI Magic Breakdown Pill Button --}}
                        <button type="button"
                            id="btn-detail-ai-breakdown"
                            data-ai-detail-breakdown="{{ $task->id }}"
                            class="inline-flex items-center gap-1.5 rounded-xl border border-purple-200/80 bg-purple-50/85 px-3.5 py-1.5 text-xs font-bold text-purple-700 shadow-2xs transition hover:border-purple-300 hover:bg-purple-100 dark:border-purple-900/60 dark:bg-purple-950/50 dark:text-purple-300 dark:hover:bg-purple-900/60"
                            title="Generate smart subtasks using Nova AI">
                            <x-icon name="sparkles" class="h-3.5 w-3.5 text-purple-600 dark:text-purple-400" />
                            <span>AI Breakdown</span>
                        </button>
                    </div>
                </div>

                {{-- Sleek Gradient Progress Bar --}}
                <div class="mt-1 flex items-center gap-3" id="checklist-progress-container">
                    <div class="h-2 flex-1 overflow-hidden rounded-full bg-slate-100 dark:bg-slate-800">
                        <div id="detail-progress-bar"
                            class="h-full rounded-full bg-gradient-to-r from-indigo-500 via-blue-500 to-emerald-500 transition-all duration-500"
                            style="width: {{ $progressPercent }}%"></div>
                    </div>
                    <span id="detail-progress-percent" class="text-xs font-extrabold text-emerald-600 dark:text-emerald-400">{{ $progressPercent }}%</span>
                </div>

                {{-- Subtasks List --}}
                <div class="mt-5 space-y-2.5" id="detail-subtasks-list">
                    @forelse($task->subtasks ?? [] as $index => $subtask)
                        @php
                            $stId = $subtask['id'] ?? (string) \Illuminate\Support\Str::uuid();
                            $isDone = !empty($subtask['completed']);
                            $iconData = $subtaskIconPalette[$index % count($subtaskIconPalette)];
                        @endphp
                        <div class="subtask-row-item group flex items-center justify-between gap-3 rounded-2xl border border-slate-100 bg-white p-3.5 shadow-2xs hover:border-indigo-200/70 hover:shadow-xs dark:border-slate-800/80 dark:bg-slate-900 dark:hover:border-slate-700"
                            data-subtask-item-id="{{ $stId }}"
                            data-subtask-done="{{ $isDone ? 'true' : 'false' }}">
                            <label class="flex min-w-0 flex-1 cursor-pointer items-center gap-3">
                                <input type="checkbox"
                                    data-task-subtask-toggle="{{ $task->id }}"
                                    data-subtask-id="{{ $stId }}"
                                    {{ $isDone ? 'checked' : '' }}
                                    class="h-5 w-5 rounded-lg border-slate-300 text-emerald-600 focus:ring-0 dark:border-slate-600 dark:bg-slate-800 transition cursor-pointer">

                                <span class="flex h-8 w-8 shrink-0 items-center justify-center rounded-xl {{ $iconData['style'] }}">
                                    <x-icon :name="$iconData['icon']" class="h-4 w-4" />
                                </span>

                                <span class="subtask-title-text break-words text-xs sm:text-sm font-semibold transition-colors duration-200 {{ $isDone ? 'line-through text-slate-400 dark:text-slate-500' : 'text-slate-800 dark:text-slate-200' }}">
                                    {{ $subtask['title'] }}
                                </span>
                            </label>

                            <div class="flex items-center gap-1">
                                <button type="button"
                                    data-delete-subtask-id="{{ $stId }}"
                                    class="rounded-lg p-1.5 text-slate-400 opacity-75 transition hover:bg-rose-50 hover:text-rose-600 sm:opacity-0 sm:group-hover:opacity-100 dark:hover:bg-rose-950/40 dark:hover:text-rose-400"
                                    title="Delete milestone">
                                    <x-icon name="trash" class="h-3.5 w-3.5" />
                                </button>
                            </div>
                        </div>
                    @empty
                        <div id="checklist-empty-state" class="rounded-2xl border border-dashed border-slate-200 bg-slate-50/50 p-7 text-center dark:border-slate-800 dark:bg-slate-800/20">
                            <span class="mx-auto flex h-11 w-11 items-center justify-center rounded-2xl bg-emerald-50 text-emerald-600 dark:bg-emerald-950/60 dark:text-emerald-400">
                                <x-icon name="check-circle" class="h-5 w-5" />
                            </span>
                            <p class="mt-2.5 text-sm font-bold text-slate-800 dark:text-slate-200">No checklist items yet</p>
                            <p class="mt-1 text-xs text-slate-400">Add milestones below or click AI Breakdown to generate smart steps automatically.</p>
                        </div>
                    @endforelse
                </div>

                {{-- Inline Add New Subtask Form --}}
                <form id="form-add-subtask" class="mt-5 flex items-center gap-2">
                    @csrf
                    <input type="text"
                        id="input-new-subtask"
                        placeholder="Add a new checklist milestone... (Press Enter)"
                        class="h-11 flex-1 rounded-xl border border-slate-200/90 bg-slate-50/60 px-4 text-xs sm:text-sm font-medium text-slate-800 placeholder:text-slate-400 outline-none transition focus:border-indigo-500 focus:bg-white focus:ring-3 focus:ring-indigo-100 dark:border-slate-700 dark:bg-slate-800/60 dark:text-slate-200 dark:placeholder:text-slate-500 dark:focus:ring-indigo-900/40"
                        required>
                    <button type="submit"
                        class="inline-flex h-11 items-center gap-1.5 rounded-xl bg-indigo-600 px-4 text-xs font-bold text-white shadow-2xs transition hover:bg-indigo-700 active:scale-95">
                        <x-icon name="plus" class="h-3.5 w-3.5" />
                        <span>Add Step</span>
                    </button>
                </form>
            </section>
        </div>


        {{-- =====================================================
             RIGHT COLUMN (4 cols): PROPERTIES & TIMELINE
        ====================================================== --}}
        <div class="space-y-4 lg:col-span-4">

            {{-- 1. INTERACTIVE PROPERTIES CARD WITH BEAUTIFUL PILL DROPDOWNS --}}
            <section class="task-detail-card task-detail-reveal rounded-[1.75rem] border border-slate-200/80 bg-white p-5 shadow-[0_8px_30px_-22px_rgba(15,23,42,0.35)] sm:p-6 dark:border-slate-800 dark:bg-slate-900 dark:shadow-none" style="--task-card-index: 1">
                <div class="flex items-center justify-between border-b border-slate-100 pb-3.5 dark:border-slate-800">
                    <div class="flex items-center gap-2">
                        <span class="flex h-7 w-7 items-center justify-center rounded-lg bg-indigo-50 text-indigo-600 dark:bg-indigo-950/60 dark:text-indigo-400">
                            <x-icon name="settings" class="h-3.5 w-3.5" />
                        </span>
                        <h3 class="text-xs font-extrabold uppercase tracking-wider text-slate-900 dark:text-white">Properties</h3>
                    </div>
                    <span class="rounded-lg bg-slate-100 px-2 py-0.5 font-mono text-[11px] font-bold text-slate-500 dark:bg-slate-800 dark:text-slate-400">#{{ $task->id }}</span>
                </div>

                <div class="divide-y divide-slate-100 text-xs dark:divide-slate-800/80">
                    {{-- Status Row with Dynamic Custom Pill Dropdown --}}
                    <div class="flex items-center justify-between gap-3 py-3">
                        <span class="flex items-center gap-2 font-semibold text-slate-500 dark:text-slate-400">
                            <x-icon name="circle" class="h-3.5 w-3.5" />
                            <span data-i18n="status">Status</span>
                        </span>
                        <div>
                            <select id="select-prop-status" name="status" data-select-variant="pill" aria-label="Task status">
                                <option value="pending" @selected($task->status === 'pending') data-i18n="pending">Pending</option>
                                <option value="in_progress" @selected($task->status === 'in_progress') data-i18n="in_progress">In Progress</option>
                                <option value="completed" @selected($task->status === 'completed') data-i18n="completed">Completed</option>
                            </select>
                        </div>
                    </div>

                    {{-- Priority Row with Dynamic Custom Pill Dropdown --}}
                    <div class="flex items-center justify-between gap-3 py-3">
                        <span class="flex items-center gap-2 font-semibold text-slate-500 dark:text-slate-400">
                            <x-icon name="flag" class="h-3.5 w-3.5" />
                            <span data-i18n="priority">Priority</span>
                        </span>
                        <div>
                            <select id="select-prop-priority" name="priority" data-select-variant="pill" aria-label="Task priority">
                                <option value="low" @selected($task->priority === 'low')>Low Priority</option>
                                <option value="medium" @selected($task->priority === 'medium')>Medium Priority</option>
                                <option value="high" @selected($task->priority === 'high')>High Priority</option>
                            </select>
                        </div>
                    </div>

                    {{-- Category Row with Dynamic Custom Pill Dropdown --}}
                    <div class="flex items-center justify-between gap-3 py-3">
                        <span class="flex items-center gap-2 font-semibold text-slate-500 dark:text-slate-400">
                            <x-icon name="layers" class="h-3.5 w-3.5" />
                            <span data-i18n="category">Category</span>
                        </span>
                        <div>
                            <select id="select-prop-category" name="category" data-select-variant="pill" aria-label="Task category">
                                <option value="">None</option>
                                @foreach ($standardCategories as $catName)
                                    <option value="{{ $catName }}" @selected($task->category === $catName)>{{ $catName }}</option>
                                @endforeach
                            </select>
                        </div>
                    </div>

                    {{-- Due Date Row (Inline Quick Date Editor!) --}}
                    <div class="py-3">
                        <div class="flex items-center justify-between gap-3">
                            <span class="flex items-center gap-2 font-semibold text-slate-500 dark:text-slate-400">
                                <x-icon name="calendar" class="h-3.5 w-3.5" />
                                <span data-i18n="due_date">Due Date</span>
                            </span>
                            <button type="button"
                                id="btn-toggle-due-editor"
                                class="inline-flex items-center gap-1.5 rounded-full border {{ $task->is_overdue ? 'border-rose-200 bg-rose-50/80 text-rose-700 dark:border-rose-900/60 dark:bg-rose-950/40 dark:text-rose-300' : 'border-slate-200/90 bg-slate-50/70 text-slate-700 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-200' }} px-3 py-1 text-xs font-bold shadow-2xs transition hover:border-indigo-300 dark:hover:border-indigo-600">
                                <span id="prop-due-dot" class="h-1.5 w-1.5 rounded-full {{ $task->is_overdue ? 'bg-rose-500' : ($task->due_date ? 'bg-indigo-500' : 'bg-slate-400') }}"></span>
                                <span id="prop-due-label">{{ $task->due_date ? $task->due_date->format('M j, Y') : 'Set due date' }}</span>
                                <x-icon name="chevron-down" class="h-3 w-3 opacity-60" />
                            </button>
                        </div>
                        <div id="inline-due-editor" class="inline-date-popover mt-2.5 hidden rounded-xl border border-slate-200/80 bg-slate-50/80 p-2.5 dark:border-slate-800 dark:bg-slate-800/70">
                            <div class="flex items-center gap-1.5">
                                <input type="date" id="input-prop-due-date" value="{{ $task->due_date?->format('Y-m-d') ?? '' }}"
                                    class="h-8 flex-1 rounded-lg border border-slate-200 bg-white px-2.5 text-xs font-semibold text-slate-800 outline-none focus:border-indigo-500 dark:border-slate-700 dark:bg-slate-900 dark:text-white">
                                <button type="button" id="btn-save-due-date" class="h-8 rounded-lg bg-indigo-600 px-2.5 text-[11px] font-bold text-white hover:bg-indigo-700">Save</button>
                                <button type="button" id="btn-clear-due-date" class="h-8 rounded-lg border border-slate-200 bg-white px-2 text-[11px] font-bold text-rose-600 hover:bg-rose-50 dark:border-slate-700 dark:bg-slate-900 dark:text-rose-400">Clear</button>
                            </div>
                        </div>
                    </div>

                    {{-- End Date Row (Inline Quick Date Editor!) --}}
                    <div class="py-3">
                        <div class="flex items-center justify-between gap-3">
                            <span class="flex items-center gap-2 font-semibold text-slate-500 dark:text-slate-400">
                                <x-icon name="clock" class="h-3.5 w-3.5" />
                                <span data-i18n="end_date">End Date</span>
                            </span>
                            <button type="button"
                                id="btn-toggle-end-editor"
                                class="inline-flex items-center gap-1.5 rounded-full border border-slate-200/90 bg-slate-50/70 px-3 py-1 text-xs font-bold text-slate-700 shadow-2xs transition hover:border-purple-300 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-200 dark:hover:border-purple-600">
                                <span id="prop-end-dot" class="h-1.5 w-1.5 rounded-full {{ $task->end_date ? 'bg-purple-500' : 'bg-slate-400' }}"></span>
                                <span id="prop-end-label">{{ $task->end_date ? $task->end_date->format('M j, Y') : 'Set end date' }}</span>
                                <x-icon name="chevron-down" class="h-3 w-3 opacity-60" />
                            </button>
                        </div>
                        <div id="inline-end-editor" class="inline-date-popover mt-2.5 hidden rounded-xl border border-slate-200/80 bg-slate-50/80 p-2.5 dark:border-slate-800 dark:bg-slate-800/70">
                            <div class="flex items-center gap-1.5">
                                <input type="date" id="input-prop-end-date" value="{{ $task->end_date?->format('Y-m-d') ?? '' }}"
                                    class="h-8 flex-1 rounded-lg border border-slate-200 bg-white px-2.5 text-xs font-semibold text-slate-800 outline-none focus:border-purple-500 dark:border-slate-700 dark:bg-slate-900 dark:text-white">
                                <button type="button" id="btn-save-end-date" class="h-8 rounded-lg bg-purple-600 px-2.5 text-[11px] font-bold text-white hover:bg-purple-700">Save</button>
                                <button type="button" id="btn-clear-end-date" class="h-8 rounded-lg border border-slate-200 bg-white px-2 text-[11px] font-bold text-rose-600 hover:bg-rose-50 dark:border-slate-700 dark:bg-slate-900 dark:text-rose-400">Clear</button>
                            </div>
                        </div>
                    </div>

                    {{-- Updated Row --}}
                    <div class="flex items-center justify-between py-3">
                        <span class="flex items-center gap-2 font-semibold text-slate-500 dark:text-slate-400">
                            <x-icon name="activity" class="h-3.5 w-3.5" />
                            <span>Updated</span>
                        </span>
                        <span id="prop-updated-text" class="font-semibold text-slate-700 dark:text-slate-300">
                            {{ $task->updated_at->diffForHumans() }}
                        </span>
                    </div>

                    {{-- Created Row --}}
                    <div class="flex items-center justify-between py-3">
                        <span class="flex items-center gap-2 font-semibold text-slate-500 dark:text-slate-400">
                            <x-icon name="calendar" class="h-3.5 w-3.5" />
                            <span>Created</span>
                        </span>
                        <span class="font-semibold text-slate-700 dark:text-slate-300">
                            {{ $task->created_at->format('M j, Y') }}
                        </span>
                    </div>
                </div>
            </section>


            {{-- 2. TIMELINE CARD --}}
            <section class="task-detail-card task-detail-reveal rounded-[1.75rem] border border-slate-200/80 bg-white p-5 shadow-[0_8px_30px_-22px_rgba(15,23,42,0.35)] sm:p-6 dark:border-slate-800 dark:bg-slate-900 dark:shadow-none" style="--task-card-index: 2">
                <div class="flex items-center gap-2 pb-3.5">
                    <span class="flex h-7 w-7 items-center justify-center rounded-lg bg-blue-50 text-blue-600 dark:bg-blue-950/60 dark:text-blue-400">
                        <x-icon name="clock" class="h-3.5 w-3.5" />
                    </span>
                    <h3 class="text-xs font-extrabold uppercase tracking-wider text-slate-900 dark:text-white">Activity Timeline</h3>
                </div>

                <div class="relative space-y-4 pl-5 before:absolute before:bottom-2 before:left-1.5 before:top-2 before:w-0.5 before:bg-slate-200 dark:before:bg-slate-800">
                    <div class="relative">
                        <span class="absolute -left-5 top-1 h-3 w-3 rounded-full border-2 border-white bg-indigo-600 dark:border-slate-900"></span>
                        <p class="text-xs font-bold text-slate-900 dark:text-white">Task Created</p>
                        <p class="text-[11px] text-slate-400">{{ $task->created_at->format('M j, Y · g:i A') }}</p>
                    </div>

                    <div class="relative">
                        <span class="absolute -left-5 top-1 h-3 w-3 rounded-full border-2 border-white bg-purple-600 dark:border-slate-900"></span>
                        <p class="text-xs font-bold text-slate-900 dark:text-white">Last Activity</p>
                        <p id="timeline-updated-text" class="text-[11px] text-slate-400">{{ $task->updated_at->diffForHumans() }}</p>
                    </div>

                    <div class="relative">
                        <span class="absolute -left-5 top-1 h-3 w-3 rounded-full border-2 border-white {{ $task->is_overdue ? 'bg-rose-500' : 'bg-emerald-500' }} dark:border-slate-900"></span>
                        <p class="text-xs font-bold text-slate-900 dark:text-white">Target Deadline</p>
                        <p id="timeline-deadline-text" class="text-[11px] text-slate-400">
                            {{ $task->due_date ? $task->due_date->format('M j, Y') : 'No deadline set' }}
                        </p>
                    </div>
                </div>
            </section>
        </div>

    </div>
</div>

{{-- Inline JavaScript for Interactive Task Details Experience --}}
<script nonce="{{ Vite::cspNonce() }}">
document.addEventListener('DOMContentLoaded', () => {
    const taskId = '{{ $task->id }}';
    const csrfToken = document.querySelector('meta[name="csrf-token"]')?.getAttribute('content') || '';

    function touchUpdatedTimestamps() {
        const propUpd = document.getElementById('prop-updated-text');
        const tlUpd = document.getElementById('timeline-updated-text');
        if (propUpd) propUpd.textContent = 'Just now';
        if (tlUpd) tlUpd.textContent = 'Just now';
    }

    // 1. ESCAPE KEY TO GO BACK (Only when no dropdown, modal, or inline editor is open)
    document.addEventListener('keydown', (e) => {
        if (
            e.key === 'Escape' &&
            !document.querySelector('.wm-select-popover') &&
            !document.querySelector('[data-dropdown-toggle][aria-expanded="true"]') &&
            !document.querySelector('.swal2-container') &&
            !document.querySelector('#task-modal:not(.hidden)') &&
            !document.querySelector('#edit-task-modal:not(.hidden)')
        ) {
            window.location.assign('{{ route("tasks.index") }}');
        }
    });

    // 2. INLINE TITLE QUICK RENAME
    const titleDisplayWrap = document.getElementById('hero-title-display-wrap');
    const heroTaskTitle = document.getElementById('hero-task-title');
    const formEditTitle = document.getElementById('form-edit-title');
    const inputEditTitle = document.getElementById('input-edit-title');

    function openTitleEditor() {
        if (!formEditTitle || !titleDisplayWrap) return;
        inputEditTitle.value = heroTaskTitle?.textContent?.trim() || '';
        titleDisplayWrap.classList.add('hidden');
        formEditTitle.classList.remove('hidden');
        inputEditTitle.focus();
        inputEditTitle.select();
    }

    function closeTitleEditor() {
        formEditTitle?.classList.add('hidden');
        titleDisplayWrap?.classList.remove('hidden');
    }

    document.getElementById('btn-trigger-edit-title')?.addEventListener('click', openTitleEditor);
    document.getElementById('btn-dropdown-edit-title')?.addEventListener('click', openTitleEditor);
    document.getElementById('btn-cancel-edit-title')?.addEventListener('click', closeTitleEditor);

    formEditTitle?.addEventListener('submit', async (e) => {
        e.preventDefault();
        const nextTitle = inputEditTitle.value.trim();
        if (!nextTitle) return;

        try {
            const res = await fetch(`/tasks/${taskId}/quick-update`, {
                method: 'PATCH',
                headers: {
                    'Content-Type': 'application/json',
                    'Accept': 'application/json',
                    'X-CSRF-TOKEN': csrfToken,
                },
                body: JSON.stringify({ title: nextTitle }),
            });
            const data = await res.json();
            if (res.ok && data.success) {
                heroTaskTitle.textContent = nextTitle;
                document.title = `${nextTitle} - WorkMind`;
                closeTitleEditor();
                touchUpdatedTimestamps();
                if (typeof showToast === 'function') showToast('success', 'Task title updated!');
            }
        } catch (_err) {
            if (typeof showToast === 'function') showToast('error', 'Failed to update title');
        }
    });

    // 3. LIVE STATUS SWITCHER (HERO SEGMENTED & PROPERTIES PILL DROPDOWN)
    const statusBtns = document.querySelectorAll('[data-set-status]');
    const heroStatusBadge = document.getElementById('hero-status-badge');
    const heroStatusDot = document.getElementById('hero-status-dot');
    const heroStatusText = document.getElementById('hero-status-text');
    const selectPropStatus = document.getElementById('select-prop-status');
    const heroAuraGlow = document.getElementById('hero-aura-glow');

    async function applyStatusUpdate(newStatus) {
        const taskDetailsView = document.getElementById('task-details-view');
        const currentStatus = taskDetailsView?.dataset.taskStatus || 'pending';
        if (newStatus === currentStatus) return;

        const curLang = window.localStorage.getItem('task-manager-lang') || 'en';
        const isDark = document.documentElement.classList.contains('dark');
        const currentTaskTitle = heroTaskTitle?.textContent?.trim() || 'Task';

        if (newStatus === 'completed' && typeof Swal !== 'undefined') {
            const confirmResult = await Swal.fire({
                title: curLang === 'km' ? 'សម្គាល់ថាបានបញ្ចប់? (Mark Done)' : 'Mark task as done?',
                html: `
                    <div class="text-sm text-slate-600 dark:text-slate-300 mb-3">
                        ${curLang === 'km'
                            ? `តើអ្នកចង់សម្គាល់កិច្ចការ <strong>«${escapeHtml(currentTaskTitle)}»</strong> ថាបានបំពេញរួចរាល់មែនទេ?`
                            : `Do you want to mark <strong>"${escapeHtml(currentTaskTitle)}"</strong> as completed?`
                        }
                    </div>
                    <div class="inline-flex items-center gap-1.5 px-3 py-1 rounded-full text-xs font-semibold bg-emerald-50 text-emerald-700 dark:bg-emerald-950/60 dark:text-emerald-300 border border-emerald-200 dark:border-emerald-800">
                        <span>${curLang === 'km' ? '✓ កិច្ចការនឹងត្រូវផ្លាស់ប្តូរទៅជា «បានបញ្ចប់»' : '✓ Status will change to Completed'}</span>
                    </div>
                `,
                icon: 'question',
                showCancelButton: true,
                confirmButtonText: curLang === 'km' ? '✓ បាទ/ចាស រួចរាល់' : '✓ Yes, Mark Done',
                cancelButtonText: curLang === 'km' ? 'បោះបង់' : 'Cancel',
                confirmButtonColor: '#10b981',
                cancelButtonColor: isDark ? '#1e293b' : '#f1f5f9',
                reverseButtons: true,
                background: isDark ? '#0f172a' : '#ffffff',
                color: isDark ? '#f8fafc' : '#0f172a',
                customClass: {
                    popup: 'swal2-success-dialog',
                    confirmButton: 'swal2-success-btn',
                }
            });

            if (!confirmResult.isConfirmed) {
                if (selectPropStatus) selectPropStatus.value = currentStatus;
                return;
            }
        }

        try {
            const res = await fetch(`/tasks/${taskId}/toggle-status`, {
                method: 'PATCH',
                headers: {
                    'Content-Type': 'application/json',
                    'Accept': 'application/json',
                    'X-CSRF-TOKEN': csrfToken,
                },
                body: JSON.stringify({ status: newStatus }),
            });
            const data = await res.json();
            if (data.success) {
                if (taskDetailsView) taskDetailsView.dataset.taskStatus = data.status;

                statusBtns.forEach(btn => {
                    const active = btn.dataset.setStatus === data.status;
                    if (active) {
                        const toneText = data.status === 'completed'
                            ? 'text-emerald-600 dark:text-emerald-400'
                            : (data.status === 'in_progress' ? 'text-blue-600 dark:text-blue-400' : 'text-amber-700 dark:text-amber-400');
                        btn.className = `status-segment-btn flex items-center gap-1.5 rounded-xl px-3.5 py-2 text-xs font-bold transition-all duration-200 bg-white dark:bg-slate-900 shadow-2xs border border-slate-200/80 dark:border-slate-700 ${toneText}`;
                    } else {
                        btn.className = 'status-segment-btn flex items-center gap-1.5 rounded-xl px-3.5 py-2 text-xs font-bold transition-all duration-200 text-slate-600 hover:text-slate-900 dark:text-slate-400 dark:hover:text-white';
                    }
                });

                if (data.status === 'completed') {
                    heroStatusBadge.className = 'inline-flex items-center gap-1.5 rounded-full border px-3 py-1 text-xs font-bold tracking-wide bg-emerald-50 text-emerald-700 border-emerald-200/80 dark:bg-emerald-950/50 dark:text-emerald-300 dark:border-emerald-900/60';
                    heroStatusDot.className = 'h-2 w-2 rounded-full bg-emerald-500 animate-pulse';
                    heroStatusText.textContent = 'Completed';
                    heroTaskTitle.classList.add('line-through', 'text-slate-400', 'dark:text-slate-500');
                    if (heroAuraGlow) heroAuraGlow.className = 'absolute -right-20 -top-20 h-80 w-80 rounded-full bg-gradient-to-br from-emerald-400/15 via-transparent to-transparent blur-3xl transition-all duration-700';
                    document.getElementById('hero-mark-done-container')?.classList.add('hidden');

                    if (typeof playTaskChime === 'function') playTaskChime();
                    if (typeof fireConfetti === 'function') fireConfetti();

                    if (typeof Swal !== 'undefined') {
                        await Swal.fire({
                            icon: 'success',
                            title: curLang === 'km' ? '🎉 អបអរសាទរ! កិច្ចការបានបញ្ចប់' : '🎉 Great Job! Task Completed',
                            text: curLang === 'km' ? 'កិច្ចការត្រូវបានសម្គាល់ថាបានបញ្ចប់ដោយជោគជ័យ!' : 'The task has been marked as completed successfully!',
                            confirmButtonText: curLang === 'km' ? 'យល់ព្រម' : 'OK',
                            confirmButtonColor: '#10b981',
                            timer: 2000,
                            timerProgressBar: true,
                            background: isDark ? '#0f172a' : '#ffffff',
                            color: isDark ? '#f8fafc' : '#0f172a',
                        });
                    }
                } else if (data.status === 'in_progress') {
                    heroStatusBadge.className = 'inline-flex items-center gap-1.5 rounded-full border px-3 py-1 text-xs font-bold tracking-wide bg-blue-50 text-blue-700 border-blue-200/80 dark:bg-blue-950/50 dark:text-blue-300 dark:border-blue-900/60';
                    heroStatusDot.className = 'h-2 w-2 rounded-full bg-blue-500 animate-pulse';
                    heroStatusText.textContent = 'In Progress';
                    heroTaskTitle.classList.remove('line-through', 'text-slate-400', 'dark:text-slate-500');
                    if (heroAuraGlow) heroAuraGlow.className = 'absolute -right-20 -top-20 h-80 w-80 rounded-full bg-gradient-to-br from-blue-400/15 via-transparent to-transparent blur-3xl transition-all duration-700';
                    document.getElementById('hero-mark-done-container')?.classList.remove('hidden');
                    if (typeof showToast === 'function') showToast('info', 'Task set to In Progress');
                } else {
                    heroStatusBadge.className = 'inline-flex items-center gap-1.5 rounded-full border px-3 py-1 text-xs font-bold tracking-wide bg-amber-50 text-amber-700 border-amber-200/80 dark:bg-amber-950/50 dark:text-amber-300 dark:border-amber-900/60';
                    heroStatusDot.className = 'h-2 w-2 rounded-full bg-amber-500 animate-pulse';
                    heroStatusText.textContent = 'Pending';
                    heroTaskTitle.classList.remove('line-through', 'text-slate-400', 'dark:text-slate-500');
                    if (heroAuraGlow) heroAuraGlow.className = 'absolute -right-20 -top-20 h-80 w-80 rounded-full bg-gradient-to-br from-amber-400/15 via-transparent to-transparent blur-3xl transition-all duration-700';
                    document.getElementById('hero-mark-done-container')?.classList.remove('hidden');
                    if (typeof showToast === 'function') showToast('info', curLang === 'km' ? 'កិច្ចការត្រូវបានបើកឡើងវិញជាមិនទាន់ធ្វើ!' : 'Task set to Pending');
                }

                if (selectPropStatus) selectPropStatus.value = data.status;
                touchUpdatedTimestamps();
            }
        } catch (_err) {
            if (selectPropStatus) selectPropStatus.value = currentStatus;
            if (typeof showToast === 'function') showToast('error', 'Failed to update status');
        }
    }

    document.getElementById('btn-hero-mark-done')?.addEventListener('click', () => applyStatusUpdate('completed'));
    statusBtns.forEach(btn => btn.addEventListener('click', () => applyStatusUpdate(btn.dataset.setStatus)));
    selectPropStatus?.addEventListener('change', (e) => applyStatusUpdate(e.target.value));

    // 4. PRIORITY & CATEGORY PILL DROPDOWNS LIVE UPDATE
    const priorityStyles = {
        high: { label: 'High Priority', cls: 'inline-flex items-center gap-1.5 rounded-full border px-3 py-1 text-xs font-bold tracking-wide bg-rose-50 text-rose-700 border-rose-200/80 dark:bg-rose-950/40 dark:text-rose-300 dark:border-rose-900/60' },
        medium: { label: 'Medium Priority', cls: 'inline-flex items-center gap-1.5 rounded-full border px-3 py-1 text-xs font-bold tracking-wide bg-amber-50 text-amber-700 border-amber-200/80 dark:bg-amber-950/40 dark:text-amber-300 dark:border-amber-900/60' },
        low: { label: 'Low Priority', cls: 'inline-flex items-center gap-1.5 rounded-full border px-3 py-1 text-xs font-bold tracking-wide bg-emerald-50 text-emerald-700 border-emerald-200/80 dark:bg-emerald-950/40 dark:text-emerald-300 dark:border-emerald-900/60' },
    };

    document.getElementById('select-prop-priority')?.addEventListener('change', async (e) => {
        const val = e.target.value;
        try {
            const res = await fetch(`/tasks/${taskId}/quick-update`, {
                method: 'PATCH',
                headers: {
                    'Content-Type': 'application/json',
                    'Accept': 'application/json',
                    'X-CSRF-TOKEN': csrfToken,
                },
                body: JSON.stringify({ priority: val }),
            });
            const data = await res.json();
            if (res.ok && data.success) {
                const heroPrioBadge = document.getElementById('hero-priority-badge');
                const heroPrioText = document.getElementById('hero-priority-text');
                if (heroPrioBadge && priorityStyles[val]) {
                    heroPrioBadge.className = priorityStyles[val].cls;
                    if (heroPrioText) heroPrioText.textContent = priorityStyles[val].label;
                }
                touchUpdatedTimestamps();
                if (typeof showToast === 'function') showToast('success', 'Priority updated');
            }
        } catch (_err) {}
    });

    const categoryBadgeStyles = {
        Work: 'bg-indigo-50 text-indigo-700 border-indigo-200/80 dark:bg-indigo-950/50 dark:text-indigo-300 dark:border-indigo-900/60',
        Personal: 'bg-purple-50 text-purple-700 border-purple-200/80 dark:bg-purple-950/50 dark:text-purple-300 dark:border-purple-900/60',
        Urgent: 'bg-rose-50 text-rose-700 border-rose-200/80 dark:bg-rose-950/50 dark:text-rose-300 dark:border-rose-900/60',
        Design: 'bg-pink-50 text-pink-700 border-pink-200/80 dark:bg-pink-950/50 dark:text-pink-300 dark:border-pink-900/60',
        Dev: 'bg-sky-50 text-sky-700 border-sky-200/80 dark:bg-sky-950/50 dark:text-sky-300 dark:border-sky-900/60',
        Study: 'bg-teal-50 text-teal-700 border-teal-200/80 dark:bg-teal-950/50 dark:text-teal-300 dark:border-teal-900/60',
        Finance: 'bg-emerald-50 text-emerald-700 border-emerald-200/80 dark:bg-emerald-950/50 dark:text-emerald-300 dark:border-emerald-900/60',
    };

    document.getElementById('select-prop-category')?.addEventListener('change', async (e) => {
        const val = e.target.value || null;
        try {
            const res = await fetch(`/tasks/${taskId}/quick-update`, {
                method: 'PATCH',
                headers: {
                    'Content-Type': 'application/json',
                    'Accept': 'application/json',
                    'X-CSRF-TOKEN': csrfToken,
                },
                body: JSON.stringify({ category: val }),
            });
            const data = await res.json();
            if (res.ok && data.success) {
                const heroCatBadge = document.getElementById('hero-category-badge');
                const heroCatText = document.getElementById('hero-category-text');
                if (heroCatBadge) {
                    if (val) {
                        const tone = categoryBadgeStyles[val] || categoryBadgeStyles.Work;
                        heroCatBadge.className = `inline-flex items-center gap-1.5 rounded-full border px-3 py-1 text-xs font-bold tracking-wide ${tone}`;
                        if (heroCatText) heroCatText.textContent = val;
                    } else {
                        heroCatBadge.classList.add('hidden');
                        heroCatBadge.classList.remove('inline-flex');
                    }
                }
                touchUpdatedTimestamps();
                if (typeof showToast === 'function') showToast('success', 'Category updated');
            }
        } catch (_err) {}
    });

    // 5. INLINE DUE DATE & END DATE PICKERS
    const dueEditor = document.getElementById('inline-due-editor');
    const endEditor = document.getElementById('inline-end-editor');
    const dueInput = document.getElementById('input-prop-due-date');
    const endInput = document.getElementById('input-prop-end-date');

    document.getElementById('btn-toggle-due-editor')?.addEventListener('click', () => {
        endEditor?.classList.add('hidden');
        dueEditor?.classList.toggle('hidden');
    });

    document.getElementById('btn-toggle-end-editor')?.addEventListener('click', () => {
        dueEditor?.classList.add('hidden');
        endEditor?.classList.toggle('hidden');
    });

    function formatDisplayDate(isoStr) {
        if (!isoStr) return null;
        const [y, m, d] = isoStr.split('-').map(Number);
        if (!y || !m || !d) return isoStr;
        const dt = new Date(y, m - 1, d);
        return dt.toLocaleDateString('en-US', { month: 'short', day: 'numeric', year: 'numeric' });
    }

    async function saveInlineDate(field, isoValue) {
        try {
            const res = await fetch(`/tasks/${taskId}/quick-update`, {
                method: 'PATCH',
                headers: {
                    'Content-Type': 'application/json',
                    'Accept': 'application/json',
                    'X-CSRF-TOKEN': csrfToken,
                },
                body: JSON.stringify({ [field]: isoValue || null }),
            });
            const data = await res.json();
            if (!res.ok) {
                const msg = Object.values(data.errors || {})[0]?.[0] || 'Invalid date range.';
                if (typeof showToast === 'function') showToast('error', msg);
                return;
            }
            if (data.success) {
                const formatted = formatDisplayDate(isoValue);
                if (field === 'due_date') {
                    const lbl = document.getElementById('prop-due-label');
                    const dot = document.getElementById('prop-due-dot');
                    const tl = document.getElementById('timeline-deadline-text');
                    if (lbl) lbl.textContent = formatted || 'Set due date';
                    if (dot) dot.className = `h-1.5 w-1.5 rounded-full ${isoValue ? 'bg-indigo-500' : 'bg-slate-400'}`;
                    if (tl) tl.textContent = formatted || 'No deadline set';
                    if (dueInput) dueInput.value = isoValue || '';
                    dueEditor?.classList.add('hidden');
                } else {
                    const lbl = document.getElementById('prop-end-label');
                    const dot = document.getElementById('prop-end-dot');
                    if (lbl) lbl.textContent = formatted || 'Set end date';
                    if (dot) dot.className = `h-1.5 w-1.5 rounded-full ${isoValue ? 'bg-purple-500' : 'bg-slate-400'}`;
                    if (endInput) endInput.value = isoValue || '';
                    endEditor?.classList.add('hidden');
                }
                touchUpdatedTimestamps();
                if (typeof showToast === 'function') showToast('success', 'Schedule updated!');
            }
        } catch (_err) {
            if (typeof showToast === 'function') showToast('error', 'Failed to update date');
        }
    }

    document.getElementById('btn-save-due-date')?.addEventListener('click', () => saveInlineDate('due_date', dueInput?.value || null));
    document.getElementById('btn-clear-due-date')?.addEventListener('click', () => saveInlineDate('due_date', null));
    document.getElementById('btn-save-end-date')?.addEventListener('click', () => saveInlineDate('end_date', endInput?.value || null));
    document.getElementById('btn-clear-end-date')?.addEventListener('click', () => saveInlineDate('end_date', null));

    // 6. INLINE EDIT DESCRIPTION FORM
    const btnToggleEditDesc = document.getElementById('btn-toggle-edit-desc');
    const descViewContainer = document.getElementById('desc-view-container');
    const formEditDesc = document.getElementById('form-edit-description');
    const inputEditDesc = document.getElementById('input-edit-description');
    const descTextContent = document.getElementById('desc-text-content');
    const heroTaskSummary = document.getElementById('hero-task-summary');
    const btnCancelDesc = document.getElementById('btn-cancel-desc');

    btnToggleEditDesc?.addEventListener('click', () => {
        descViewContainer.classList.toggle('hidden');
        formEditDesc.classList.toggle('hidden');
        if (!formEditDesc.classList.contains('hidden')) {
            inputEditDesc.focus();
        }
    });

    btnCancelDesc?.addEventListener('click', () => {
        descViewContainer.classList.remove('hidden');
        formEditDesc.classList.add('hidden');
    });

    inputEditDesc?.addEventListener('keydown', (e) => {
        if ((e.ctrlKey || e.metaKey) && e.key === 'Enter') {
            e.preventDefault();
            formEditDesc.requestSubmit();
        }
    });

    formEditDesc?.addEventListener('submit', async (e) => {
        e.preventDefault();
        const newDesc = inputEditDesc.value.trim();

        try {
            const res = await fetch(`/tasks/${taskId}/quick-update`, {
                method: 'PATCH',
                headers: {
                    'Content-Type': 'application/json',
                    'Accept': 'application/json',
                    'X-CSRF-TOKEN': csrfToken,
                },
                body: JSON.stringify({ description: newDesc }),
            });
            const data = await res.json();
            if (data.success) {
                descTextContent.textContent = newDesc || 'No detailed description added yet. Click Edit to add notes, goals, or requirements.';
                if (heroTaskSummary) {
                    heroTaskSummary.textContent = newDesc
                        ? (newDesc.length > 150 ? newDesc.substring(0, 150) + '...' : newDesc)
                        : 'Keep the goal, requirements, and next steps together in one focused workspace.';
                }
                descViewContainer.classList.remove('hidden');
                formEditDesc.classList.add('hidden');
                touchUpdatedTimestamps();
                if (typeof showToast === 'function') showToast('success', 'Description updated');
            }
        } catch (_err) {
            if (typeof showToast === 'function') showToast('error', 'Failed to update description');
        }
    });

    // 7. INTERACTIVE TAGS (ADD & REMOVE INLINE)
    const btnAddTagTrigger = document.getElementById('btn-add-tag-trigger');
    const formInlineAddTag = document.getElementById('form-inline-add-tag');
    const inputInlineNewTag = document.getElementById('input-inline-new-tag');
    const btnCancelInlineTag = document.getElementById('btn-cancel-inline-tag');
    const tagsContainer = document.getElementById('detail-tags-container');

    function getCurrentTags() {
        const list = [];
        tagsContainer?.querySelectorAll('[data-tag-chip]').forEach(el => {
            const val = el.dataset.tagChip?.trim();
            if (val) list.push(val);
        });
        return list;
    }

    async function persistTags(nextTags) {
        const res = await fetch(`/tasks/${taskId}/quick-update`, {
            method: 'PATCH',
            headers: {
                'Content-Type': 'application/json',
                'Accept': 'application/json',
                'X-CSRF-TOKEN': csrfToken,
            },
            body: JSON.stringify({ tags: nextTags }),
        });
        return res.json();
    }

    btnAddTagTrigger?.addEventListener('click', () => {
        formInlineAddTag.classList.remove('hidden');
        formInlineAddTag.classList.add('flex');
        inputInlineNewTag.focus();
    });

    btnCancelInlineTag?.addEventListener('click', () => {
        formInlineAddTag.classList.add('hidden');
        formInlineAddTag.classList.remove('flex');
        inputInlineNewTag.value = '';
    });

    formInlineAddTag?.addEventListener('submit', async (e) => {
        e.preventDefault();
        const tagVal = inputInlineNewTag.value.trim().replace(/^#/, '');
        if (!tagVal) return;

        const existingTags = getCurrentTags();
        if (existingTags.includes(tagVal)) {
            inputInlineNewTag.value = '';
            return;
        }
        const nextTags = [...existingTags, tagVal];

        try {
            const data = await persistTags(nextTags);
            if (data.success) {
                document.getElementById('tags-empty-hint')?.remove();
                const chip = document.createElement('span');
                chip.dataset.tagChip = tagVal;
                chip.className = 'group inline-flex items-center gap-1.5 rounded-xl border border-indigo-100 bg-indigo-50/75 px-3 py-1 text-xs font-bold text-indigo-700 transition hover:bg-indigo-100/80 dark:border-indigo-900/50 dark:bg-indigo-950/45 dark:text-indigo-300';
                chip.innerHTML = `<span class="text-indigo-400">#</span><span class="tag-chip-text">${escapeHtml(tagVal)}</span><button type="button" data-remove-detail-tag="${escapeHtml(tagVal)}" class="ml-0.5 rounded text-indigo-400 transition hover:text-rose-600 dark:hover:text-rose-400" title="Remove tag">×</button>`;
                tagsContainer.appendChild(chip);
                inputInlineNewTag.value = '';
                formInlineAddTag.classList.add('hidden');
                formInlineAddTag.classList.remove('flex');
                touchUpdatedTimestamps();
                if (typeof showToast === 'function') showToast('success', 'Tag added');
            }
        } catch (_err) {}
    });

    tagsContainer?.addEventListener('click', async (e) => {
        const rmBtn = e.target.closest('[data-remove-detail-tag]');
        if (!rmBtn) return;
        const targetTag = rmBtn.dataset.removeDetailTag;
        const nextTags = getCurrentTags().filter(t => t !== targetTag);
        try {
            const data = await persistTags(nextTags);
            if (data.success) {
                rmBtn.closest('[data-tag-chip]')?.remove();
                if (nextTags.length === 0 && tagsContainer) {
                    tagsContainer.innerHTML = '<span class="text-xs text-slate-400 dark:text-slate-500" id="tags-empty-hint">No tags attached yet. Click + Add Tag to organize.</span>';
                }
                touchUpdatedTimestamps();
                if (typeof showToast === 'function') showToast('info', 'Tag removed');
            }
        } catch (_err) {}
    });

    // 8. PIN / UNPIN TOGGLE
    document.querySelectorAll('[data-detail-pin-task]').forEach(btn => {
        btn.addEventListener('click', async () => {
            try {
                const res = await fetch(`/tasks/${taskId}/toggle-pin`, {
                    method: 'PATCH',
                    headers: {
                        'Content-Type': 'application/json',
                        'Accept': 'application/json',
                        'X-CSRF-TOKEN': csrfToken,
                    },
                });
                const data = await res.json();
                if (data.success) {
                    const isPinned = Boolean(data.is_pinned);
                    btn.dataset.pinned = String(isPinned);
                    btn.className = `inline-flex h-10 items-center gap-1.5 rounded-xl border px-3.5 text-xs font-bold shadow-2xs transition ${
                        isPinned
                            ? 'border-amber-300 bg-amber-50 text-amber-700 dark:border-amber-800 dark:bg-amber-950/50 dark:text-amber-300'
                            : 'border-slate-200/90 bg-white text-slate-600 hover:bg-slate-50 dark:border-slate-800 dark:bg-slate-900 dark:text-slate-300 dark:hover:bg-slate-800'
                    }`;
                    document.querySelectorAll('.detail-pin-text').forEach(t => t.textContent = isPinned ? 'Pinned' : 'Pin');
                    if (typeof showToast === 'function') showToast('success', isPinned ? 'Task pinned to top!' : 'Task unpinned');
                }
            } catch (_err) {}
        });
    });

    // 9. CHECKLIST FILTER PILLS & PROGRESS RE-CALCULATOR
    let activeSubtaskFilter = 'all';
    const subtasksList = document.getElementById('detail-subtasks-list');

    function applySubtaskFilter() {
        subtasksList?.querySelectorAll('[data-subtask-item-id]').forEach(row => {
            const isDone = row.dataset.subtaskDone === 'true';
            const hide = (activeSubtaskFilter === 'remaining' && isDone) || (activeSubtaskFilter === 'done' && !isDone);
            row.classList.toggle('hidden', hide);
        });
    }

    document.querySelectorAll('[data-subtask-filter]').forEach(btn => {
        btn.addEventListener('click', () => {
            activeSubtaskFilter = btn.dataset.subtaskFilter || 'all';
            document.querySelectorAll('[data-subtask-filter]').forEach(b => {
                const active = b === btn;
                b.className = active
                    ? 'rounded-lg bg-white px-2.5 py-1 text-slate-800 shadow-2xs dark:bg-slate-900 dark:text-white'
                    : 'rounded-lg px-2.5 py-1 text-slate-500 hover:text-slate-800 dark:text-slate-400 dark:hover:text-white';
            });
            applySubtaskFilter();
        });
    });

    function updateChecklistProgress(progress, completed, total) {
        const progressPercent = document.getElementById('detail-progress-percent');
        const progressBar = document.getElementById('detail-progress-bar');
        const completedCount = document.getElementById('detail-completed-count');
        const totalCount = document.getElementById('detail-total-count');
        const visualPill = document.getElementById('visual-progress-pill');

        if (progressPercent) progressPercent.textContent = `${progress}%`;
        if (progressBar) progressBar.style.width = `${progress}%`;
        if (completedCount) completedCount.textContent = completed;
        if (totalCount) totalCount.textContent = total;
        if (visualPill) visualPill.textContent = total > 0 ? `${progress}%` : 'Active';
    }

    // 10. CHECKLIST SUBTASKS INTERACTION
    const iconPalette = [
        { icon: 'book', style: 'bg-blue-50 text-blue-600 border border-blue-100/80 dark:bg-blue-950/50 dark:text-blue-300 dark:border-blue-900/50' },
        { icon: 'layers', style: 'bg-purple-50 text-purple-600 border border-purple-100/80 dark:bg-purple-950/50 dark:text-purple-300 dark:border-purple-900/50' },
        { icon: 'zap', style: 'bg-emerald-50 text-emerald-600 border border-emerald-100/80 dark:bg-emerald-950/50 dark:text-emerald-300 dark:border-emerald-900/50' },
        { icon: 'folder', style: 'bg-amber-50 text-amber-600 border border-amber-100/80 dark:bg-amber-950/50 dark:text-amber-300 dark:border-amber-900/50' },
        { icon: 'flask', style: 'bg-rose-50 text-rose-600 border border-rose-100/80 dark:bg-rose-950/50 dark:text-rose-300 dark:border-rose-900/50' }
    ];

    function getIconSvg(iconName) {
        switch(iconName) {
            case 'book': return '<svg class="h-4 w-4" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M4 19.5v-15A2.5 2.5 0 0 1 6.5 2H20v20H6.5a2.5 2.5 0 0 1-2.5-2.5Z"/><path d="M6 6h10"/><path d="M6 10h10"/></svg>';
            case 'layers': return '<svg class="h-4 w-4" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="m12 2 9 5-9 5-9-5Z"/><path d="m3 12 9 5 9-5"/><path d="m3 17 9 5 9-5"/></svg>';
            case 'zap': return '<svg class="h-4 w-4" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><polygon points="13 2 3 14 12 14 11 22 21 10 12 10 13 2"/></svg>';
            case 'folder': return '<svg class="h-4 w-4" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M20 20a2 2 0 0 0 2-2V8a2 2 0 0 0-2-2h-7.9a2 2 0 0 1-1.69-.9L9.6 3.9A2 2 0 0 0 7.93 3H4a2 2 0 0 0-2 2v13a2 2 0 0 0 2 2Z"/></svg>';
            case 'flask': return '<svg class="h-4 w-4" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M10 2v7.527a2 2 0 0 1-.211.896L4.72 20.55a1 1 0 0 0 .9 1.45h12.76a1 1 0 0 0 .9-1.45l-5.069-10.127A2 2 0 0 1 14 9.527V2"/><path d="M8.5 2h7"/><path d="M7 16h10"/></svg>';
            default: return '<svg class="h-4 w-4" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M4 19.5v-15A2.5 2.5 0 0 1 6.5 2H20v20H6.5a2.5 2.5 0 0 1-2.5-2.5Z"/></svg>';
        }
    }

    function buildSubtaskRowHtml(st, idx) {
        const iconInfo = iconPalette[idx % iconPalette.length];
        const done = Boolean(st.completed);
        return `
            <div class="subtask-row-item group flex items-center justify-between gap-3 rounded-2xl border border-slate-100 bg-white p-3.5 shadow-2xs hover:border-indigo-200/70 hover:shadow-xs dark:border-slate-800/80 dark:bg-slate-900 dark:hover:border-slate-700"
                data-subtask-item-id="${escapeHtml(String(st.id))}"
                data-subtask-done="${done ? 'true' : 'false'}">
                <label class="flex min-w-0 flex-1 cursor-pointer items-center gap-3">
                    <input type="checkbox"
                        data-task-subtask-toggle="${taskId}"
                        data-subtask-id="${escapeHtml(String(st.id))}"
                        ${done ? 'checked' : ''}
                        class="h-5 w-5 rounded-lg border-slate-300 text-emerald-600 focus:ring-0 dark:border-slate-600 dark:bg-slate-800 transition cursor-pointer">
                    <span class="flex h-8 w-8 shrink-0 items-center justify-center rounded-xl ${iconInfo.style}">
                        ${getIconSvg(iconInfo.icon)}
                    </span>
                    <span class="subtask-title-text break-words text-xs sm:text-sm font-semibold transition-colors duration-200 ${done ? 'line-through text-slate-400 dark:text-slate-500' : 'text-slate-800 dark:text-slate-200'}">
                        ${escapeHtml(st.title)}
                    </span>
                </label>
                <div class="flex items-center gap-1">
                    <button type="button"
                        data-delete-subtask-id="${escapeHtml(String(st.id))}"
                        class="rounded-lg p-1.5 text-slate-400 opacity-75 transition hover:bg-rose-50 hover:text-rose-600 sm:opacity-0 sm:group-hover:opacity-100 dark:hover:bg-rose-950/40 dark:hover:text-rose-400"
                        title="Delete milestone">
                        <svg class="h-3.5 w-3.5" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M3 6h18M8 6V4a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2M19 6v14a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V6M10 11v6M14 11v6"/></svg>
                    </button>
                </div>
            </div>
        `;
    }

    subtasksList?.addEventListener('change', async (e) => {
        const checkbox = e.target.closest('[data-task-subtask-toggle]');
        if (!checkbox) return;
        e.stopPropagation();

        const subtaskId = checkbox.dataset.subtaskId;
        const row = checkbox.closest('[data-subtask-item-id]');
        const textSpan = checkbox.closest('label')?.querySelector('.subtask-title-text');

        try {
            const res = await fetch(`/tasks/${taskId}/subtasks/${subtaskId}/toggle`, {
                method: 'PATCH',
                headers: {
                    'Content-Type': 'application/json',
                    'Accept': 'application/json',
                    'X-CSRF-TOKEN': csrfToken,
                },
            });
            const data = await res.json();
            if (data.success) {
                if (row) row.dataset.subtaskDone = checkbox.checked ? 'true' : 'false';
                if (textSpan) {
                    textSpan.classList.toggle('line-through', checkbox.checked);
                    textSpan.classList.toggle('text-slate-400', checkbox.checked);
                    textSpan.classList.toggle('dark:text-slate-500', checkbox.checked);
                    textSpan.classList.toggle('text-slate-800', !checkbox.checked);
                    textSpan.classList.toggle('dark:text-slate-200', !checkbox.checked);
                }
                updateChecklistProgress(data.progress, data.completed_count, data.total_count);
                applySubtaskFilter();
                touchUpdatedTimestamps();

                if (data.progress === 100 && data.total_count > 0 && checkbox.checked) {
                    if (typeof playTaskChime === 'function') playTaskChime();
                    if (typeof fireConfetti === 'function') fireConfetti();
                    const curLang = window.localStorage.getItem('task-manager-lang') || 'en';
                    if (typeof showToast === 'function') {
                        showToast('success', curLang === 'km' ? '🎉 អស្ចារ្យណាស់! អ្នកបានបំពេញកិច្ចការរងទាំងអស់រួចរាល់!' : '🎉 Awesome! All checklist items completed!');
                    }
                }
            }
        } catch (_err) {}
    });

    subtasksList?.addEventListener('click', async (e) => {
        const delBtn = e.target.closest('[data-delete-subtask-id]');
        if (!delBtn) return;

        const subtaskId = delBtn.dataset.deleteSubtaskId;
        const itemContainer = delBtn.closest('[data-subtask-item-id]');
        const curLang = window.localStorage.getItem('task-manager-lang') || 'en';
        const isDark = document.documentElement.classList.contains('dark');

        if (typeof Swal !== 'undefined') {
            const confirm = await Swal.fire({
                title: curLang === 'km' ? 'លុបកិច្ចការរងនេះ?' : 'Delete this checklist item?',
                text: curLang === 'km' ? 'តើអ្នកប្រាកដជាចង់លុបជំហាននេះមែនទេ?' : 'Are you sure you want to remove this step?',
                icon: 'warning',
                showCancelButton: true,
                confirmButtonText: curLang === 'km' ? 'បាទ/ចាស លុបចេញ' : 'Yes, delete',
                cancelButtonText: curLang === 'km' ? 'បោះបង់' : 'Cancel',
                confirmButtonColor: '#e11d48',
                cancelButtonColor: isDark ? '#1e293b' : '#f1f5f9',
                reverseButtons: true,
                background: isDark ? '#0f172a' : '#ffffff',
                color: isDark ? '#f8fafc' : '#0f172a',
            });
            if (!confirm.isConfirmed) return;
        }

        try {
            const res = await fetch(`/tasks/${taskId}/subtasks/${subtaskId}`, {
                method: 'DELETE',
                headers: {
                    'Content-Type': 'application/json',
                    'Accept': 'application/json',
                    'X-CSRF-TOKEN': csrfToken,
                },
            });
            const data = await res.json();
            if (data.success) {
                itemContainer?.remove();
                updateChecklistProgress(data.progress, data.completed_count, data.total_count);
                touchUpdatedTimestamps();
                if (data.total_count === 0 && subtasksList) {
                    subtasksList.innerHTML = `
                        <div id="checklist-empty-state" class="rounded-2xl border border-dashed border-slate-200 bg-slate-50/50 p-7 text-center dark:border-slate-800 dark:bg-slate-800/20">
                            <span class="mx-auto flex h-11 w-11 items-center justify-center rounded-2xl bg-emerald-50 text-emerald-600 dark:bg-emerald-950/60 dark:text-emerald-400">
                                <svg class="h-5 w-5" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M22 11.08V12a10 10 0 1 1-5.93-9.14"/><path d="m9 11 3 3L22 4"/></svg>
                            </span>
                            <p class="mt-2.5 text-sm font-bold text-slate-800 dark:text-slate-200">No checklist items yet</p>
                            <p class="mt-1 text-xs text-slate-400">Add milestones below or click AI Breakdown to generate smart steps automatically.</p>
                        </div>
                    `;
                }
            }
        } catch (_err) {}
    });

    // 11. INLINE ADD SUBTASK FORM
    const addSubtaskForm = document.getElementById('form-add-subtask');
    const newSubtaskInput = document.getElementById('input-new-subtask');

    addSubtaskForm?.addEventListener('submit', async (e) => {
        e.preventDefault();
        const title = newSubtaskInput.value.trim();
        if (!title) return;

        try {
            const res = await fetch(`/tasks/${taskId}/subtasks`, {
                method: 'POST',
                headers: {
                    'Content-Type': 'application/json',
                    'Accept': 'application/json',
                    'X-CSRF-TOKEN': csrfToken,
                },
                body: JSON.stringify({ title }),
            });
            const data = await res.json();
            if (data.success && data.subtask) {
                newSubtaskInput.value = '';
                document.getElementById('checklist-empty-state')?.remove();

                const currentCount = subtasksList.querySelectorAll('[data-subtask-item-id]').length;
                subtasksList.insertAdjacentHTML('beforeend', buildSubtaskRowHtml(data.subtask, currentCount));
                updateChecklistProgress(data.progress, data.completed_count, data.total_count);
                applySubtaskFilter();
                touchUpdatedTimestamps();
            }
        } catch (_err) {}
    });

    // 12. AI BREAKDOWN BUTTONS (CARD & TOP DROPDOWN)
    const aiBreakdownBtn = document.getElementById('btn-detail-ai-breakdown');

    async function triggerAiBreakdown() {
        if (!aiBreakdownBtn || aiBreakdownBtn.dataset.loading === 'true') return;
        aiBreakdownBtn.dataset.loading = 'true';
        const originalHtml = aiBreakdownBtn.innerHTML;
        aiBreakdownBtn.innerHTML = `
            <svg class="h-3.5 w-3.5 animate-spin text-purple-600" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
                <circle cx="12" cy="12" r="10" stroke-opacity="0.25"/>
                <path d="M12 2a10 10 0 0 1 10 10" stroke-linecap="round"/>
            </svg>
            <span class="text-xs font-bold text-purple-700 dark:text-purple-300">Generating...</span>
        `;

        try {
            const curLang = window.localStorage.getItem('task-manager-lang') || '{{ app()->getLocale() }}';
            const res = await fetch(`/tasks/${taskId}/ai-breakdown`, {
                method: 'POST',
                headers: {
                    'Content-Type': 'application/json',
                    'Accept': 'application/json',
                    'X-CSRF-TOKEN': csrfToken,
                },
                body: JSON.stringify({ lang: curLang }),
            });

            if (!res.ok) throw new Error('AI breakdown failed');
            const data = await res.json();

            if (data.success && Array.isArray(data.subtasks)) {
                if (typeof playTaskChime === 'function') playTaskChime();
                if (typeof fireConfetti === 'function') fireConfetti();

                document.getElementById('checklist-empty-state')?.remove();
                subtasksList.innerHTML = data.subtasks.map((st, i) => buildSubtaskRowHtml(st, i)).join('');
                updateChecklistProgress(data.subtasks_progress, data.completed_count, data.subtasks_count);
                applySubtaskFilter();
                touchUpdatedTimestamps();
                if (typeof showToast === 'function') showToast('success', 'Nova generated smart checklist steps!');
            }
        } catch (_err) {
            if (typeof showToast === 'function') showToast('error', 'Could not generate AI subtasks');
        } finally {
            aiBreakdownBtn.dataset.loading = 'false';
            aiBreakdownBtn.innerHTML = originalHtml;
        }
    }

    aiBreakdownBtn?.addEventListener('click', triggerAiBreakdown);
    document.getElementById('btn-dropdown-ai-breakdown')?.addEventListener('click', () => {
        document.getElementById('checklist-card')?.scrollIntoView({ behavior: 'smooth', block: 'center' });
        triggerAiBreakdown();
    });

    // 13. COPY DESCRIPTION WITH VISUAL FEEDBACK
    const copyDescBtn = document.getElementById('btn-copy-desc');
    copyDescBtn?.addEventListener('click', async () => {
        const text = document.getElementById('desc-text-content')?.innerText?.trim();
        if (!text || !navigator.clipboard) return;
        try {
            await navigator.clipboard.writeText(text);
            const lbl = document.getElementById('copy-desc-label');
            if (lbl) {
                lbl.textContent = 'Copied!';
                setTimeout(() => { lbl.textContent = 'Copy'; }, 1800);
            }
            if (typeof showToast === 'function') showToast('success', 'Description copied!');
        } catch (_err) {
            if (typeof showToast === 'function') showToast('error', 'Could not copy description');
        }
    });

    function escapeHtml(str) {
        return (str || '').replace(/[&<>"']/g, (m) => ({
            '&': '&amp;',
            '<': '&lt;',
            '>': '&gt;',
            '"': '&quot;',
            "'": '&#039;',
        }[m]));
    }
});
</script>
@endsection
