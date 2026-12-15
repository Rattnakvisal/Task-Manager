@extends('layouts.app')

@section('title', 'All Tasks - WorkMind')

@section('content')
    @php
        $activeSort = $activeSort ?? request('sort', 'recommended');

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

        $statusColors = [
            'pending' => 'bg-amber-50 text-amber-700 ring-amber-600/10 dark:bg-amber-950/50 dark:text-amber-300 dark:ring-amber-500/20',
            'in_progress' => 'bg-blue-50 text-blue-700 ring-blue-600/10 dark:bg-blue-950/60 dark:text-blue-400 dark:ring-blue-500/20',
            'completed' => 'bg-emerald-50 text-emerald-700 ring-emerald-600/10 dark:bg-emerald-950/60 dark:text-emerald-400 dark:ring-emerald-500/20',
        ];

        $statusDots = [
            'pending' => 'bg-amber-500',
            'in_progress' => 'bg-blue-500',
            'completed' => 'bg-emerald-500',
        ];

        $taskIcons = ['clipboard', 'activity', 'list', 'layers'];

        $taskIconColors = [
            'bg-indigo-50 text-indigo-600 dark:bg-indigo-950/60 dark:text-indigo-400',
            'bg-violet-50 text-violet-600 dark:bg-violet-950/60 dark:text-violet-400',
            'bg-amber-50 text-amber-600 dark:bg-amber-950/60 dark:text-amber-400',
            'bg-emerald-50 text-emerald-600 dark:bg-emerald-950/60 dark:text-emerald-400',
        ];

        $hasFilters = request('q') || request('status') || request('priority') || request('category') || ($activeSort !== 'recommended');
    @endphp

    <div class="mx-auto max-w-[1500px] space-y-6">

        {{-- =========================================================
            HERO HEADER
        ========================================================== --}}
        <section class="relative rounded-3xl border border-slate-200/80 bg-white shadow-sm transition-colors duration-200 dark:border-slate-800 dark:bg-slate-900">
            <div class="pointer-events-none absolute inset-0 overflow-hidden rounded-3xl">
                <div class="absolute -right-24 -top-24 h-72 w-72 rounded-full bg-indigo-100/60 blur-3xl dark:bg-indigo-900/20"></div>
                <div class="absolute right-56 top-10 h-32 w-32 rounded-full bg-blue-100/50 blur-3xl dark:bg-blue-900/20"></div>
            </div>

            <div class="relative flex flex-col gap-6 px-6 py-7 sm:px-8 lg:flex-row lg:items-center lg:justify-between">
                <div>
                    <div class="mb-3 flex items-center gap-2">
                        <span class="inline-flex items-center gap-2 rounded-full border border-indigo-200/80 bg-indigo-50 px-3 py-1 text-xs font-bold text-indigo-700 dark:border-indigo-900/60 dark:bg-indigo-950/70 dark:text-indigo-300">
                            <span class="h-1.5 w-1.5 rounded-full bg-indigo-500"></span>
                            <span>All Work</span>
                        </span>
                        <span class="rounded-full bg-slate-100 px-2.5 py-1 text-xs font-bold text-slate-600 dark:bg-slate-800 dark:text-slate-300">
                            {{ $tasks->count() }} {{ Str::plural('task', $tasks->count()) }}
                        </span>
                    </div>

                    <h1 class="text-3xl font-black tracking-tight text-slate-950 sm:text-4xl dark:text-white" data-i18n="all_tasks">
                        All Tasks
                    </h1>

                    <p class="mt-2 max-w-xl text-sm leading-6 text-slate-500 sm:text-base dark:text-slate-400">
                        Search, filter, sort, and manage every task in your workspace from one organized database view.
                    </p>
                </div>

                <div class="flex flex-wrap items-center gap-2.5">
                    {{-- Export Dropdown --}}
                    <div class="relative" data-dropdown>
                        <button type="button" data-dropdown-toggle aria-haspopup="menu" aria-expanded="false"
                            class="inline-flex h-11 items-center justify-center gap-2 rounded-xl border border-slate-200/90 bg-white px-4 text-xs font-bold text-slate-700 shadow-2xs transition hover:border-slate-300 hover:bg-slate-50 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-200 dark:hover:bg-slate-700">
                            <x-icon name="download" class="h-4 w-4 text-indigo-600 dark:text-indigo-400" />
                            <span data-i18n="export">Export</span>
                            <svg viewBox="0 0 24 24" class="h-3.5 w-3.5 text-slate-400 transition-transform duration-200" data-dropdown-chevron fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m6 9 6 6 6-6" /></svg>
                        </button>
                        <div class="wm-dropdown-panel absolute right-0 top-12 z-40 hidden w-56" data-dropdown-menu role="menu">
                            <a href="{{ route('tasks.export', 'csv') }}" role="menuitem" class="wm-dropdown-item">
                                <span class="wm-opt-badge wm-opt-badge--emerald">
                                    <x-icon name="analytics" class="h-3.5 w-3.5" />
                                </span>
                                <span class="min-w-0 flex-1">
                                    <span class="block text-xs font-bold" data-i18n="export_csv">Export as CSV</span>
                                    <span class="block text-[10.5px] font-normal text-slate-400">Spreadsheet & Excel ready</span>
                                </span>
                            </a>
                            <a href="{{ route('tasks.export', 'json') }}" role="menuitem" class="wm-dropdown-item">
                                <span class="wm-opt-badge wm-opt-badge--sky">
                                    <x-icon name="code" class="h-3.5 w-3.5" />
                                </span>
                                <span class="min-w-0 flex-1">
                                    <span class="block text-xs font-bold" data-i18n="export_json">Export as JSON</span>
                                    <span class="block text-[10.5px] font-normal text-slate-400">Structured backup & API data</span>
                                </span>
                            </a>
                        </div>
                    </div>

                    <a href="{{ route('tasks.index') }}"
                        class="inline-flex h-11 items-center justify-center gap-2 rounded-xl border border-slate-200/90 bg-white px-4 text-xs font-bold text-slate-700 shadow-2xs transition hover:bg-slate-50 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-200 dark:hover:bg-slate-700">
                        <x-icon name="kanban" class="h-4 w-4" />
                        <span data-i18n="view_kanban">Kanban</span>
                    </a>

                    <a href="{{ route('tasks.create') }}" data-open-task-modal
                        class="inline-flex h-11 items-center justify-center gap-2 rounded-xl bg-gradient-to-r from-indigo-600 to-blue-600 px-5 text-sm font-bold text-white shadow-md shadow-indigo-600/20 transition duration-200 hover:-translate-y-0.5 hover:from-indigo-700 hover:to-blue-700">
                        <x-icon name="plus" class="h-4 w-4" />
                        <span data-i18n="new_task">New Task</span>
                    </a>
                </div>
            </div>
        </section>

        {{-- =========================================================
            TASK DATABASE CARD
        ========================================================== --}}
        <section class="rounded-2xl border border-slate-200/80 bg-white shadow-sm transition-colors duration-200 dark:border-slate-800 dark:bg-slate-900">
            {{-- TOP TOOLBAR --}}
            <div class="border-b border-slate-100 px-5 py-5 sm:px-6 dark:border-slate-800">
                <div class="flex flex-col gap-4 xl:flex-row xl:items-center xl:justify-between">
                    <div class="flex items-center gap-3">
                        <span class="flex h-10 w-10 items-center justify-center rounded-xl bg-indigo-50 text-indigo-600 dark:bg-indigo-950/60 dark:text-indigo-400">
                            <x-icon name="list" class="h-5 w-5" />
                        </span>
                        <div>
                            <h2 class="font-bold text-slate-950 dark:text-white" data-i18n="task_overview">
                                Task Database
                            </h2>
                            <p class="mt-0.5 text-xs text-slate-500 dark:text-slate-400">
                                Browse, filter, and organize all workspace tasks
                            </p>
                        </div>
                    </div>

                    {{-- Filters with Beautiful Custom Dropdowns --}}
                    <form method="GET" action="{{ route('all-tasks') }}" class="flex w-full flex-wrap items-center gap-2.5 xl:w-auto">
                        <div class="relative min-w-[210px] flex-1 xl:w-64 xl:flex-none">
                            <x-icon name="search" class="pointer-events-none absolute left-3.5 top-1/2 h-4 w-4 -translate-y-1/2 text-slate-400 dark:text-slate-500" />
                            <input
                                type="search"
                                name="q"
                                value="{{ request('q') }}"
                                placeholder="Search tasks..."
                                class="h-11 w-full rounded-xl border border-slate-200 bg-slate-50/50 pl-10 pr-4 text-sm text-slate-700 outline-none transition placeholder:text-slate-400 hover:border-slate-300 focus:border-indigo-500 focus:bg-white focus:ring-3 focus:ring-indigo-100 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-200 dark:focus:ring-indigo-900/40"
                            >
                        </div>

                        <div class="w-40">
                            <select name="status" data-submit-on-change aria-label="Filter by status" class="h-11 w-full rounded-xl border border-slate-200 bg-white px-3 text-sm font-medium text-slate-700">
                                <option value="">All Status</option>
                                <option value="pending" @selected(request('status') === 'pending') data-i18n="pending">Pending</option>
                                <option value="in_progress" @selected(request('status') === 'in_progress') data-i18n="in_progress">In Progress</option>
                                <option value="completed" @selected(request('status') === 'completed') data-i18n="completed">Completed</option>
                            </select>
                        </div>

                        <div class="w-40">
                            <select name="priority" data-submit-on-change aria-label="Filter by priority" class="h-11 w-full rounded-xl border border-slate-200 bg-white px-3 text-sm font-medium text-slate-700">
                                <option value="" data-i18n="all_priority">All Priority</option>
                                <option value="high" @selected(request('priority') === 'high') data-i18n="high">High</option>
                                <option value="medium" @selected(request('priority') === 'medium') data-i18n="medium">Medium</option>
                                <option value="low" @selected(request('priority') === 'low') data-i18n="low">Low</option>
                            </select>
                        </div>

                        @if ($categories->isNotEmpty())
                            <div class="w-42">
                                <select name="category" data-submit-on-change aria-label="Filter by category" class="h-11 w-full rounded-xl border border-slate-200 bg-white px-3 text-sm font-medium text-slate-700">
                                    <option value="" data-i18n="all_categories">All Categories</option>
                                    @foreach ($categories as $cat)
                                        <option value="{{ $cat }}" @selected(request('category') === $cat)>{{ $cat }}</option>
                                    @endforeach
                                </select>
                            </div>
                        @endif

                        <div class="w-44">
                            <select name="sort" data-submit-on-change aria-label="Sort tasks" class="h-11 w-full rounded-xl border border-slate-200 bg-white px-3 text-sm font-medium text-slate-700">
                                <option value="recommended" @selected($activeSort === 'recommended') data-i18n="sort_recommended">Smart Order</option>
                                <option value="due_soon" @selected($activeSort === 'due_soon') data-i18n="sort_due_soon">Due Soonest</option>
                                <option value="priority" @selected($activeSort === 'priority') data-i18n="sort_priority_high">Highest Priority</option>
                                <option value="newest" @selected($activeSort === 'newest') data-i18n="sort_newest">Newest First</option>
                                <option value="title" @selected($activeSort === 'title') data-i18n="sort_title_az">Title (A–Z)</option>
                            </select>
                        </div>

                        <button type="submit"
                            class="inline-flex h-11 items-center justify-center gap-2 rounded-xl bg-indigo-600 px-5 text-xs font-bold text-white shadow-sm transition hover:bg-indigo-700">
                            <x-icon name="search" class="h-4 w-4" />
                            <span>Search</span>
                        </button>
                    </form>
                </div>

                @if ($hasFilters)
                    <div class="mt-4 flex flex-wrap items-center gap-2 border-t border-slate-100 pt-3.5 dark:border-slate-800">
                        <span class="text-xs font-semibold text-slate-400 dark:text-slate-500">Active filters:</span>

                        @if (request('q'))
                            <span class="inline-flex items-center rounded-lg bg-slate-100 px-2.5 py-1 text-xs font-semibold text-slate-600 dark:bg-slate-800 dark:text-slate-300">
                                Search: "{{ request('q') }}"
                            </span>
                        @endif
                        @if (request('status'))
                            <span class="inline-flex items-center rounded-lg bg-blue-50 px-2.5 py-1 text-xs font-semibold text-blue-700 dark:bg-blue-950/70 dark:text-blue-300">
                                {{ ucfirst(str_replace('_', ' ', request('status'))) }}
                            </span>
                        @endif
                        @if (request('priority'))
                            <span class="inline-flex items-center rounded-lg bg-amber-50 px-2.5 py-1 text-xs font-semibold text-amber-700 dark:bg-amber-950/70 dark:text-amber-300">
                                {{ ucfirst(request('priority')) }} Priority
                            </span>
                        @endif
                        @if (request('category'))
                            <span class="inline-flex items-center rounded-lg bg-indigo-50 px-2.5 py-1 text-xs font-semibold text-indigo-700 dark:bg-indigo-950/70 dark:text-indigo-300">
                                {{ request('category') }}
                            </span>
                        @endif

                        <a href="{{ route('all-tasks') }}" class="ml-auto inline-flex items-center gap-1 rounded-lg bg-rose-50 px-2.5 py-1 text-xs font-bold text-rose-600 transition hover:bg-rose-100 dark:bg-rose-950/40 dark:text-rose-400">
                            <x-icon name="x" class="h-3 w-3" />
                            <span data-i18n="clear_all_filters">Reset filters</span>
                        </a>
                    </div>
                @endif
            </div>

            {{-- EMPTY STATE --}}
            @if ($tasks->isEmpty())
                <div class="flex min-h-[400px] flex-col items-center justify-center px-6 py-16 text-center">
                    <div class="mb-4 flex h-16 w-16 items-center justify-center rounded-2xl bg-indigo-50 text-indigo-600 dark:bg-indigo-950/60 dark:text-indigo-400">
                        <x-icon name="inbox" class="h-7 w-7" />
                    </div>
                    <h2 class="text-lg font-bold text-slate-950 dark:text-white" data-i18n="no_tasks_found">
                        No tasks found
                    </h2>
                    <p class="mt-1.5 max-w-sm text-sm leading-6 text-slate-500 dark:text-slate-400">
                        We couldn't find a task matching your current search or filters.
                    </p>
                    <div class="mt-6 flex flex-wrap items-center justify-center gap-3">
                        @if ($hasFilters)
                            <a href="{{ route('all-tasks') }}"
                                class="inline-flex h-10 items-center justify-center rounded-xl border border-slate-200 bg-white px-4 text-xs font-bold text-slate-600 shadow-2xs transition hover:bg-slate-50 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300">
                                Clear Filters
                            </a>
                        @endif
                        <a href="{{ route('tasks.create') }}" data-open-task-modal
                            class="inline-flex h-10 items-center justify-center gap-2 rounded-xl bg-indigo-600 px-4 text-xs font-bold text-white transition hover:bg-indigo-700">
                            <x-icon name="plus" class="h-4 w-4" />
                            <span data-i18n="create_task">Create Task</span>
                        </a>
                    </div>
                </div>
            @else
                <div class="hidden grid-cols-[minmax(0,1fr)_130px_150px_130px] gap-4 border-b border-slate-100 bg-slate-50/60 px-6 py-3.5 text-[10px] font-extrabold uppercase tracking-[0.14em] text-slate-400 lg:grid dark:border-slate-800 dark:bg-slate-800/50">
                    <span data-i18n="task">Task Details</span>
                    <span data-i18n="priority">Priority</span>
                    <span data-i18n="status">Status</span>
                    <span class="text-right" data-i18n="actions">Actions</span>
                </div>

                <div class="divide-y divide-slate-100 dark:divide-slate-800">
                    @foreach ($tasks as $task)
                        <div class="group grid gap-4 px-5 py-4.5 transition duration-200 hover:bg-slate-50/75 sm:px-6 lg:grid-cols-[minmax(0,1fr)_130px_150px_130px] lg:items-center dark:hover:bg-slate-800/50">
                            <div class="flex min-w-0 items-start gap-4">
                                <span class="flex h-11 w-11 shrink-0 items-center justify-center rounded-xl {{ $taskIconColors[$loop->index % count($taskIconColors)] }}">
                                    <x-icon :name="$taskIcons[$loop->index % count($taskIcons)]" class="h-5 w-5" />
                                </span>

                                <div class="min-w-0 flex-1">
                                    <div class="flex flex-wrap items-center gap-2">
                                        <p class="truncate text-sm font-bold text-slate-950 sm:text-base dark:text-white {{ $task->status === 'completed' ? 'task-completed-text' : '' }}">
                                            <a href="{{ route('tasks.show', $task) }}" class="transition hover:text-indigo-600 dark:hover:text-indigo-400">{{ $task->title }}</a>
                                        </p>
                                        @if ($task->category)
                                            <span class="rounded-full border border-indigo-200/80 bg-indigo-50/70 px-2 py-0.5 text-[10.5px] font-bold text-indigo-700 dark:border-indigo-900/50 dark:bg-indigo-950/50 dark:text-indigo-300">
                                                {{ $task->category }}
                                            </span>
                                        @endif
                                    </div>

                                    @if ($task->description && $task->description !== 'Created via Nova in WorkMind.')
                                        <p class="mt-1 line-clamp-2 max-w-2xl text-xs sm:text-sm leading-6 text-slate-500 dark:text-slate-400">
                                            {{ $task->description }}
                                        </p>
                                    @endif

                                    <div class="mt-2 flex flex-wrap items-center gap-3 text-xs">
                                        @if ($task->due_date)
                                            <span class="inline-flex items-center gap-1.5 font-medium {{ $task->is_overdue ? 'font-bold text-rose-600 dark:text-rose-400' : 'text-slate-400 dark:text-slate-400' }}">
                                                <x-icon name="calendar" class="h-3.5 w-3.5" />
                                                Due {{ $task->due_date->format('M d, Y') }}
                                                @if ($task->end_date)
                                                    – {{ $task->end_date->format('M d, Y') }}
                                                @endif
                                            </span>
                                        @else
                                            <span class="inline-flex items-center gap-1.5 text-slate-400 dark:text-slate-500">
                                                <x-icon name="calendar" class="h-3.5 w-3.5" />
                                                No due date
                                            </span>
                                        @endif

                                        @if ($task->subtasks_count > 0)
                                            <span class="inline-flex items-center gap-1 rounded-md bg-slate-100 px-2 py-0.5 text-[11px] font-bold text-slate-600 dark:bg-slate-800 dark:text-slate-300">
                                                ✓ {{ $task->completed_subtasks_count }}/{{ $task->subtasks_count }}
                                            </span>
                                        @endif
                                    </div>
                                </div>
                            </div>

                            <div>
                                <span class="mb-1 block text-[10px] font-bold uppercase tracking-wide text-slate-400 lg:hidden">Priority</span>
                                <span class="inline-flex w-fit items-center gap-1.5 rounded-full px-2.5 py-1 text-xs font-bold ring-1 ring-inset {{ $priorityColors[$task->priority] ?? '' }}">
                                    <span class="h-1.5 w-1.5 rounded-full {{ $priorityDots[$task->priority] ?? '' }}"></span>
                                    {{ ucfirst($task->priority) }}
                                </span>
                            </div>

                            <div>
                                <span class="mb-1 block text-[10px] font-bold uppercase tracking-wide text-slate-400 lg:hidden">Status</span>
                                <span class="inline-flex w-fit items-center gap-1.5 rounded-full px-2.5 py-1 text-xs font-bold ring-1 ring-inset {{ $statusColors[$task->status] ?? '' }}">
                                    <span class="h-1.5 w-1.5 rounded-full {{ $statusDots[$task->status] ?? '' }}"></span>
                                    {{ ucfirst(str_replace('_', ' ', $task->status)) }}
                                </span>
                            </div>

                            <div class="flex items-center gap-1.5 lg:justify-end">
                                <a href="{{ route('focus', ['task' => $task->id]) }}"
                                    class="inline-flex h-9 w-9 items-center justify-center rounded-xl border border-slate-200 bg-white text-slate-500 transition hover:border-indigo-200 hover:bg-indigo-50 hover:text-indigo-600 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-400 dark:hover:text-indigo-400"
                                    title="Start Focus">
                                    <x-icon name="timer" class="h-4 w-4" />
                                </a>

                                <button type="button" data-edit-task-id="{{ $task->id }}"
                                    class="inline-flex h-9 w-9 items-center justify-center rounded-xl border border-slate-200 bg-white text-slate-500 transition hover:border-blue-200 hover:bg-blue-50 hover:text-blue-600 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-400 dark:hover:text-blue-400"
                                    title="Edit task"
                                    aria-label="Edit {{ $task->title }}">
                                    <x-icon name="edit" class="h-4 w-4" />
                                </button>

                                <form method="POST" action="{{ route('tasks.destroy', $task) }}" data-confirm="Delete this task?">
                                    @csrf
                                    @method('DELETE')
                                    <button type="submit"
                                        class="inline-flex h-9 w-9 items-center justify-center rounded-xl border border-rose-100 bg-white text-rose-500 transition hover:border-rose-200 hover:bg-rose-50 hover:text-rose-600 dark:border-rose-950/60 dark:bg-slate-800 dark:text-rose-400 dark:hover:bg-rose-950/40"
                                        title="Delete task"
                                        aria-label="Delete {{ $task->title }}">
                                        <x-icon name="trash" class="h-4 w-4" />
                                    </button>
                                </form>
                            </div>
                        </div>
                    @endforeach
                </div>

                <div class="flex flex-col gap-3 rounded-b-2xl border-t border-slate-100 bg-slate-50/50 px-5 py-4 sm:flex-row sm:items-center sm:justify-between sm:px-6 dark:border-slate-800 dark:bg-slate-900/60">
                    <p class="text-xs font-medium text-slate-400">
                        Showing <span class="font-bold text-slate-700 dark:text-slate-200">{{ $tasks->count() }}</span> {{ Str::plural('task', $tasks->count()) }}
                    </p>
                    <a href="{{ route('tasks.create') }}" data-open-task-modal
                        class="inline-flex items-center gap-1.5 text-xs font-bold text-indigo-600 transition hover:text-indigo-800 dark:text-indigo-400 dark:hover:text-indigo-300">
                        <x-icon name="plus" class="h-3.5 w-3.5" />
                        <span data-i18n="create_task">Add another task</span>
                    </a>
                </div>
            @endif
        </section>
    </div>
@endsection
