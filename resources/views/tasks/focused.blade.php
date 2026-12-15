@extends('layouts.app')

@section('title', $title . ' Tasks - WorkMind')

@section('content')
    @php
        $priorityColors = [
            'low' => 'bg-emerald-50 text-emerald-700 border-emerald-200/80 dark:bg-emerald-950/40 dark:text-emerald-300 dark:border-emerald-900/50',
            'medium' => 'bg-amber-50 text-amber-700 border-amber-200/80 dark:bg-amber-950/40 dark:text-amber-300 dark:border-amber-900/50',
            'high' => 'bg-rose-50 text-rose-700 border-rose-200/80 dark:bg-rose-950/40 dark:text-rose-300 dark:border-rose-900/50',
        ];
        $priorityDots = [
            'low' => 'bg-emerald-500',
            'medium' => 'bg-amber-500',
            'high' => 'bg-rose-500',
        ];
    @endphp

    <div class="mx-auto max-w-5xl space-y-5">
        <section class="relative rounded-3xl border border-slate-200/80 bg-white p-6 shadow-sm sm:p-7 dark:border-slate-800 dark:bg-slate-900">
            <div class="pointer-events-none absolute inset-0 overflow-hidden rounded-3xl">
                <div class="absolute -right-20 -top-20 h-56 w-56 rounded-full bg-indigo-100/50 blur-3xl dark:bg-indigo-900/20"></div>
            </div>

            <div class="relative flex flex-wrap items-center justify-between gap-4">
                <div>
                    <div class="flex items-center gap-2">
                        <span class="inline-flex items-center gap-1.5 rounded-full border border-indigo-200/80 bg-indigo-50 px-3 py-1 text-xs font-bold text-indigo-700 dark:border-indigo-900/60 dark:bg-indigo-950/60 dark:text-indigo-300">
                            <span class="h-1.5 w-1.5 rounded-full bg-indigo-500"></span>
                            <span>Task Workspace</span>
                        </span>
                        <span class="rounded-full bg-slate-100 px-2.5 py-1 text-xs font-bold text-slate-600 dark:bg-slate-800 dark:text-slate-300">
                            {{ $total }} {{ Str::plural('task', $total) }}
                        </span>
                    </div>
                    <h1 class="mt-2.5 text-3xl font-black tracking-tight text-slate-950 dark:text-white">{{ $title }} Tasks</h1>
                    <p class="mt-1.5 text-sm text-slate-500 dark:text-slate-400">{{ $subtitle }}</p>
                </div>

                <div class="flex items-center gap-2.5">
                    <a href="{{ route('tasks.index') }}" class="inline-flex h-11 items-center gap-2 rounded-xl border border-slate-200/90 bg-white px-4 text-xs font-bold text-slate-700 shadow-2xs transition hover:bg-slate-50 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-200">
                        <x-icon name="arrow-left" class="h-3.5 w-3.5" />
                        <span data-i18n="back_to_tasks">Back to Tasks</span>
                    </a>
                    <a href="{{ route('tasks.create') }}" data-open-task-modal class="inline-flex h-11 items-center gap-2 rounded-xl bg-gradient-to-r from-indigo-600 to-blue-600 px-5 text-sm font-bold text-white shadow-md shadow-indigo-600/20 transition hover:from-indigo-700 hover:to-blue-700">
                        <x-icon name="plus" class="h-4 w-4" />
                        <span data-i18n="create_task">Create Task</span>
                    </a>
                </div>
            </div>
        </section>

        <section class="rounded-2xl border border-slate-200/80 bg-white p-4 shadow-sm dark:border-slate-800 dark:bg-slate-900">
            <form method="GET" action="{{ route('tasks.' . $section) }}" class="flex flex-wrap items-center gap-3">
                <div class="relative min-w-[220px] flex-1">
                    <x-icon name="search" class="pointer-events-none absolute left-3.5 top-1/2 h-4 w-4 -translate-y-1/2 text-slate-400" />
                    <input
                        type="search"
                        name="q"
                        value="{{ request('q') }}"
                        maxlength="255"
                        aria-label="Search tasks"
                        placeholder="Search by title, description, or category..."
                        class="h-11 w-full rounded-xl border border-slate-200 bg-slate-50/60 pl-10 pr-4 text-sm text-slate-900 outline-none transition placeholder:text-slate-400 focus:border-indigo-500 focus:bg-white focus:ring-3 focus:ring-indigo-100 dark:border-slate-700 dark:bg-slate-800 dark:text-white dark:focus:ring-indigo-900/40"
                    >
                </div>

                <div class="w-44">
                    <select name="priority" data-submit-on-change aria-label="Priority" class="h-11 w-full rounded-xl border border-slate-200 bg-white px-3 text-sm font-semibold text-slate-800 dark:border-slate-700 dark:bg-slate-800 dark:text-white">
                        <option value="" data-i18n="all_priority">All Priority</option>
                        @foreach (['high', 'medium', 'low'] as $priority)
                            <option value="{{ $priority }}" @selected(request('priority') === $priority)>{{ ucfirst($priority) }}</option>
                        @endforeach
                    </select>
                </div>

                <button type="submit" class="inline-flex h-11 items-center gap-2 rounded-xl bg-indigo-600 px-5 text-xs font-bold text-white shadow-2xs transition hover:bg-indigo-700">
                    <x-icon name="filter" class="h-3.5 w-3.5" />
                    <span>Filter</span>
                </button>

                @if (request()->filled('q') || request()->filled('priority'))
                    <a href="{{ route('tasks.' . $section) }}" class="inline-flex h-11 items-center gap-1 rounded-xl bg-rose-50 px-3.5 text-xs font-bold text-rose-600 transition hover:bg-rose-100 dark:bg-rose-950/40 dark:text-rose-400">
                        <x-icon name="x" class="h-3.5 w-3.5" />
                        <span>Clear filters</span>
                    </a>
                @endif
            </form>
        </section>

        <section aria-label="{{ $title }} tasks" class="overflow-hidden rounded-2xl border border-slate-200/80 bg-white shadow-sm dark:border-slate-800 dark:bg-slate-900">
            @forelse ($tasks as $task)
                <article class="group flex flex-wrap items-center gap-4 border-b border-slate-100 p-5 transition last:border-0 hover:bg-slate-50/75 dark:border-slate-800 dark:hover:bg-slate-800/45">
                    <form method="POST" action="{{ route('tasks.toggle-status', $task) }}">
                        @csrf @method('PATCH')
                        <button type="submit" aria-label="{{ $task->status === 'completed' ? 'Reopen' : 'Complete' }} {{ $task->title }}"
                            class="flex h-10 w-10 items-center justify-center rounded-xl border transition {{ $task->status === 'completed' ? 'border-emerald-200 bg-emerald-50 text-emerald-600 dark:border-emerald-900/60 dark:bg-emerald-950/50 dark:text-emerald-400' : 'border-slate-200 bg-slate-50 text-slate-400 hover:border-emerald-300 hover:text-emerald-600 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300' }}">
                            <x-icon name="check-circle" class="h-5 w-5" />
                        </button>
                    </form>

                    <div class="min-w-0 flex-1">
                        <div class="flex flex-wrap items-center gap-2">
                            <a href="{{ route('tasks.show', $task) }}" class="break-words text-base font-bold text-slate-950 transition hover:text-indigo-600 dark:text-white dark:hover:text-indigo-400 {{ $task->status === 'completed' ? 'line-through opacity-65' : '' }}">
                                {{ $task->title }}
                            </a>
                            <span class="inline-flex items-center gap-1 rounded-full border px-2 py-0.5 text-[10.5px] font-bold {{ $priorityColors[$task->priority] ?? '' }}">
                                <span class="h-1.5 w-1.5 rounded-full {{ $priorityDots[$task->priority] ?? '' }}"></span>
                                {{ ucfirst($task->priority) }}
                            </span>
                            @if ($task->category)
                                <span class="rounded-full border border-indigo-200/80 bg-indigo-50/70 px-2 py-0.5 text-[10.5px] font-bold text-indigo-700 dark:border-indigo-900/50 dark:bg-indigo-950/40 dark:text-indigo-300">
                                    {{ $task->category }}
                                </span>
                            @endif
                        </div>

                        <p class="mt-1 text-xs {{ $task->is_overdue ? 'font-bold text-rose-600 dark:text-rose-400' : 'text-slate-500 dark:text-slate-400' }}">
                            {{ $task->due_date ? 'Due ' . $task->due_date->format('M j, Y') : 'No due date' }}
                            · {{ ucfirst(str_replace('_', ' ', $task->status)) }}
                            @if($task->is_pinned) · 📌 Pinned @endif
                        </p>
                    </div>

                    <div class="flex items-center gap-2">
                        <a href="{{ route('focus', ['task' => $task->id]) }}" class="inline-flex h-9 items-center gap-1.5 rounded-xl border border-slate-200 px-3 text-xs font-bold text-slate-600 transition hover:border-indigo-200 hover:bg-indigo-50 hover:text-indigo-600 dark:border-slate-700 dark:text-slate-300">
                            <x-icon name="timer" class="h-3.5 w-3.5" />
                            <span class="hidden sm:inline">Focus</span>
                        </a>
                        <a href="{{ route('tasks.edit', $task) }}" data-edit-task-id="{{ $task->id }}" class="inline-flex h-9 items-center gap-1.5 rounded-xl border border-slate-200 px-3 text-xs font-bold text-slate-600 transition hover:border-blue-200 hover:bg-blue-50 hover:text-blue-600 dark:border-slate-700 dark:text-slate-300">
                            <x-icon name="edit" class="h-3.5 w-3.5" />
                            <span>Edit</span>
                        </a>
                    </div>
                </article>
            @empty
                <div class="px-6 py-16 text-center">
                    <span class="mx-auto flex h-14 w-14 items-center justify-center rounded-2xl bg-indigo-50 text-indigo-600 dark:bg-indigo-950/60 dark:text-indigo-400">
                        <x-icon name="check-circle" class="h-7 w-7" />
                    </span>
                    <h2 class="mt-4 text-lg font-bold text-slate-900 dark:text-white">{{ $total > 0 ? 'No matching tasks' : 'No ' . strtolower($title) . ' tasks' }}</h2>
                    <p class="mt-1.5 text-sm text-slate-500 dark:text-slate-400">{{ $total > 0 ? 'Try another search or clear your filters.' : match ($section) { 'today' => 'Tasks with today’s due date will appear here.', 'overdue' => 'You are all caught up. Keep your next deadlines on track.', 'completed' => 'Tasks you finish will appear here.' } }}</p>
                    <a href="{{ route($total > 0 ? 'tasks.' . $section : 'tasks.index') }}" class="mt-5 inline-flex items-center gap-1.5 text-sm font-bold text-indigo-600 hover:underline dark:text-indigo-400">
                        <span>{{ $total > 0 ? 'Clear filters' : 'Back to My Tasks' }}</span>
                        <x-icon name="arrow-right" class="h-4 w-4" />
                    </a>
                </div>
            @endforelse
        </section>

        {{ $tasks->links() }}
    </div>
@endsection
