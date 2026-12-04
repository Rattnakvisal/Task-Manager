@extends('layouts.app')

@section('title', 'Notifications - WorkMind')

@section('content')
    @php
        $priorityColors = [
            'low' => 'bg-emerald-50 text-emerald-700 ring-emerald-600/15 dark:bg-emerald-950/60 dark:text-emerald-300 dark:ring-emerald-500/20',
            'medium' => 'bg-amber-50 text-amber-700 ring-amber-600/15 dark:bg-amber-950/60 dark:text-amber-300 dark:ring-amber-500/20',
            'high' => 'bg-rose-50 text-rose-700 ring-rose-600/15 dark:bg-rose-950/60 dark:text-rose-300 dark:ring-rose-500/20',
        ];

        $eventTabs = [
            [
                'label' => 'All',
                'i18n' => 'all',
                'count' => $totalNotificationsCount,
                'active' => $filters['status'] === 'all' && $filters['event'] === 'all',
                'url' => route('notifications.index', array_filter(['q' => $filters['q'], 'source' => $filters['source'] !== 'all' ? $filters['source'] : null])),
            ],
            [
                'label' => 'Unread',
                'i18n' => 'unread',
                'count' => $unreadAlertsCount,
                'active' => $filters['status'] === 'unread' && $filters['event'] === 'all',
                'url' => route('notifications.index', array_filter(['status' => 'unread', 'q' => $filters['q'], 'source' => $filters['source'] !== 'all' ? $filters['source'] : null])),
            ],
            [
                'label' => 'Due Reminders',
                'i18n' => 'notifications_tab_reminders',
                'count' => $eventCounts['task_reminder'] ?? 0,
                'active' => $filters['event'] === 'task_reminder',
                'url' => route('notifications.index', array_filter(['event' => 'task_reminder', 'q' => $filters['q'], 'source' => $filters['source'] !== 'all' ? $filters['source'] : null])),
            ],
            [
                'label' => 'Nova AI',
                'i18n' => 'notifications_tab_nova',
                'count' => $eventCounts['ai_task_created'] ?? 0,
                'active' => $filters['event'] === 'ai_task_created',
                'url' => route('notifications.index', array_filter(['event' => 'ai_task_created', 'q' => $filters['q'], 'source' => $filters['source'] !== 'all' ? $filters['source'] : null])),
            ],
            [
                'label' => 'Completed',
                'i18n' => 'completed',
                'count' => $eventCounts['task_completed'] ?? 0,
                'active' => $filters['event'] === 'task_completed',
                'url' => route('notifications.index', array_filter(['event' => 'task_completed', 'q' => $filters['q'], 'source' => $filters['source'] !== 'all' ? $filters['source'] : null])),
            ],
        ];
    @endphp

    <div class="mx-auto max-w-[1500px] space-y-6" data-notifications-page>

        {{-- =========================================================
            HERO HEADER
        ========================================================== --}}
        <section class="relative overflow-hidden rounded-3xl border border-slate-200/80 bg-white p-6 shadow-sm sm:p-8 dark:border-slate-800 dark:bg-slate-900 transition-colors duration-200">
            <div class="pointer-events-none absolute -right-20 -top-20 h-64 w-64 rounded-full bg-rose-100/70 blur-3xl dark:bg-rose-900/20"></div>
            <div class="pointer-events-none absolute right-64 top-10 h-40 w-40 rounded-full bg-indigo-100/60 blur-3xl dark:bg-indigo-900/20"></div>

            <div class="relative flex flex-col gap-6 lg:flex-row lg:items-center lg:justify-between">
                <div>
                    <div class="mb-3 flex flex-wrap items-center gap-2">
                        <span class="inline-flex items-center gap-2 rounded-full bg-rose-50 px-3 py-1.5 text-xs font-bold text-rose-700 dark:bg-rose-950/70 dark:text-rose-300">
                            <span class="h-2 w-2 rounded-full bg-rose-500 animate-pulse"></span>
                            <span data-i18n="notifications_badge">Inbox & Alerts</span>
                        </span>

                        @if ($totalUnread > 0)
                            <span class="rounded-full bg-blue-50 px-2.5 py-1 text-xs font-bold text-blue-700 dark:bg-blue-950/70 dark:text-blue-300">
                                {{ $totalUnread }} <span data-i18n="unread_label">unread</span>
                            </span>
                        @else
                            <span class="rounded-full bg-emerald-50 px-2.5 py-1 text-xs font-bold text-emerald-700 dark:bg-emerald-950/70 dark:text-emerald-300" data-i18n="all_caught_up">
                                All caught up
                            </span>
                        @endif
                    </div>

                    <h1 class="text-3xl font-extrabold tracking-tight text-slate-950 sm:text-4xl dark:text-white" data-i18n="notifications">
                        Notifications
                    </h1>

                    <p class="mt-2 max-w-2xl text-sm leading-6 text-slate-500 sm:text-base dark:text-slate-400" data-i18n="notifications_sub">
                        Track real-time task activity, Nova AI creations, and upcoming due-date reminders in one inbox.
                    </p>
                </div>

                <div class="flex flex-wrap items-center gap-2.5">
                    <form method="POST" action="{{ route('notifications.sync-reminders') }}">
                        @csrf
                        <button type="submit"
                            class="inline-flex h-11 items-center justify-center gap-2 rounded-xl border border-slate-200 bg-white px-4 text-sm font-semibold text-slate-700 shadow-sm transition hover:bg-slate-50 hover:text-slate-900 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-200 dark:hover:bg-slate-700">
                            <x-icon name="refresh-cw" class="h-4 w-4 text-amber-500" />
                            <span data-i18n="sync_reminders">Sync Reminders</span>
                        </button>
                    </form>

                    <form method="POST" action="{{ route('notifications.test') }}">
                        @csrf
                        <button type="submit"
                            class="inline-flex h-11 items-center justify-center gap-2 rounded-xl border border-slate-200 bg-white px-4 text-sm font-semibold text-slate-700 shadow-sm transition hover:bg-slate-50 hover:text-slate-900 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-200 dark:hover:bg-slate-700">
                            <x-icon name="zap" class="h-4 w-4 text-indigo-500" />
                            <span data-i18n="send_test_notification">Send Test Alert</span>
                        </button>
                    </form>

                    @if ($totalUnread > 0)
                        <form method="POST" action="{{ route('notifications.read-all') }}">
                            @csrf
                            @method('PATCH')
                            <button type="submit"
                                class="inline-flex h-11 items-center justify-center gap-2 rounded-xl bg-blue-950 px-5 text-sm font-semibold text-white shadow-lg shadow-blue-950/10 transition duration-200 hover:-translate-y-0.5 hover:bg-blue-900 dark:bg-blue-600 dark:hover:bg-blue-500">
                                <x-icon name="check" class="h-4 w-4" />
                                <span data-i18n="mark_all_read">Mark all read</span>
                            </button>
                        </form>
                    @endif

                    @if ($readAlertsCount > 0)
                        <form method="POST" action="{{ route('notifications.clear-read') }}"
                            data-confirm-title-key="swal_clear_read_title"
                            data-confirm-text-key="swal_clear_read_text"
                            data-confirm-btn-key="swal_clear_read_btn"
                            data-confirm-title="Clear read notifications?"
                            data-confirm-text="All notifications already marked as read will be removed from your history."
                            data-confirm-btn="Clear read">
                            @csrf
                            @method('DELETE')
                            <button type="submit"
                                class="inline-flex h-11 items-center justify-center gap-2 rounded-xl border border-rose-200 bg-rose-50/70 px-4 text-sm font-semibold text-rose-600 transition hover:bg-rose-100 hover:text-rose-700 dark:border-rose-900/50 dark:bg-rose-950/40 dark:text-rose-300 dark:hover:bg-rose-950/70">
                                <x-icon name="trash" class="h-4 w-4" />
                                <span data-i18n="clear_read">Clear Read</span>
                            </button>
                        </form>
                    @endif
                </div>
            </div>
        </section>

        {{-- =========================================================
            SUMMARY METRICS GRID (4 CARDS)
        ========================================================== --}}
        <div class="grid grid-cols-1 gap-5 sm:grid-cols-2 lg:grid-cols-4">
            {{-- 1. Unread Updates --}}
            <div class="relative overflow-hidden rounded-2xl border border-slate-200/80 bg-white p-5 shadow-sm transition duration-200 hover:-translate-y-0.5 hover:shadow-md dark:border-slate-800 dark:bg-slate-900">
                <div class="flex items-center justify-between">
                    <span class="text-xs font-bold uppercase tracking-wider text-slate-400 dark:text-slate-500" data-i18n="unread_updates">Unread Updates</span>
                    <span class="flex h-9 w-9 items-center justify-center rounded-xl bg-rose-50 text-rose-600 dark:bg-rose-950/60 dark:text-rose-400">
                        <x-icon name="bell" class="h-4.5 w-4.5" />
                    </span>
                </div>
                <div class="mt-4 flex items-baseline gap-2">
                    <span class="text-3xl font-extrabold text-slate-950 dark:text-white">{{ $totalUnread }}</span>
                    <span class="ml-auto inline-flex items-center rounded-full px-2 py-0.5 text-xs font-bold {{ $totalUnread > 0 ? 'bg-rose-50 text-rose-700 dark:bg-rose-950/60 dark:text-rose-300' : 'bg-emerald-50 text-emerald-700 dark:bg-emerald-950/60 dark:text-emerald-300' }}">
                        {{ $totalUnread > 0 ? 'Needs Review' : 'Clear' }}
                    </span>
                </div>
                <p class="mt-2.5 text-xs text-slate-500 dark:text-slate-400">
                    {{ $unreadAlertsCount }} alert{{ $unreadAlertsCount === 1 ? '' : 's' }} · {{ $unreadRemindersCount }} due reminder{{ $unreadRemindersCount === 1 ? '' : 's' }}
                </p>
            </div>

            {{-- 2. Due Soon Reminders --}}
            <div class="relative overflow-hidden rounded-2xl border border-slate-200/80 bg-white p-5 shadow-sm transition duration-200 hover:-translate-y-0.5 hover:shadow-md dark:border-slate-800 dark:bg-slate-900">
                <div class="flex items-center justify-between">
                    <span class="text-xs font-bold uppercase tracking-wider text-slate-400 dark:text-slate-500" data-i18n="due_reminders">Due Reminders</span>
                    <span class="flex h-9 w-9 items-center justify-center rounded-xl bg-amber-50 text-amber-600 dark:bg-amber-950/60 dark:text-amber-400">
                        <x-icon name="clock" class="h-4.5 w-4.5" />
                    </span>
                </div>
                <div class="mt-4 flex items-baseline gap-2">
                    <span class="text-3xl font-extrabold text-slate-950 dark:text-white">{{ $reminderTasks->count() }}</span>
                    <span class="text-xs font-semibold text-slate-400">due today / tomorrow</span>
                </div>
                <p class="mt-2.5 text-xs text-slate-500 dark:text-slate-400">
                    {{ $reminderTasks->filter(fn ($t) => $t->end_date?->isToday())->count() }} ending today · {{ $reminderTasks->filter(fn ($t) => $t->end_date?->isTomorrow())->count() }} tomorrow
                </p>
            </div>

            {{-- 3. Activity History --}}
            <div class="relative overflow-hidden rounded-2xl border border-slate-200/80 bg-white p-5 shadow-sm transition duration-200 hover:-translate-y-0.5 hover:shadow-md dark:border-slate-800 dark:bg-slate-900">
                <div class="flex items-center justify-between">
                    <span class="text-xs font-bold uppercase tracking-wider text-slate-400 dark:text-slate-500" data-i18n="activity_history">Activity History</span>
                    <span class="flex h-9 w-9 items-center justify-center rounded-xl bg-indigo-50 text-indigo-600 dark:bg-indigo-950/60 dark:text-indigo-400">
                        <x-icon name="layers" class="h-4.5 w-4.5" />
                    </span>
                </div>
                <div class="mt-4 flex items-baseline gap-2">
                    <span class="text-3xl font-extrabold text-slate-950 dark:text-white">{{ $totalNotificationsCount }}</span>
                    <span class="text-xs font-semibold text-slate-400">total saved</span>
                    <span class="ml-auto inline-flex items-center rounded-full bg-indigo-50 px-2 py-0.5 text-xs font-bold text-indigo-700 dark:bg-indigo-950/60 dark:text-indigo-300">
                        {{ $todayAlertsCount }} today
                    </span>
                </div>
                <p class="mt-2.5 text-xs text-slate-500 dark:text-slate-400">
                    {{ $readAlertsCount }} read · {{ $eventCounts['ai_task_created'] ?? 0 }} from Nova AI
                </p>
            </div>

            {{-- 4. Push & Channels --}}
            <div class="relative overflow-hidden rounded-2xl border border-slate-200/80 bg-white p-5 shadow-sm transition duration-200 hover:-translate-y-0.5 hover:shadow-md dark:border-slate-800 dark:bg-slate-900">
                <div class="flex items-center justify-between">
                    <span class="text-xs font-bold uppercase tracking-wider text-slate-400 dark:text-slate-500" data-i18n="push_devices">Mobile Push</span>
                    <span class="flex h-9 w-9 items-center justify-center rounded-xl bg-emerald-50 text-emerald-600 dark:bg-emerald-950/60 dark:text-emerald-400">
                        <x-icon name="check-circle" class="h-4.5 w-4.5" />
                    </span>
                </div>
                <div class="mt-4 flex items-baseline gap-2">
                    <span class="text-3xl font-extrabold text-slate-950 dark:text-white">{{ $deviceCount }}</span>
                    <span class="text-xs font-semibold text-slate-400">{{ Str::plural('device', $deviceCount) }}</span>
                    <span class="ml-auto inline-flex items-center rounded-full px-2 py-0.5 text-xs font-bold {{ $fcmConfigured ? 'bg-emerald-50 text-emerald-700 dark:bg-emerald-950/60 dark:text-emerald-300' : 'bg-slate-100 text-slate-600 dark:bg-slate-800 dark:text-slate-300' }}">
                        {{ $fcmConfigured ? 'FCM Ready' : 'Web Only' }}
                    </span>
                </div>
                <p class="mt-2.5 text-xs text-slate-500 dark:text-slate-400">
                    {{ $deviceCount > 0 ? 'Android real-time push tokens linked' : 'In-app web alerts active' }}
                </p>
            </div>
        </div>

        {{-- =========================================================
            DUE SOON REMINDERS SECTION
        ========================================================== --}}
        @if ($visibleReminders->isNotEmpty())
            <section aria-label="Due date reminders" class="overflow-hidden rounded-3xl border border-amber-200/80 bg-white shadow-sm dark:border-amber-900/50 dark:bg-slate-900">
                <div class="flex flex-wrap items-center justify-between gap-3 border-b border-amber-100 bg-amber-50/60 px-6 py-4 dark:border-amber-900/40 dark:bg-amber-950/20">
                    <div class="flex items-center gap-3">
                        <span class="flex h-10 w-10 items-center justify-center rounded-xl bg-amber-100 text-amber-700 dark:bg-amber-950 dark:text-amber-300">
                            <x-icon name="clock" class="h-5 w-5" />
                        </span>
                        <div>
                            <h2 class="text-base font-bold text-slate-950 dark:text-white" data-i18n="due_today_tomorrow">
                                Due Today & Tomorrow
                            </h2>
                            <p class="text-xs text-slate-500 dark:text-slate-400">
                                Active tasks with an end date approaching soon.
                            </p>
                        </div>
                    </div>

                    <span class="rounded-full bg-white px-3 py-1 text-xs font-bold text-amber-700 shadow-2xs ring-1 ring-amber-200 dark:bg-slate-800 dark:text-amber-300 dark:ring-amber-800">
                        {{ $visibleReminders->count() }} {{ Str::plural('reminder', $visibleReminders->count()) }}
                    </span>
                </div>

                <div class="grid gap-3 p-5 sm:grid-cols-2 lg:grid-cols-3">
                    @foreach ($visibleReminders as $task)
                        @php
                            $endsToday = $task->end_date?->isToday() ?? false;
                            $isUnread = $task->is_reminder_unread;
                        @endphp
                        <article data-reminder-page-item="{{ $task->id }}"
                            class="flex flex-col justify-between gap-3 rounded-2xl border p-4 transition {{ $isUnread ? 'border-amber-200 bg-amber-50/40 dark:border-amber-800/70 dark:bg-amber-950/15' : 'border-slate-200/80 bg-slate-50/50 opacity-85 dark:border-slate-800 dark:bg-slate-800/40' }}">
                            <div>
                                <div class="flex items-center justify-between gap-2">
                                    <span class="inline-flex items-center gap-1.5 rounded-lg px-2.5 py-1 text-[11px] font-bold {{ $endsToday ? 'bg-rose-50 text-rose-700 dark:bg-rose-950/70 dark:text-rose-300' : 'bg-amber-100/80 text-amber-800 dark:bg-amber-950/70 dark:text-amber-300' }}">
                                        <x-icon name="calendar" class="h-3 w-3" />
                                        {{ $endsToday ? 'Ends today' : 'Ends tomorrow' }} · {{ $task->end_date?->format('M d') }}
                                    </span>

                                    @if ($isUnread)
                                        <span class="inline-flex items-center gap-1 text-[11px] font-bold text-blue-600 dark:text-blue-400">
                                            <span class="h-2 w-2 rounded-full bg-blue-500"></span>
                                            Unread
                                        </span>
                                    @else
                                        <span class="text-[11px] font-semibold text-slate-400">Read</span>
                                    @endif
                                </div>

                                <h3 class="mt-3 text-sm font-bold text-slate-950 dark:text-white">
                                    <a href="{{ route('tasks.show', $task) }}" class="hover:text-blue-600 dark:hover:text-blue-400">
                                        {{ $task->title }}
                                    </a>
                                </h3>

                                <div class="mt-2 flex flex-wrap items-center gap-1.5">
                                    <span class="inline-flex items-center rounded-md px-2 py-0.5 text-[11px] font-bold ring-1 ring-inset {{ $priorityColors[$task->priority] ?? '' }}">
                                        {{ ucfirst($task->priority) }}
                                    </span>
                                    @if ($task->category)
                                        <span class="inline-flex items-center rounded-md bg-slate-100 px-2 py-0.5 text-[11px] font-semibold text-slate-600 dark:bg-slate-800 dark:text-slate-300">
                                            {{ $task->category }}
                                        </span>
                                    @endif
                                </div>
                            </div>

                            <div class="flex items-center justify-between gap-2 border-t border-slate-200/70 pt-3 dark:border-slate-700/70">
                                <a href="{{ route('tasks.show', $task) }}"
                                    class="inline-flex items-center gap-1 text-xs font-bold text-blue-600 transition hover:text-blue-700 dark:text-blue-400 dark:hover:text-blue-300">
                                    <span data-i18n="ai_task_created_view">View task</span>
                                    <x-icon name="arrow-right" class="h-3.5 w-3.5" />
                                </a>

                                @if ($isUnread)
                                    <form method="POST" action="{{ route('notifications.reminders.read', $task) }}">
                                        @csrf
                                        @method('PATCH')
                                        <button type="submit"
                                            class="inline-flex items-center gap-1 rounded-lg border border-slate-200 bg-white px-2.5 py-1 text-[11px] font-bold text-slate-700 transition hover:bg-slate-50 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-200 dark:hover:bg-slate-700">
                                            <x-icon name="check" class="h-3 w-3 text-blue-600 dark:text-blue-400" />
                                            <span data-i18n="mark_read">Mark read</span>
                                        </button>
                                    </form>
                                @endif
                            </div>
                        </article>
                    @endforeach
                </div>
            </section>
        @endif

        {{-- =========================================================
            ACTIVITY & ALERT HISTORY FEED
        ========================================================== --}}
        <section data-notifications-feed class="overflow-hidden rounded-3xl border border-slate-200/80 bg-white shadow-sm dark:border-slate-800 dark:bg-slate-900 transition-colors duration-200">
            <div class="border-b border-slate-100 px-5 py-5 sm:px-6 dark:border-slate-800">
                {{-- Quick Filter Tabs --}}
                <div class="flex flex-wrap items-center justify-between gap-4">
                    <div class="flex flex-wrap items-center gap-2">
                        @foreach ($eventTabs as $tab)
                            <a href="{{ $tab['url'] }}"
                                class="inline-flex items-center gap-2 rounded-xl px-3.5 py-2 text-xs font-bold transition {{ $tab['active'] ? 'bg-indigo-600 text-white shadow-sm shadow-indigo-500/20' : 'border border-slate-200 bg-slate-50 text-slate-600 hover:bg-slate-100 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300 dark:hover:bg-slate-700' }}">
                                <span data-i18n="{{ $tab['i18n'] }}">{{ $tab['label'] }}</span>
                                <span class="rounded-full px-1.5 py-0.5 text-[10px] {{ $tab['active'] ? 'bg-white/20 text-white' : 'bg-white text-slate-500 dark:bg-slate-900 dark:text-slate-300' }}">
                                    {{ $tab['count'] }}
                                </span>
                            </a>
                        @endforeach
                    </div>

                    <a href="{{ route('tasks.index') }}" class="inline-flex items-center gap-1.5 text-xs font-bold text-indigo-600 hover:text-indigo-700 dark:text-indigo-400">
                        <x-icon name="kanban" class="h-3.5 w-3.5" />
                        <span data-i18n="my_tasks">My Tasks</span>
                    </a>
                </div>

                {{-- Search & Detailed Filter Bar --}}
                <form method="GET" action="{{ route('notifications.index') }}" class="mt-4 grid gap-3 md:grid-cols-[minmax(0,1fr)_170px_150px_150px_auto]">
                    <div class="relative">
                        <x-icon name="search" class="pointer-events-none absolute left-3.5 top-1/2 h-4 w-4 -translate-y-1/2 text-slate-400" />
                        <input
                            type="search"
                            name="q"
                            value="{{ $filters['q'] }}"
                            placeholder="Search notifications by title, message, or category..."
                            data-i18n-placeholder="notifications_search_placeholder"
                            class="h-11 w-full rounded-xl border border-slate-200 bg-white pl-10 pr-4 text-sm text-slate-700 outline-none transition placeholder:text-slate-400 hover:border-slate-300 focus:border-indigo-500 focus:ring-4 focus:ring-indigo-100 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-200 dark:focus:ring-indigo-900/40"
                        >
                    </div>

                    <select name="event" aria-label="Filter by notification type"
                        class="h-11 w-full rounded-xl border border-slate-200 bg-white px-3 text-sm font-medium text-slate-700 outline-none transition hover:border-slate-300 focus:border-indigo-500 focus:ring-4 focus:ring-indigo-100 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-200">
                        <option value="all" @selected($filters['event'] === 'all')>All Types</option>
                        <option value="task_created" @selected($filters['event'] === 'task_created')>New Tasks</option>
                        <option value="task_updated" @selected($filters['event'] === 'task_updated')>Task Updates</option>
                        <option value="task_completed" @selected($filters['event'] === 'task_completed')>Completed</option>
                        <option value="task_reminder" @selected($filters['event'] === 'task_reminder')>Due Reminders</option>
                        <option value="ai_task_created" @selected($filters['event'] === 'ai_task_created')>Nova AI</option>
                        <option value="test_alert" @selected($filters['event'] === 'test_alert')>Test Alerts</option>
                    </select>

                    <select name="status" aria-label="Filter by read status"
                        class="h-11 w-full rounded-xl border border-slate-200 bg-white px-3 text-sm font-medium text-slate-700 outline-none transition hover:border-slate-300 focus:border-indigo-500 focus:ring-4 focus:ring-indigo-100 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-200">
                        <option value="all" @selected($filters['status'] === 'all')>All Status</option>
                        <option value="unread" @selected($filters['status'] === 'unread')>Unread</option>
                        <option value="read" @selected($filters['status'] === 'read')>Read</option>
                    </select>

                    <select name="source" aria-label="Filter by source"
                        class="h-11 w-full rounded-xl border border-slate-200 bg-white px-3 text-sm font-medium text-slate-700 outline-none transition hover:border-slate-300 focus:border-indigo-500 focus:ring-4 focus:ring-indigo-100 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-200">
                        <option value="all" @selected($filters['source'] === 'all')>All Sources</option>
                        <option value="web" @selected($filters['source'] === 'web')>Web</option>
                        <option value="mobile" @selected($filters['source'] === 'mobile')>Mobile</option>
                        <option value="nova" @selected($filters['source'] === 'nova')>Nova AI</option>
                        <option value="system" @selected($filters['source'] === 'system')>System</option>
                    </select>

                    <div class="flex items-center gap-2">
                        <button type="submit"
                            class="inline-flex h-11 flex-1 items-center justify-center gap-2 rounded-xl bg-blue-950 px-5 text-sm font-semibold text-white shadow-sm transition hover:bg-blue-900 dark:bg-blue-600 dark:hover:bg-blue-500">
                            <x-icon name="filter" class="h-4 w-4" />
                            <span>Filter</span>
                        </button>

                        @if ($hasActiveFilters)
                            <a href="{{ route('notifications.index') }}"
                                class="inline-flex h-11 items-center justify-center rounded-xl border border-slate-200 bg-white px-3.5 text-xs font-bold text-rose-600 transition hover:bg-rose-50 dark:border-slate-700 dark:bg-slate-800 dark:text-rose-400 dark:hover:bg-rose-950/30">
                                Clear
                            </a>
                        @endif
                    </div>
                </form>
            </div>

            {{-- NOTIFICATION ITEMS --}}
            @if ($notifications->isEmpty())
                <div class="flex min-h-[360px] flex-col items-center justify-center px-6 py-16 text-center">
                    <span class="mb-5 flex h-16 w-16 items-center justify-center rounded-2xl bg-indigo-50 text-indigo-600 dark:bg-indigo-950/60 dark:text-indigo-400">
                        <x-icon name="{{ $hasActiveFilters ? 'inbox' : 'bell' }}" class="h-7 w-7" />
                    </span>

                    <h2 class="text-lg font-bold text-slate-950 dark:text-white" data-i18n="{{ $hasActiveFilters ? 'no_matching_notifications' : 'no_notifications_title' }}">
                        {{ $hasActiveFilters ? 'No matching notifications' : 'No notifications yet' }}
                    </h2>

                    <p class="mt-2 max-w-md text-sm leading-6 text-slate-500 dark:text-slate-400" data-i18n="{{ $hasActiveFilters ? 'no_matching_notifications_desc' : 'no_notifications_desc' }}">
                        {{ $hasActiveFilters
                            ? 'Try adjusting your search or clearing active filters to see more updates.'
                            : 'When tasks are created, updated, completed, or approaching a due date, your notifications will appear here.' }}
                    </p>

                    <div class="mt-6 flex flex-wrap items-center justify-center gap-3">
                        @if ($hasActiveFilters)
                            <a href="{{ route('notifications.index') }}"
                                class="inline-flex h-10 items-center justify-center rounded-xl border border-slate-200 bg-white px-4 text-sm font-semibold text-slate-700 shadow-sm transition hover:bg-slate-50 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-200 dark:hover:bg-slate-700">
                                Clear Filters
                            </a>
                        @else
                            <form method="POST" action="{{ route('notifications.test') }}">
                                @csrf
                                <button type="submit"
                                    class="inline-flex h-10 items-center justify-center gap-2 rounded-xl bg-blue-950 px-4 text-sm font-semibold text-white transition hover:bg-blue-900 dark:bg-blue-600 dark:hover:bg-blue-500">
                                    <x-icon name="zap" class="h-4 w-4" />
                                    <span data-i18n="send_test_notification">Send Test Alert</span>
                                </button>
                            </form>

                            <a href="{{ route('tasks.index') }}"
                                class="inline-flex h-10 items-center justify-center rounded-xl border border-slate-200 bg-white px-4 text-sm font-semibold text-slate-700 shadow-sm transition hover:bg-slate-50 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-200 dark:hover:bg-slate-700">
                                Back to My Tasks
                            </a>
                        @endif
                    </div>
                </div>
            @else
                <div class="divide-y divide-slate-100 dark:divide-slate-800">
                    @foreach ($notifications as $item)
                        <article data-notification-page-item="{{ $item['id'] }}"
                            class="flex flex-col gap-4 px-5 py-5 transition duration-150 sm:px-6 lg:flex-row lg:items-center lg:justify-between {{ $item['read'] ? 'bg-white hover:bg-slate-50/70 dark:bg-slate-900 dark:hover:bg-slate-800/50' : 'bg-blue-50/35 hover:bg-blue-50/60 dark:bg-blue-950/15 dark:hover:bg-blue-950/25' }}">
                            <div class="flex min-w-0 items-start gap-4">
                                <span class="mt-0.5 flex h-11 w-11 shrink-0 items-center justify-center rounded-2xl {{ $item['icon_tone_class'] }}">
                                    <x-icon :name="$item['icon']" class="h-5 w-5" />
                                </span>

                                <div class="min-w-0 flex-1">
                                    <div class="flex flex-wrap items-center gap-2">
                                        @if (! $item['read'])
                                            <span class="h-2 w-2 shrink-0 rounded-full bg-blue-600" aria-label="Unread"></span>
                                        @endif

                                        @if ($item['task_url'])
                                            <a href="{{ $item['task_url'] }}" class="truncate text-sm font-bold text-slate-950 transition hover:text-blue-600 sm:text-base dark:text-white dark:hover:text-blue-400">
                                                {{ $item['title'] }}
                                            </a>
                                        @else
                                            <span class="truncate text-sm font-bold text-slate-950 sm:text-base dark:text-white">
                                                {{ $item['title'] }}
                                            </span>
                                        @endif

                                        <span class="inline-flex items-center rounded-lg px-2 py-0.5 text-[11px] font-bold ring-1 ring-inset {{ $item['badge_class'] }}">
                                            {{ $item['event_label'] }}
                                        </span>

                                        <span class="inline-flex items-center rounded-lg bg-slate-100 px-2 py-0.5 text-[11px] font-semibold text-slate-600 dark:bg-slate-800 dark:text-slate-300">
                                            {{ $item['source_label'] }}
                                        </span>
                                    </div>

                                    <p class="mt-1.5 text-sm leading-6 text-slate-600 dark:text-slate-300">
                                        {{ $item['message'] }}
                                    </p>

                                    <div class="mt-2.5 flex flex-wrap items-center gap-2.5 text-xs text-slate-400 dark:text-slate-500">
                                        <span title="{{ $item['timestamp'] }}">{{ $item['time_ago'] }}</span>

                                        @if ($item['timestamp'])
                                            <span>·</span>
                                            <span>{{ $item['timestamp'] }}</span>
                                        @endif

                                        @if ($item['priority'])
                                            <span class="inline-flex items-center rounded-md px-2 py-0.5 text-[11px] font-bold ring-1 ring-inset {{ $priorityColors[$item['priority']] ?? '' }}">
                                                {{ ucfirst($item['priority']) }}
                                            </span>
                                        @endif

                                        @if ($item['category'])
                                            <span class="inline-flex items-center rounded-md bg-slate-100 px-2 py-0.5 text-[11px] font-semibold text-slate-600 dark:bg-slate-800 dark:text-slate-300">
                                                {{ $item['category'] }}
                                            </span>
                                        @endif

                                        @if ($item['due_date'])
                                            <span class="inline-flex items-center gap-1 text-slate-500 dark:text-slate-400">
                                                <x-icon name="calendar" class="h-3.5 w-3.5" />
                                                Due {{ $item['due_date'] }}
                                            </span>
                                        @endif
                                    </div>
                                </div>
                            </div>

                            <div class="flex shrink-0 flex-wrap items-center gap-2 lg:justify-end">
                                @if ($item['task_url'])
                                    <a href="{{ $item['task_url'] }}"
                                        class="inline-flex h-9 items-center gap-1.5 rounded-xl border border-slate-200 bg-white px-3 text-xs font-bold text-slate-700 transition hover:border-blue-300 hover:bg-blue-50 hover:text-blue-700 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-200 dark:hover:border-blue-700 dark:hover:bg-blue-950/40 dark:hover:text-blue-300">
                                        <span data-i18n="ai_task_created_view">View task</span>
                                        <x-icon name="arrow-right" class="h-3.5 w-3.5" />
                                    </a>
                                @elseif ($item['task_deleted'])
                                    <span class="inline-flex h-9 items-center rounded-xl bg-slate-100 px-3 text-xs font-semibold text-slate-400 dark:bg-slate-800 dark:text-slate-500">
                                        Task deleted
                                    </span>
                                @endif

                                @if (! $item['read'])
                                    <form method="POST" action="{{ route('notifications.read', $item['id']) }}">
                                        @csrf
                                        @method('PATCH')
                                        <button type="submit"
                                            class="inline-flex h-9 items-center gap-1.5 rounded-xl border border-blue-200 bg-blue-50/70 px-3 text-xs font-bold text-blue-700 transition hover:bg-blue-100 dark:border-blue-900/60 dark:bg-blue-950/50 dark:text-blue-300 dark:hover:bg-blue-950">
                                            <x-icon name="check" class="h-3.5 w-3.5" />
                                            <span data-i18n="mark_read">Mark read</span>
                                        </button>
                                    </form>
                                @else
                                    <span class="inline-flex h-9 items-center rounded-xl bg-emerald-50/70 px-3 text-[11px] font-bold text-emerald-700 dark:bg-emerald-950/40 dark:text-emerald-300">
                                        Read
                                    </span>
                                @endif

                                <form method="POST" action="{{ route('notifications.destroy', $item['id']) }}"
                                    data-confirm-title-key="swal_delete_notification_title"
                                    data-confirm-text-key="swal_delete_notification_text"
                                    data-confirm-title="Delete this notification?"
                                    data-confirm-text="This notification will be removed from your inbox."
                                    data-confirm-btn="Delete">
                                    @csrf
                                    @method('DELETE')
                                    <button type="submit"
                                        class="inline-flex h-9 w-9 items-center justify-center rounded-xl border border-rose-100 bg-white text-rose-500 transition hover:border-rose-200 hover:bg-rose-50 hover:text-rose-600 dark:border-rose-950/60 dark:bg-slate-800 dark:text-rose-400 dark:hover:bg-rose-950/40"
                                        title="Delete notification"
                                        aria-label="Delete notification {{ $item['title'] }}">
                                        <x-icon name="trash" class="h-4 w-4" />
                                    </button>
                                </form>
                            </div>
                        </article>
                    @endforeach
                </div>

                {{-- FOOTER & PAGINATION --}}
                <div class="flex flex-col gap-3 border-t border-slate-100 bg-slate-50/60 px-5 py-4 sm:flex-row sm:items-center sm:justify-between sm:px-6 dark:border-slate-800 dark:bg-slate-900/60">
                    <p class="text-xs font-medium text-slate-500 dark:text-slate-400">
                        Showing
                        <span class="font-bold text-slate-800 dark:text-slate-200">{{ $notifications->firstItem() }}–{{ $notifications->lastItem() }}</span>
                        of
                        <span class="font-bold text-slate-800 dark:text-slate-200">{{ $notifications->total() }}</span>
                        {{ Str::plural('notification', $notifications->total()) }}
                    </p>

                    <div>
                        {{ $notifications->links() }}
                    </div>
                </div>
            @endif
        </section>
    </div>
@endsection
