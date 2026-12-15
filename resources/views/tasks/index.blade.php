@extends('layouts.app')

@section('title', 'My Tasks - Workspace')

@section('content')
    @php
        $activeStatus = $activeStatus ?? request('status');
        $activePriority = $activePriority ?? request('priority');
        $activeCategory = $activeCategory ?? request('category');
        $activeSort = $activeSort ?? request('sort', 'recommended');
        $activeView = $view;

        $allTasksCollection = $allTasks ?? $tasks;
        $totalWorkspaceCount = $allTasksCollection->count();
        $completedWorkspaceCount = $allTasksCollection->where('status', 'completed')->count();
        $inProgressWorkspaceCount = $allTasksCollection->where('status', 'in_progress')->count();
        $overdueWorkspaceCount = $allTasksCollection->filter(fn ($t) => $t->is_overdue)->count();
        $completionPercent = $totalWorkspaceCount > 0
            ? (int) round(($completedWorkspaceCount / $totalWorkspaceCount) * 100)
            : 0;

        $pendingTasks = $tasks->where('status', 'pending');
        $inProgressTasks = $tasks->where('status', 'in_progress');
        $completedTasks = $tasks->where('status', 'completed');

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

        $statusColors = [
            'pending' => 'bg-amber-50 text-amber-700 border-amber-200/80 dark:bg-amber-950/40 dark:text-amber-300 dark:border-amber-900/50',
            'in_progress' => 'bg-blue-50 text-blue-700 border-blue-200/80 dark:bg-blue-950/40 dark:text-blue-300 dark:border-blue-900/50',
            'completed' => 'bg-emerald-50 text-emerald-700 border-emerald-200/80 dark:bg-emerald-950/40 dark:text-emerald-300 dark:border-emerald-900/50',
        ];

        $statusDots = [
            'pending' => 'bg-amber-500',
            'in_progress' => 'bg-blue-500',
            'completed' => 'bg-emerald-500',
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

        $hasActiveFilters = request()->hasAny(['due', 'pinned', 'priority', 'status', 'category', 'q']) || ($activeSort !== 'recommended');
    @endphp

    <div class="mx-auto max-w-[1600px] space-y-5">

        {{-- =========================================================
            HEADER, HERO & INTERACTIVE KPI STRIP
        ========================================================== --}}
        <section class="relative rounded-3xl border border-slate-200/80 bg-white p-6 shadow-sm sm:p-7 dark:border-slate-800 dark:bg-slate-900">
            {{-- Decorative clipped aura background --}}
            <div class="pointer-events-none absolute inset-0 overflow-hidden rounded-3xl">
                <div class="absolute -right-20 -top-24 h-64 w-64 rounded-full bg-indigo-100/60 blur-3xl dark:bg-indigo-900/20"></div>
                <div class="absolute right-48 top-10 h-36 w-36 rounded-full bg-blue-100/50 blur-3xl dark:bg-blue-900/20"></div>
            </div>

            <div class="relative flex flex-col gap-5 lg:flex-row lg:items-center lg:justify-between">
                <div>
                    <div class="mb-2.5 flex flex-wrap items-center gap-2">
                        <span class="inline-flex items-center gap-1.5 rounded-full border border-indigo-200/80 bg-indigo-50/90 px-3 py-1 text-xs font-bold text-indigo-700 dark:border-indigo-900/60 dark:bg-indigo-950/60 dark:text-indigo-300">
                            <span class="h-1.5 w-1.5 rounded-full bg-indigo-500"></span>
                            <span data-i18n="workspace">Workspace</span>
                        </span>
                        <span class="inline-flex items-center gap-1.5 rounded-full border border-slate-200/80 bg-slate-50 px-2.5 py-1 text-xs font-bold text-slate-600 dark:border-slate-800 dark:bg-slate-800/80 dark:text-slate-300">
                            <span id="header-total-count">{{ $tasks->count() }}</span>
                            <span data-i18n="total_tasks">Tasks</span>
                        </span>
                        @if ($totalWorkspaceCount > 0)
                            <span class="inline-flex items-center gap-1.5 rounded-full border border-emerald-200/80 bg-emerald-50/80 px-2.5 py-1 text-xs font-bold text-emerald-700 dark:border-emerald-900/60 dark:bg-emerald-950/50 dark:text-emerald-300">
                                <x-icon name="check-circle" class="h-3.5 w-3.5" />
                                <span>{{ $completionPercent }}% Done</span>
                            </span>
                        @endif
                    </div>

                    <h1 class="text-3xl font-black tracking-tight text-slate-950 sm:text-4xl dark:text-white" data-i18n="my_tasks">
                        My Tasks
                    </h1>
                    <p class="mt-1.5 max-w-2xl text-sm leading-6 text-slate-500 dark:text-slate-400" data-i18n="my_tasks_sub">
                        Plan, prioritize, and track work from one interactive Kanban and list board.
                    </p>
                </div>

                <div class="flex flex-wrap items-center gap-2.5">
                    {{-- View mode switcher --}}
                    <div class="flex items-center rounded-2xl border border-slate-200/90 bg-slate-100/80 p-1 dark:border-slate-700/80 dark:bg-slate-800/90" role="tablist" aria-label="Task Views">
                        <button type="button" data-view-btn="kanban"
                            class="view-btn flex items-center gap-1.5 rounded-xl px-3.5 py-2 text-xs font-bold transition {{ $activeView === 'kanban' ? 'bg-white text-blue-600 shadow-sm dark:bg-slate-900 dark:text-blue-400' : 'text-slate-500 hover:text-slate-800 dark:text-slate-400 dark:hover:text-white' }}">
                            <x-icon name="kanban" class="h-3.5 w-3.5" />
                            <span data-i18n="view_kanban">Kanban</span>
                        </button>
                        <button type="button" data-view-btn="list"
                            class="view-btn flex items-center gap-1.5 rounded-xl px-3.5 py-2 text-xs font-bold transition {{ $activeView === 'list' ? 'bg-white text-blue-600 shadow-sm dark:bg-slate-900 dark:text-blue-400' : 'text-slate-500 hover:text-slate-800 dark:text-slate-400 dark:hover:text-white' }}">
                            <x-icon name="list" class="h-3.5 w-3.5" />
                            <span data-i18n="view_list">List</span>
                        </button>
                        <button type="button" data-view-btn="grid"
                            class="view-btn flex items-center gap-1.5 rounded-xl px-3.5 py-2 text-xs font-bold transition {{ $activeView === 'grid' ? 'bg-white text-blue-600 shadow-sm dark:bg-slate-900 dark:text-blue-400' : 'text-slate-500 hover:text-slate-800 dark:text-slate-400 dark:hover:text-white' }}">
                            <x-icon name="grid" class="h-3.5 w-3.5" />
                            <span data-i18n="view_grid">Grid</span>
                        </button>
                    </div>

                    {{-- Beautiful Export Dropdown --}}
                    <div class="relative" data-dropdown>
                        <button type="button" data-dropdown-toggle aria-haspopup="menu" aria-expanded="false"
                            class="inline-flex h-11 items-center justify-center gap-2 rounded-xl border border-slate-200/90 bg-white px-4 text-xs font-bold text-slate-700 shadow-2xs transition hover:border-slate-300 hover:bg-slate-50 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-200 dark:hover:bg-slate-700">
                            <x-icon name="download" class="h-4 w-4 text-indigo-600 dark:text-indigo-400" />
                            <span data-i18n="export">Export</span>
                            <svg viewBox="0 0 24 24" class="h-3.5 w-3.5 text-slate-400 transition-transform duration-200" data-dropdown-chevron fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m6 9 6 6 6-6" /></svg>
                        </button>
                        <div class="wm-dropdown-panel absolute right-0 top-12 z-40 hidden w-56" data-dropdown-menu role="menu">
                            <div class="px-2.5 py-1.5 text-[10px] font-extrabold uppercase tracking-wider text-slate-400 dark:text-slate-500">
                                Download Workspace Data
                            </div>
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

                    {{-- Add Task Primary Button --}}
                    <button type="button" data-open-task-modal
                        class="inline-flex h-11 items-center justify-center gap-2 rounded-xl bg-gradient-to-r from-indigo-600 to-blue-600 px-5 text-sm font-bold text-white shadow-md shadow-indigo-600/20 transition hover:-translate-y-0.5 hover:from-indigo-700 hover:to-blue-700 active:scale-95">
                        <x-icon name="plus" class="h-4 w-4" />
                        <span data-i18n="new_task">New Task</span>
                    </button>
                </div>
            </div>

            {{-- Interactive KPI Overview Strip --}}
            <div class="relative mt-6 grid grid-cols-2 gap-3 border-t border-slate-100 pt-5 lg:grid-cols-4 dark:border-slate-800/80">
                <a href="{{ route('tasks.index') }}"
                    class="group flex items-center gap-3.5 rounded-2xl border p-3.5 transition {{ !$activeStatus && !request('due') ? 'border-indigo-200 bg-indigo-50/45 dark:border-indigo-900/60 dark:bg-indigo-950/25' : 'border-slate-200/70 bg-slate-50/60 hover:border-indigo-200 hover:bg-white dark:border-slate-800 dark:bg-slate-800/40 dark:hover:border-slate-700' }}">
                    <span class="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl bg-indigo-100/80 text-indigo-600 dark:bg-indigo-950/80 dark:text-indigo-400">
                        <x-icon name="clipboard" class="h-5 w-5" />
                    </span>
                    <div class="min-w-0">
                        <p class="text-[11px] font-bold uppercase tracking-wider text-slate-400 dark:text-slate-500" data-i18n="kpi_total_tasks">Total Tasks</p>
                        <p class="text-xl font-black text-slate-950 dark:text-white">{{ $totalWorkspaceCount }}</p>
                    </div>
                </a>

                <a href="{{ route('tasks.index', ['status' => 'in_progress']) }}"
                    class="group flex items-center gap-3.5 rounded-2xl border p-3.5 transition {{ $activeStatus === 'in_progress' ? 'border-blue-200 bg-blue-50/50 dark:border-blue-900/60 dark:bg-blue-950/30' : 'border-slate-200/70 bg-slate-50/60 hover:border-blue-200 hover:bg-white dark:border-slate-800 dark:bg-slate-800/40 dark:hover:border-slate-700' }}">
                    <span class="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl bg-blue-100/80 text-blue-600 dark:bg-blue-950/80 dark:text-blue-400">
                        <x-icon name="layers" class="h-5 w-5" />
                    </span>
                    <div class="min-w-0">
                        <p class="text-[11px] font-bold uppercase tracking-wider text-slate-400 dark:text-slate-500" data-i18n="kpi_in_progress">In Progress</p>
                        <p class="text-xl font-black text-slate-950 dark:text-white">{{ $inProgressWorkspaceCount }}</p>
                    </div>
                </a>

                <a href="{{ route('tasks.index', ['status' => 'completed']) }}"
                    class="group flex items-center gap-3.5 rounded-2xl border p-3.5 transition {{ $activeStatus === 'completed' ? 'border-emerald-200 bg-emerald-50/50 dark:border-emerald-900/60 dark:bg-emerald-950/30' : 'border-slate-200/70 bg-slate-50/60 hover:border-emerald-200 hover:bg-white dark:border-slate-800 dark:bg-slate-800/40 dark:hover:border-slate-700' }}">
                    <span class="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl bg-emerald-100/80 text-emerald-600 dark:bg-emerald-950/80 dark:text-emerald-400">
                        <x-icon name="check-circle" class="h-5 w-5" />
                    </span>
                    <div class="min-w-0 flex-1">
                        <div class="flex items-center justify-between gap-2">
                            <p class="text-[11px] font-bold uppercase tracking-wider text-slate-400 dark:text-slate-500" data-i18n="kpi_completed">Completed</p>
                            <span class="text-[11px] font-extrabold text-emerald-600 dark:text-emerald-400">{{ $completionPercent }}%</span>
                        </div>
                        <p class="text-xl font-black text-slate-950 dark:text-white">{{ $completedWorkspaceCount }}</p>
                    </div>
                </a>

                <a href="{{ route('tasks.index', ['due' => 'overdue']) }}"
                    class="group flex items-center gap-3.5 rounded-2xl border p-3.5 transition {{ request('due') === 'overdue' ? 'border-rose-200 bg-rose-50/60 dark:border-rose-900/60 dark:bg-rose-950/35' : 'border-slate-200/70 bg-slate-50/60 hover:border-rose-200 hover:bg-white dark:border-slate-800 dark:bg-slate-800/40 dark:hover:border-slate-700' }}">
                    <span class="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl {{ $overdueWorkspaceCount > 0 ? 'bg-rose-100/90 text-rose-600 dark:bg-rose-950/80 dark:text-rose-400' : 'bg-amber-100/80 text-amber-600 dark:bg-amber-950/80 dark:text-amber-400' }}">
                        <x-icon name="clock" class="h-5 w-5" />
                    </span>
                    <div class="min-w-0">
                        <p class="text-[11px] font-bold uppercase tracking-wider text-slate-400 dark:text-slate-500" data-i18n="kpi_attention">Needs Attention</p>
                        <p class="text-xl font-black {{ $overdueWorkspaceCount > 0 ? 'text-rose-600 dark:text-rose-400' : 'text-slate-950 dark:text-white' }}">
                            {{ $overdueWorkspaceCount }} <span class="text-xs font-semibold text-slate-400">overdue</span>
                        </p>
                    </div>
                </a>
            </div>
        </section>

        {{-- =========================================================
            INLINE SMART AI QUICK-ADD COMPOSER
        ========================================================== --}}
        <section class="quick-add-bar relative rounded-2xl border border-indigo-200/75 bg-white p-3.5 shadow-sm sm:p-4 dark:border-slate-800 dark:bg-slate-900">
            <form id="quick-add-form" class="flex flex-col gap-3 lg:flex-row lg:items-center">
                @csrf
                <div class="relative flex-1">
                    <span class="pointer-events-none absolute left-3 top-1/2 flex h-7 w-7 -translate-y-1/2 items-center justify-center rounded-lg bg-purple-100/80 text-purple-600 dark:bg-purple-950/70 dark:text-purple-400">
                        <x-icon name="sparkles" class="h-4 w-4" />
                    </span>
                    <input
                        type="text"
                        name="title"
                        id="quick-add-title"
                        placeholder="Quick Add with Nova AI: e.g. 'Fix auth bug tomorrow high #Dev' / បន្ថែម Task រហ័ស..."
                        required
                        autocomplete="off"
                        class="h-11 w-full rounded-xl border border-slate-200/80 bg-slate-50/70 pl-12 pr-4 text-sm font-medium text-slate-900 outline-none placeholder:text-slate-400 focus:border-purple-500 focus:bg-white focus:ring-3 focus:ring-purple-100 dark:border-slate-700/80 dark:bg-slate-800/80 dark:text-white dark:focus:bg-slate-800 dark:focus:ring-purple-900/40"
                    >
                </div>

                <div class="flex flex-wrap items-center gap-2">
                    {{-- Quick Category (Enhanced automatically by wm-select) --}}
                    <div class="w-40 sm:w-44">
                        <select
                            name="category"
                            id="quick-add-category"
                            aria-label="Quick task category"
                            class="h-11 w-full rounded-xl border border-slate-200 bg-white px-3 text-xs font-semibold text-slate-700 outline-none dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300"
                        >
                            <option value="">Category</option>
                            <option value="Work">Work</option>
                            <option value="Personal">Personal</option>
                            <option value="Urgent">Urgent</option>
                            <option value="Design">Design</option>
                            <option value="Dev">Dev</option>
                            <option value="Study">Study</option>
                            <option value="Finance">Finance</option>
                        </select>
                    </div>

                    {{-- Quick Priority (Enhanced automatically by wm-select) --}}
                    <div class="w-36 sm:w-38">
                        <select
                            name="priority"
                            id="quick-add-priority"
                            aria-label="Quick task priority"
                            class="h-11 w-full rounded-xl border border-slate-200 bg-white px-3 text-xs font-semibold text-slate-700 outline-none dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300"
                        >
                            <option value="medium">Medium</option>
                            <option value="high">High</option>
                            <option value="low">Low</option>
                        </select>
                    </div>

                    {{-- Quick Date --}}
                    <input
                        type="date"
                        name="due_date"
                        id="quick-add-due-date"
                        aria-label="Quick task due date"
                        class="h-11 rounded-xl border border-slate-200/90 bg-white px-3 text-xs font-semibold text-slate-700 shadow-2xs outline-none transition hover:border-slate-300 focus:border-indigo-500 focus:ring-3 focus:ring-indigo-100 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-200 dark:focus:ring-indigo-900/40"
                    >

                    <button
                        type="submit"
                        id="quick-add-submit"
                        class="inline-flex h-11 items-center justify-center gap-1.5 rounded-xl bg-indigo-600 px-5 text-xs font-bold text-white shadow-sm shadow-indigo-600/20 transition hover:bg-indigo-700 active:scale-95"
                    >
                        <x-icon name="plus" class="h-3.5 w-3.5" />
                        <span data-i18n="add">Add</span>
                    </button>
                </div>
            </form>

            {{-- AI Natural Language Live Detection Preview --}}
            <div id="quick-add-nlp-preview" class="mt-2.5 hidden flex-wrap items-center gap-2 rounded-xl border border-purple-200/80 bg-purple-50/80 px-3.5 py-2 text-xs text-purple-900 dark:border-purple-900/50 dark:bg-purple-950/40 dark:text-purple-200">
                <span class="flex items-center gap-1 font-bold text-purple-700 dark:text-purple-300">
                    <x-icon name="sparkles" class="h-3.5 w-3.5 text-purple-600 dark:text-purple-400" />
                    <span data-i18n="ai_copilot_detected">Nova detected:</span>
                </span>
                <span id="nlp-chip-title" class="font-semibold text-slate-800 dark:text-slate-200"></span>
                <span id="nlp-chip-date" class="hidden inline-flex items-center gap-1 rounded-full bg-emerald-100 px-2.5 py-0.5 text-[11px] font-bold text-emerald-800 dark:bg-emerald-950/70 dark:text-emerald-300"></span>
                <span id="nlp-chip-priority" class="hidden inline-flex items-center gap-1 rounded-full bg-amber-100 px-2.5 py-0.5 text-[11px] font-bold text-amber-800 dark:bg-amber-950/70 dark:text-amber-300"></span>
                <span id="nlp-chip-category" class="hidden inline-flex items-center gap-1 rounded-full bg-blue-100 px-2.5 py-0.5 text-[11px] font-bold text-blue-800 dark:bg-blue-950/70 dark:text-blue-300"></span>
            </div>
        </section>

        {{-- =========================================================
            FILTER, SEARCH & SORT CONTROL BAR
        ========================================================== --}}
        <section class="rounded-2xl border border-slate-200/80 bg-white p-4 shadow-sm dark:border-slate-800 dark:bg-slate-900">
            <div class="flex flex-col gap-3.5 xl:flex-row xl:items-center xl:justify-between">
                {{-- Status Segmented Pills --}}
                <div class="flex max-w-full gap-1 overflow-x-auto rounded-xl border border-slate-200/70 bg-slate-100/75 p-1 [scrollbar-width:none] [&::-webkit-scrollbar]:hidden dark:border-slate-800 dark:bg-slate-800/80">
                    <a href="{{ route('tasks.index', request()->except('status')) }}"
                        class="inline-flex h-9 shrink-0 items-center gap-2 rounded-lg px-3.5 text-xs font-bold transition {{ !$activeStatus ? 'bg-white text-indigo-700 shadow-2xs ring-1 ring-slate-200/80 dark:bg-slate-900 dark:text-indigo-400 dark:ring-slate-700' : 'text-slate-500 hover:text-slate-900 dark:text-slate-400 dark:hover:text-white' }}">
                        <x-icon name="clipboard" class="h-3.5 w-3.5" />
                        <span data-i18n="all">All</span>
                        <span class="rounded-full bg-slate-100 px-1.5 py-0.5 text-[10px] font-extrabold text-slate-600 dark:bg-slate-800 dark:text-slate-300">{{ $tasks->count() }}</span>
                    </a>

                    <a href="{{ route('tasks.index', array_merge(request()->except('status'), ['status' => 'pending'])) }}"
                        class="inline-flex h-9 shrink-0 items-center gap-2 rounded-lg px-3.5 text-xs font-bold transition {{ $activeStatus === 'pending' ? 'bg-white text-amber-700 shadow-2xs ring-1 ring-slate-200/80 dark:bg-slate-900 dark:text-amber-400 dark:ring-slate-700' : 'text-slate-500 hover:text-slate-900 dark:text-slate-400 dark:hover:text-white' }}">
                        <span class="h-2 w-2 rounded-full bg-amber-400"></span>
                        <span data-i18n="pending">Pending</span>
                        <span data-status-pill-count="pending" class="rounded-full bg-amber-100/70 px-1.5 py-0.5 text-[10px] font-extrabold text-amber-700 dark:bg-amber-950 dark:text-amber-400">{{ $pendingTasks->count() }}</span>
                    </a>

                    <a href="{{ route('tasks.index', array_merge(request()->except('status'), ['status' => 'in_progress'])) }}"
                        class="inline-flex h-9 shrink-0 items-center gap-2 rounded-lg px-3.5 text-xs font-bold transition {{ $activeStatus === 'in_progress' ? 'bg-white text-blue-700 shadow-2xs ring-1 ring-slate-200/80 dark:bg-slate-900 dark:text-blue-400 dark:ring-slate-700' : 'text-slate-500 hover:text-slate-900 dark:text-slate-400 dark:hover:text-white' }}">
                        <span class="h-2 w-2 rounded-full bg-blue-500"></span>
                        <span data-i18n="in_progress">In Progress</span>
                        <span data-status-pill-count="in_progress" class="rounded-full bg-blue-100/70 px-1.5 py-0.5 text-[10px] font-extrabold text-blue-700 dark:bg-blue-950 dark:text-blue-400">{{ $inProgressTasks->count() }}</span>
                    </a>

                    <a href="{{ route('tasks.index', array_merge(request()->except('status'), ['status' => 'completed'])) }}"
                        class="inline-flex h-9 shrink-0 items-center gap-2 rounded-lg px-3.5 text-xs font-bold transition {{ $activeStatus === 'completed' ? 'bg-white text-emerald-700 shadow-2xs ring-1 ring-slate-200/80 dark:bg-slate-900 dark:text-emerald-400 dark:ring-slate-700' : 'text-slate-500 hover:text-slate-900 dark:text-slate-400 dark:hover:text-white' }}">
                        <span class="h-2 w-2 rounded-full bg-emerald-500"></span>
                        <span data-i18n="completed">Completed</span>
                        <span data-status-pill-count="completed" class="rounded-full bg-emerald-100/70 px-1.5 py-0.5 text-[10px] font-extrabold text-emerald-700 dark:bg-emerald-950 dark:text-emerald-400">{{ $completedTasks->count() }}</span>
                    </a>
                </div>

                {{-- Search, Priority, Category & Sort Custom Dropdowns --}}
                <form method="GET" action="{{ route('tasks.index') }}" class="flex flex-wrap items-center gap-2.5">
                    @if ($activeStatus)
                        <input type="hidden" name="status" value="{{ $activeStatus }}">
                    @endif
                    <input type="hidden" name="view" value="{{ $activeView }}" id="current-view-input">
                    @if (in_array(request('due'), ['today', 'overdue'], true))
                        <input type="hidden" name="due" value="{{ request('due') }}">
                    @endif
                    @if (request()->boolean('pinned'))
                        <input type="hidden" name="pinned" value="1">
                    @endif

                    {{-- Instant Live Search --}}
                    <div class="relative min-w-[200px] flex-1 sm:w-60 sm:flex-none">
                        <x-icon name="search" class="pointer-events-none absolute left-3.5 top-1/2 h-4 w-4 -translate-y-1/2 text-slate-400" />
                        <input
                            type="search"
                            name="q"
                            id="board-search-input"
                            value="{{ request('q') }}"
                            placeholder="Search tasks..."
                            class="h-10 w-full rounded-xl border border-slate-200/90 bg-slate-50/60 pl-9 pr-4 text-xs font-medium text-slate-800 outline-none transition placeholder:text-slate-400 hover:border-slate-300 focus:border-indigo-500 focus:bg-white focus:ring-3 focus:ring-indigo-100 dark:border-slate-700 dark:bg-slate-800 dark:text-white dark:focus:ring-indigo-900/40"
                        >
                    </div>

                    {{-- Priority Filter Dropdown --}}
                    <div class="w-38">
                        <select
                            name="priority"
                            data-submit-on-change
                            aria-label="Filter by priority"
                            class="h-10 w-full rounded-xl border border-slate-200 bg-white px-3 text-xs font-semibold text-slate-700 outline-none dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300"
                        >
                            <option value="" data-i18n="all_priority">All Priority</option>
                            <option value="high" @selected($activePriority === 'high') data-i18n="high">High</option>
                            <option value="medium" @selected($activePriority === 'medium') data-i18n="medium">Medium</option>
                            <option value="low" @selected($activePriority === 'low') data-i18n="low">Low</option>
                        </select>
                    </div>

                    {{-- Category Filter Dropdown --}}
                    <div class="w-42">
                        <select
                            name="category"
                            data-submit-on-change
                            aria-label="Filter by category"
                            class="h-10 w-full rounded-xl border border-slate-200 bg-white px-3 text-xs font-semibold text-slate-700 outline-none dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300"
                        >
                            <option value="" data-i18n="all_categories">All Categories</option>
                            @foreach ($categories as $cat)
                                <option value="{{ $cat }}" @selected($activeCategory === $cat)>{{ $cat }}</option>
                            @endforeach
                        </select>
                    </div>

                    {{-- Sort Order Dropdown --}}
                    <div class="w-44">
                        <select
                            name="sort"
                            data-submit-on-change
                            aria-label="Sort tasks"
                            class="h-10 w-full rounded-xl border border-slate-200 bg-white px-3 text-xs font-semibold text-slate-700 outline-none dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300"
                        >
                            <option value="recommended" @selected($activeSort === 'recommended') data-i18n="sort_recommended">Smart Order</option>
                            <option value="due_soon" @selected($activeSort === 'due_soon') data-i18n="sort_due_soon">Due Soonest</option>
                            <option value="priority" @selected($activeSort === 'priority') data-i18n="sort_priority_high">Highest Priority</option>
                            <option value="newest" @selected($activeSort === 'newest') data-i18n="sort_newest">Newest First</option>
                            <option value="title" @selected($activeSort === 'title') data-i18n="sort_title_az">Title (A–Z)</option>
                        </select>
                    </div>
                </form>
            </div>

            {{-- Quick Workflow Presets --}}
            <div class="mt-3.5 flex flex-wrap items-center gap-2 border-t border-slate-100 pt-3 text-xs dark:border-slate-800">
                <span class="inline-flex items-center gap-1 text-[11px] font-extrabold uppercase tracking-wider text-slate-400">
                    <x-icon name="filter" class="h-3 w-3" />
                    <span data-i18n="quick_filters">Quick Filters</span>:
                </span>

                <a href="{{ route('tasks.index', request('due') === 'today' ? request()->except('due') : array_merge(request()->all(), ['due' => 'today'])) }}"
                   class="inline-flex items-center gap-1.5 rounded-full border px-3 py-1 font-bold transition {{ request('due') === 'today' ? 'border-indigo-600 bg-indigo-600 text-white shadow-2xs' : 'border-slate-200/80 bg-slate-50 text-slate-600 hover:border-slate-300 hover:bg-slate-100 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300' }}">
                    <x-icon name="calendar" class="h-3 w-3" />
                    <span data-i18n="filter_today">Due Today</span>
                </a>

                <a href="{{ route('tasks.index', request('due') === 'overdue' ? request()->except('due') : array_merge(request()->all(), ['due' => 'overdue'])) }}"
                   class="inline-flex items-center gap-1.5 rounded-full border px-3 py-1 font-bold transition {{ request('due') === 'overdue' ? 'border-rose-600 bg-rose-600 text-white shadow-2xs' : 'border-slate-200/80 bg-slate-50 text-slate-600 hover:border-slate-300 hover:bg-slate-100 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300' }}">
                    <x-icon name="clock" class="h-3 w-3" />
                    <span data-i18n="filter_overdue">Overdue</span>
                </a>

                <a href="{{ route('tasks.index', request()->boolean('pinned') ? request()->except('pinned') : array_merge(request()->all(), ['pinned' => '1'])) }}"
                   class="inline-flex items-center gap-1.5 rounded-full border px-3 py-1 font-bold transition {{ request()->boolean('pinned') ? 'border-amber-500 bg-amber-500 text-white shadow-2xs' : 'border-slate-200/80 bg-slate-50 text-slate-600 hover:border-slate-300 hover:bg-slate-100 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300' }}">
                    <x-icon name="pin" class="h-3 w-3" />
                    <span data-i18n="filter_pinned">Pinned</span>
                </a>

                <a href="{{ route('tasks.index', request('priority') === 'high' ? request()->except('priority') : array_merge(request()->all(), ['priority' => 'high'])) }}"
                   class="inline-flex items-center gap-1.5 rounded-full border px-3 py-1 font-bold transition {{ request('priority') === 'high' ? 'border-rose-500 bg-rose-500 text-white shadow-2xs' : 'border-slate-200/80 bg-slate-50 text-slate-600 hover:border-slate-300 hover:bg-slate-100 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300' }}">
                    <span class="h-2 w-2 rounded-full {{ request('priority') === 'high' ? 'bg-white' : 'bg-rose-500' }}"></span>
                    <span data-i18n="filter_high_prio">High Priority</span>
                </a>

                @if ($hasActiveFilters)
                    <a href="{{ route('tasks.index', ['view' => $activeView]) }}"
                       class="ml-auto inline-flex items-center gap-1 rounded-lg bg-rose-50 px-2.5 py-1 text-xs font-bold text-rose-600 transition hover:bg-rose-100 dark:bg-rose-950/40 dark:text-rose-400 dark:hover:bg-rose-950/70">
                        <x-icon name="x" class="h-3 w-3" />
                        <span data-i18n="clear_all_filters">Reset filters</span>
                    </a>
                @endif
            </div>
        </section>


        {{-- =========================================================
            VIEW 1: KANBAN BOARD (INSTANT OPTIMISTIC DRAG & DROP)
        ========================================================== --}}
        <section data-view-panel="kanban" class="{{ $activeView === 'kanban' ? '' : 'hidden' }}">
            <div class="kanban-board">

                {{-- COLUMN 1: PENDING --}}
                <div class="kanban-col flex flex-col" data-status-col="pending">
                    <div class="mb-3.5 flex items-center justify-between border-b border-slate-200/70 pb-3 dark:border-slate-800">
                        <div class="flex items-center gap-2">
                            <span class="flex h-6 w-6 items-center justify-center rounded-lg bg-amber-100/80 dark:bg-amber-950/70">
                                <span class="h-2.5 w-2.5 rounded-full bg-amber-500"></span>
                            </span>
                            <h3 class="text-sm font-extrabold text-slate-900 dark:text-white" data-i18n="pending">Pending</h3>
                            <span class="col-count rounded-full bg-amber-100 px-2 py-0.5 text-xs font-extrabold text-amber-800 dark:bg-amber-950 dark:text-amber-300">
                                {{ $pendingTasks->count() }}
                            </span>
                        </div>
                        <button type="button" data-open-task-modal class="flex h-7 w-7 items-center justify-center rounded-lg text-slate-400 transition hover:bg-white hover:text-indigo-600 hover:shadow-2xs dark:hover:bg-slate-800 dark:hover:text-indigo-400" title="Add task">
                            <x-icon name="plus" class="h-4 w-4" />
                        </button>
                    </div>

                    <div class="kanban-cards flex-1 space-y-3" data-col-cards="pending">
                        @forelse ($pendingTasks as $task)
                            @include('tasks._card', ['task' => $task])
                        @empty
                            <div class="empty-drop-placeholder flex h-36 flex-col items-center justify-center rounded-2xl border border-dashed border-slate-200/90 bg-white/50 p-4 text-center text-xs text-slate-400 dark:border-slate-800 dark:bg-slate-900/40">
                                <x-icon name="inbox" class="mb-1.5 h-6 w-6 opacity-60" />
                                <span data-i18n="no_pending_tasks">No pending tasks. Drag cards here!</span>
                            </div>
                        @endforelse
                    </div>

                    <button type="button" data-open-task-modal
                        class="mt-3 flex w-full items-center justify-center gap-1.5 rounded-xl border border-dashed border-slate-200/90 py-2 text-xs font-bold text-slate-500 transition hover:border-indigo-300 hover:bg-white hover:text-indigo-600 dark:border-slate-800 dark:text-slate-400 dark:hover:border-indigo-800 dark:hover:bg-slate-800/80 dark:hover:text-indigo-400">
                        <x-icon name="plus" class="h-3.5 w-3.5" />
                        <span data-i18n="new_task">New Task</span>
                    </button>
                </div>

                {{-- COLUMN 2: IN PROGRESS --}}
                <div class="kanban-col flex flex-col" data-status-col="in_progress">
                    <div class="mb-3.5 flex items-center justify-between border-b border-slate-200/70 pb-3 dark:border-slate-800">
                        <div class="flex items-center gap-2">
                            <span class="flex h-6 w-6 items-center justify-center rounded-lg bg-blue-100/80 dark:bg-blue-950/70">
                                <span class="h-2.5 w-2.5 rounded-full bg-blue-500 animate-pulse"></span>
                            </span>
                            <h3 class="text-sm font-extrabold text-slate-900 dark:text-white" data-i18n="in_progress">In Progress</h3>
                            <span class="col-count rounded-full bg-blue-100 px-2 py-0.5 text-xs font-extrabold text-blue-800 dark:bg-blue-950 dark:text-blue-300">
                                {{ $inProgressTasks->count() }}
                            </span>
                        </div>
                        <button type="button" data-open-task-modal class="flex h-7 w-7 items-center justify-center rounded-lg text-slate-400 transition hover:bg-white hover:text-indigo-600 hover:shadow-2xs dark:hover:bg-slate-800 dark:hover:text-indigo-400" title="Add task">
                            <x-icon name="plus" class="h-4 w-4" />
                        </button>
                    </div>

                    <div class="kanban-cards flex-1 space-y-3" data-col-cards="in_progress">
                        @forelse ($inProgressTasks as $task)
                            @include('tasks._card', ['task' => $task])
                        @empty
                            <div class="empty-drop-placeholder flex h-36 flex-col items-center justify-center rounded-2xl border border-dashed border-slate-200/90 bg-white/50 p-4 text-center text-xs text-slate-400 dark:border-slate-800 dark:bg-slate-900/40">
                                <x-icon name="layers" class="mb-1.5 h-6 w-6 opacity-60" />
                                <span data-i18n="no_in_progress_tasks">No active tasks in progress.</span>
                            </div>
                        @endforelse
                    </div>

                    <button type="button" data-open-task-modal
                        class="mt-3 flex w-full items-center justify-center gap-1.5 rounded-xl border border-dashed border-slate-200/90 py-2 text-xs font-bold text-slate-500 transition hover:border-indigo-300 hover:bg-white hover:text-indigo-600 dark:border-slate-800 dark:text-slate-400 dark:hover:border-indigo-800 dark:hover:bg-slate-800/80 dark:hover:text-indigo-400">
                        <x-icon name="plus" class="h-3.5 w-3.5" />
                        <span data-i18n="new_task">New Task</span>
                    </button>
                </div>

                {{-- COLUMN 3: COMPLETED --}}
                <div class="kanban-col flex flex-col" data-status-col="completed">
                    <div class="mb-3.5 flex items-center justify-between border-b border-slate-200/70 pb-3 dark:border-slate-800">
                        <div class="flex items-center gap-2">
                            <span class="flex h-6 w-6 items-center justify-center rounded-lg bg-emerald-100/80 dark:bg-emerald-950/70">
                                <span class="h-2.5 w-2.5 rounded-full bg-emerald-500"></span>
                            </span>
                            <h3 class="text-sm font-extrabold text-slate-900 dark:text-white" data-i18n="completed">Completed</h3>
                            <span class="col-count rounded-full bg-emerald-100 px-2 py-0.5 text-xs font-extrabold text-emerald-800 dark:bg-emerald-950 dark:text-emerald-300">
                                {{ $completedTasks->count() }}
                            </span>
                        </div>
                        <span class="inline-flex h-6 w-6 items-center justify-center rounded-lg bg-emerald-50 text-emerald-600 dark:bg-emerald-950/60 dark:text-emerald-400">
                            <x-icon name="badge-check" class="h-4 w-4" />
                        </span>
                    </div>

                    <div class="kanban-cards flex-1 space-y-3" data-col-cards="completed">
                        @forelse ($completedTasks as $task)
                            @include('tasks._card', ['task' => $task])
                        @empty
                            <div class="empty-drop-placeholder flex h-36 flex-col items-center justify-center rounded-2xl border border-dashed border-slate-200/90 bg-white/50 p-4 text-center text-xs text-slate-400 dark:border-slate-800 dark:bg-slate-900/40">
                                <x-icon name="check-circle" class="mb-1.5 h-6 w-6 opacity-60" />
                                <span data-i18n="no_completed_tasks">Drop completed cards here!</span>
                            </div>
                        @endforelse
                    </div>
                </div>

            </div>
        </section>


        {{-- =========================================================
            VIEW 2: PRODUCTIVE LIST VIEW
        ========================================================== --}}
        <section data-view-panel="list" class="{{ $activeView === 'list' ? '' : 'hidden' }} rounded-2xl border border-slate-200/80 bg-white shadow-sm dark:border-slate-800 dark:bg-slate-900">
            @if ($tasks->isEmpty())
                <div class="flex min-h-[320px] flex-col items-center justify-center p-8 text-center">
                    <span class="flex h-14 w-14 items-center justify-center rounded-2xl bg-indigo-50 text-indigo-600 dark:bg-indigo-950/60 dark:text-indigo-400">
                        <x-icon name="inbox" class="h-7 w-7" />
                    </span>
                    <p class="mt-3.5 text-base font-bold text-slate-900 dark:text-white" data-i18n="no_tasks_found">No tasks found</p>
                    <p class="mt-1 text-xs text-slate-500 dark:text-slate-400">Create a new task or adjust your active filters.</p>
                </div>
            @else
                <div class="hidden grid-cols-[auto_minmax(0,1fr)_125px_125px_120px_140px_125px] items-center gap-4 border-b border-slate-100 bg-slate-50/75 px-6 py-3.5 text-[10px] font-extrabold uppercase tracking-wider text-slate-400 lg:grid dark:border-slate-800 dark:bg-slate-800/50">
                    <span></span>
                    <span data-i18n="task">Task</span>
                    <span data-i18n="status">Status</span>
                    <span data-i18n="category">Category</span>
                    <span data-i18n="priority">Priority</span>
                    <span data-i18n="due_date">Due Date</span>
                    <span class="text-right" data-i18n="actions">Actions</span>
                </div>

                <div class="divide-y divide-slate-100 dark:divide-slate-800" id="list-view-container">
                    @foreach ($tasks as $task)
                        <div class="group flex flex-col gap-3 px-5 py-4 transition hover:bg-slate-50/80 sm:px-6 lg:grid lg:grid-cols-[auto_minmax(0,1fr)_125px_125px_120px_140px_125px] lg:items-center dark:hover:bg-slate-800/40"
                             id="list-row-{{ $task->id }}"
                             data-search-text="{{ $task->title }} {{ $task->description }} {{ $task->category }} {{ $task->priority }}">
                            {{-- Checkbox & Pin --}}
                            <div class="flex items-center gap-2">
                                <button type="button" data-toggle-complete-id="{{ $task->id }}"
                                    class="list-complete-checkbox flex h-5.5 w-5.5 items-center justify-center rounded-lg border transition {{ $task->status === 'completed' ? 'border-emerald-500 bg-emerald-500 text-white shadow-xs shadow-emerald-500/25' : 'border-slate-300 bg-white hover:border-emerald-500 dark:border-slate-700 dark:bg-slate-800' }}">
                                    @if ($task->status === 'completed')
                                        <x-icon name="check" class="h-3.5 w-3.5" />
                                    @endif
                                </button>
                                <button type="button" data-toggle-pin-id="{{ $task->id }}"
                                    class="flex h-6 w-6 items-center justify-center rounded-lg text-xs transition {{ $task->is_pinned ? 'bg-amber-50 text-amber-500 dark:bg-amber-950/40' : 'text-slate-300 hover:text-amber-500 dark:text-slate-600' }}" title="Pin">
                                    <x-icon name="pin" class="h-3.5 w-3.5" />
                                </button>
                            </div>

                            {{-- Title, Description Snippet & Checklist Progress --}}
                            <div class="min-w-0">
                                <div class="flex items-center gap-2">
                                    <p class="truncate text-sm font-bold text-slate-900 dark:text-white {{ $task->status === 'completed' ? 'task-completed-text' : '' }}" id="task-title-{{ $task->id }}">
                                        <a href="{{ route('tasks.show', $task) }}" class="transition hover:text-indigo-600 dark:hover:text-indigo-400">{{ $task->title }}</a>
                                    </p>
                                </div>
                                @if ($task->subtasks_count > 0)
                                    <div class="mt-1.5 flex items-center gap-2 text-[11px] text-slate-400">
                                        <span class="rounded-md bg-slate-100 px-1.5 py-0.5 font-bold text-slate-600 dark:bg-slate-800 dark:text-slate-300">
                                            ✓ {{ $task->completed_subtasks_count }}/{{ $task->subtasks_count }}
                                        </span>
                                        <div class="h-1.5 w-20 overflow-hidden rounded-full bg-slate-100 dark:bg-slate-800">
                                            <div class="h-full rounded-full bg-emerald-500" style="width: {{ $task->subtasks_progress }}%"></div>
                                        </div>
                                    </div>
                                @elseif ($task->description && $task->description !== 'Created via Nova in WorkMind.')
                                    <p class="mt-0.5 truncate text-xs text-slate-400 dark:text-slate-500">{{ $task->description }}</p>
                                @endif
                            </div>

                            {{-- Status --}}
                            <div>
                                <span class="inline-flex items-center gap-1.5 rounded-full border px-2.5 py-0.5 text-[11px] font-bold {{ $statusColors[$task->status] ?? '' }}">
                                    <span class="h-1.5 w-1.5 rounded-full {{ $statusDots[$task->status] ?? 'bg-slate-400' }}"></span>
                                    {{ ucfirst(str_replace('_', ' ', $task->status)) }}
                                </span>
                            </div>

                            {{-- Category --}}
                            <div>
                                @if ($task->category)
                                    <span class="inline-block rounded-full border px-2.5 py-0.5 text-[11px] font-bold {{ $categoryColors[$task->category] ?? 'bg-slate-100 text-slate-700 border-slate-200' }}">
                                        {{ $task->category }}
                                    </span>
                                @else
                                    <span class="text-xs text-slate-300 dark:text-slate-600">—</span>
                                @endif
                            </div>

                            {{-- Priority --}}
                            <div>
                                <span class="inline-flex items-center gap-1.5 rounded-full border px-2.5 py-0.5 text-[11px] font-bold {{ $priorityColors[$task->priority] ?? 'bg-slate-100 text-slate-600' }}">
                                    <span class="h-1.5 w-1.5 rounded-full {{ $priorityDots[$task->priority] ?? 'bg-slate-400' }}"></span>
                                    {{ ucfirst($task->priority) }}
                                </span>
                            </div>

                            {{-- Due Date --}}
                            <div>
                                @if ($task->due_date)
                                    <span class="inline-flex items-center gap-1 text-xs font-semibold {{ $task->is_overdue ? 'font-bold text-rose-600 dark:text-rose-400' : ($task->due_date->isToday() ? 'text-indigo-600 dark:text-indigo-400' : 'text-slate-500 dark:text-slate-400') }}">
                                        <x-icon name="calendar" class="h-3.5 w-3.5" />
                                        {{ $task->due_date->isToday() ? 'Today' : ($task->due_date->isTomorrow() ? 'Tomorrow' : $task->due_date->format('M d, Y')) }}
                                        @if ($task->is_overdue)
                                            <span class="rounded bg-rose-100 px-1 text-[10px] font-extrabold text-rose-700 dark:bg-rose-950 dark:text-rose-300">!</span>
                                        @endif
                                    </span>
                                @else
                                    <span class="text-xs text-slate-300 dark:text-slate-600">—</span>
                                @endif
                            </div>

                            {{-- Actions --}}
                            <div class="flex items-center justify-end gap-1">
                                @if ($task->status !== 'completed')
                                    <button type="button" data-toggle-complete-id="{{ $task->id }}"
                                        class="inline-flex items-center gap-1 rounded-lg border border-emerald-200/80 bg-emerald-50/80 px-2 py-1 text-[11px] font-bold text-emerald-700 transition hover:bg-emerald-100 hover:text-emerald-800 dark:border-emerald-800/60 dark:bg-emerald-950/40 dark:text-emerald-300 dark:hover:bg-emerald-900/60"
                                        title="Mark as Done">
                                        <x-icon name="check" class="h-3 w-3" />
                                        <span>Done</span>
                                    </button>
                                @endif
                                <a href="{{ route('focus', ['task' => $task->id]) }}" class="rounded-lg p-1.5 text-slate-400 transition hover:bg-indigo-50 hover:text-indigo-600 dark:hover:bg-slate-800 dark:hover:text-indigo-400" title="Start Focus">
                                    <x-icon name="timer" class="h-4 w-4" />
                                </a>
                                <a href="{{ route('tasks.edit', $task) }}" data-edit-task-id="{{ $task->id }}" class="rounded-lg p-1.5 text-slate-400 transition hover:bg-blue-50 hover:text-blue-600 dark:hover:bg-slate-800" title="Edit">
                                    <x-icon name="edit" class="h-4 w-4" />
                                </a>
                                <form method="POST" action="{{ route('tasks.destroy', $task) }}" data-confirm="Delete this task?">
                                    @csrf
                                    @method('DELETE')
                                    <button type="submit" class="rounded-lg p-1.5 text-slate-400 transition hover:bg-rose-50 hover:text-rose-600 dark:hover:bg-slate-800" title="Delete">
                                        <x-icon name="trash" class="h-4 w-4" />
                                    </button>
                                </form>
                            </div>
                        </div>
                    @endforeach
                </div>
            @endif
        </section>


        {{-- =========================================================
            VIEW 3: GRID VIEW
        ========================================================== --}}
        <section data-view-panel="grid" class="{{ $activeView === 'grid' ? '' : 'hidden' }}">
            <div class="grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
                @forelse ($tasks as $task)
                    @include('tasks._card', ['task' => $task])
                @empty
                    <div class="col-span-full flex min-h-[320px] flex-col items-center justify-center rounded-2xl border border-slate-200 bg-white p-8 text-center dark:border-slate-800 dark:bg-slate-900">
                        <span class="flex h-14 w-14 items-center justify-center rounded-2xl bg-indigo-50 text-indigo-600 dark:bg-indigo-950/60 dark:text-indigo-400">
                            <x-icon name="inbox" class="h-7 w-7" />
                        </span>
                        <p class="mt-3.5 text-base font-bold text-slate-900 dark:text-white" data-i18n="no_tasks_found">No tasks found</p>
                    </div>
                @endforelse
            </div>
        </section>

    </div>
@endsection
