            {{-- =====================================================
            TOP HEADER
        ====================================================== --}}
            <header
                class="sticky top-0 z-40 border-b border-slate-200/80
                   bg-white/90 backdrop-blur-xl dark:border-slate-800 dark:bg-slate-900/90 transition-colors duration-200">

                <div
                    class="mx-auto flex h-[72px] max-w-[1600px]
                       items-center justify-between px-4 sm:px-6 lg:px-8">


                    {{-- Mobile Logo --}}
                    <a href="{{ route('dashboard') }}" class="flex items-center gap-2.5 lg:hidden">

                        <span class="workmind-logo-shell workmind-logo-shell-mobile">
                            <img src="{{ asset('images/Logo/Glossy Blue Checklist App Icon.png') }}" alt="" class="workmind-logo-image">
                        </span>

                        <span class="text-sm font-bold text-slate-950 dark:text-white">
                            WorkMind
                        </span>

                    </a>


                    {{-- Desktop breadcrumb/heading --}}
                    <div class="hidden items-center gap-2 lg:flex">

                        <span class="text-sm font-medium text-slate-400 dark:text-slate-500">
                            Workspace
                        </span>

                        <span class="text-slate-300 dark:text-slate-700">
                            /
                        </span>

                        <span class="text-sm font-semibold text-slate-700 dark:text-slate-200">
                            @if (request()->routeIs('dashboard') || request()->routeIs('home'))
                                Dashboard
                            @elseif(request()->routeIs('tasks.today'))
                                Today
                            @elseif(request()->routeIs('tasks.overdue'))
                                Overdue
                            @elseif(request()->routeIs('tasks.completed'))
                                Completed
                            @elseif(request()->routeIs('tasks.create'))
                                Create Task
                            @elseif(request()->routeIs('tasks.show'))
                                Task Details
                            @elseif(request()->routeIs('tasks.edit'))
                                Edit Task
                            @elseif(request()->routeIs('tasks.index'))
                                My Tasks
                            @elseif(request()->routeIs('calendar'))
                                Calendar
                            @elseif(request()->routeIs('priority'))
                                Priority
                            @elseif(request()->routeIs('focus'))
                                <span data-i18n="focus_mode">Focus Mode</span>
                            @elseif(request()->routeIs('projects'))
                                Projects
                            @elseif(request()->routeIs('analytics'))
                                Analytics
                            @elseif(request()->routeIs('notifications.*'))
                                <span data-i18n="notifications">Notifications</span>
                            @elseif(request()->routeIs('profile.*'))
                                My Profile
                            @elseif(request()->routeIs('all-tasks'))
                                All Tasks
                            @else
                                Tasks
                            @endif
                        </span>

                    </div>


                    {{-- Actions --}}
                    <div class="flex items-center gap-2 sm:gap-3">

                        @auth
                        {{-- Search --}}
                        <form method="GET" action="{{ route('all-tasks') }}" class="relative hidden md:block" data-global-search-form data-icon-tone="cyan">
                            <label class="relative block">
                                <x-icon name="search" class="pointer-events-none absolute left-3 top-1/2 h-4 w-4 -translate-y-1/2 text-slate-400" />
                                <input
                                    type="search"
                                    name="q"
                                    value="{{ request('q') }}"
                                    data-global-search
                            placeholder="Search tasks..."
                                    class="h-10 w-56 rounded-xl border border-slate-200 bg-white pl-9 pr-10 text-sm text-slate-700 shadow-sm outline-none transition placeholder:text-slate-400 hover:bg-slate-50 focus:border-indigo-500 focus:ring-4 focus:ring-indigo-100 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-200 dark:placeholder:text-slate-500 dark:hover:bg-slate-750 dark:focus:ring-indigo-900/40"
                                >
                                <kbd class="pointer-events-none absolute right-3 top-1/2 -translate-y-1/2 rounded-md border border-slate-200 bg-slate-50 px-1.5 py-0.5 text-[10px] font-medium text-slate-400 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-500">
                                    /
                                </kbd>
                            </label>

                            <div
                                data-search-results
                                class="absolute right-0 top-12 z-50 hidden w-96 overflow-hidden rounded-2xl border border-slate-200 bg-white shadow-2xl shadow-slate-950/10 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-200"
                            >
                                <div class="px-4 py-3 text-sm text-slate-500 dark:text-slate-400">
                                    Type to search tasks.
                                </div>
                            </div>
                        </form>

                        {{-- New Task Button (Modal Trigger) --}}
                        <button type="button" data-open-task-modal data-icon-tone="indigo"
                            class="flex h-10 items-center gap-1.5 rounded-xl bg-indigo-600 px-3.5 text-xs font-bold text-white shadow-sm shadow-indigo-500/20 transition hover:bg-indigo-700 active:scale-95"
                            title="Create New Task">
                            <x-icon name="plus" class="h-3.5 w-3.5" />
                            <span class="hidden sm:inline" data-i18n="new_task">New Task</span>
                        </button>

                        {{-- Divider --}}
                        <div class="hidden h-7 w-px bg-slate-200 dark:bg-slate-800 sm:block"></div>

                        {{-- Command Palette Trigger --}}
                        <button type="button" data-open-command-palette data-icon-tone="violet"
                            class="relative hidden sm:flex h-10 items-center gap-1.5 rounded-xl border border-slate-200 bg-white px-3 text-xs font-semibold text-slate-600 shadow-sm transition hover:border-slate-300 hover:bg-slate-50 hover:text-slate-900 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300 dark:hover:border-slate-600 dark:hover:bg-slate-700/70 dark:hover:text-white"
                            title="Command Palette (Ctrl + K)">
                            <x-icon name="command" class="h-4 w-4" />
                            <span class="hidden md:inline" data-i18n="commands">Commands</span>
                            <kbd class="rounded border border-slate-200 bg-slate-100 px-1.5 py-0.5 text-[10px] text-slate-500 font-mono dark:border-slate-700 dark:bg-slate-900 dark:text-slate-400">Ctrl K</kbd>
                        </button>
                        @endauth

                        {{-- Language Switcher --}}
                        <button type="button" data-language-toggle data-icon-tone="emerald"
                            class="relative flex h-10 items-center gap-1.5 rounded-xl border border-slate-200 bg-white px-3 text-xs font-bold text-slate-700 shadow-sm transition hover:border-slate-300 hover:bg-slate-50 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-200 dark:hover:border-slate-600 dark:hover:bg-slate-700/70"
                            title="Switch Language / ប្តូរភាសា" aria-label="Toggle language">
                            <x-icon name="globe" class="h-4 w-4" />
                            <span data-lang-text class="font-bold">EN</span>
                        </button>

                        {{-- Theme --}}
                        <button type="button" data-theme-toggle data-icon-tone="amber"
                            class="relative flex h-10 w-10 items-center justify-center rounded-xl border border-slate-200/80 bg-white text-slate-600 shadow-sm transition hover:border-slate-300 hover:bg-slate-50 hover:text-slate-900 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300 dark:hover:border-slate-600 dark:hover:bg-slate-700/70 dark:hover:text-white"
                            aria-label="Switch to dark mode" aria-pressed="false" title="Toggle Theme">
                            <svg data-theme-sun viewBox="0 0 24 24" class="h-[18px] w-[18px] transition" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="4" data-icon-fill /><path d="M12 2.5v2M12 19.5v2M4.93 4.93l1.42 1.42M17.66 17.66l1.41 1.41M2.5 12h2M19.5 12h2M4.93 19.07l1.42-1.42M17.66 6.34l1.41-1.41"/></svg>
                            <svg data-theme-moon viewBox="0 0 24 24" class="hidden h-[18px] w-[18px] transition" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M21 12.79A9 9 0 1 1 11.21 3 7 7 0 0 0 21 12.79Z" data-icon-fill /></svg>
                        </button>

                        @auth
                        {{-- Notifications --}}
                        <div class="relative" data-notifications-root>
                            <button type="button"
                                data-toggle-notifications data-icon-tone="rose"
                                class="relative flex h-10 w-10 items-center justify-center rounded-xl border border-slate-200/80 bg-white text-slate-600 shadow-sm transition hover:border-slate-300 hover:bg-slate-50 hover:text-slate-900 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300 dark:hover:border-slate-600 dark:hover:bg-slate-700/70 dark:hover:text-white"
                                aria-label="Notifications">

                                <x-icon name="bell" class="h-[18px] w-[18px]" />

                                <span data-notification-count data-reminder-count="{{ $unreadReminderTasks->count() }}" class="absolute -right-1 -top-1 {{ $headerNotificationCount === 0 ? 'hidden' : 'flex' }} h-5 min-w-5 items-center justify-center rounded-full border-2 border-white dark:border-slate-900 bg-rose-600 px-1 text-[10px] font-bold text-white">
                                    {{ $headerNotificationCount > 99 ? '99+' : $headerNotificationCount }}
                                </span>

                            </button>

                            <div data-notifications-panel class="absolute right-0 top-12 z-50 hidden w-80 overflow-hidden rounded-2xl border border-slate-200 bg-white shadow-2xl shadow-slate-950/10 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-200">
                                <div class="border-b border-slate-100 dark:border-slate-700 px-4 py-3">
                                    <div class="flex items-center justify-between gap-2">
                                        <div class="min-w-0">
                                            <p class="text-sm font-bold text-slate-950 dark:text-white">Notifications</p>
                                            <p class="mt-0.5 text-xs text-slate-400 dark:text-slate-400">Real-time task alerts and due reminders.</p>
                                        </div>
                                        <div class="flex shrink-0 items-center gap-1">
                                            <button type="button" data-send-test-task-alert class="inline-flex shrink-0 items-center gap-1 rounded-lg border border-slate-200 bg-slate-50 px-2 py-1 text-[11px] font-bold text-slate-600 hover:bg-slate-100 hover:text-slate-900 dark:border-slate-700 dark:bg-slate-900 dark:text-slate-300 dark:hover:bg-slate-700 transition" title="Send a test real-time alert">
                                                <span data-i18n="send_test_alert">Test</span>
                                            </button>
                                            <button type="button" data-mark-all-task-alerts-read class="{{ $headerNotificationCount > 0 ? 'inline-flex' : 'hidden' }} shrink-0 items-center gap-1 rounded-lg px-2 py-1 text-[11px] font-bold text-blue-600 hover:bg-blue-50 hover:text-blue-700 dark:text-blue-400 dark:hover:bg-blue-950/50 transition">
                                                <svg viewBox="0 0 24 24" class="h-3 w-3" fill="none" stroke="currentColor" stroke-width="2.5"><polyline points="20 6 9 17 4 12"/></svg>
                                                <span data-i18n="mark_all_read">Mark all read</span>
                                            </button>
                                        </div>
                                    </div>
                                </div>

                                <div class="max-h-80 overflow-y-auto" data-notification-list>
                                    @foreach ($aiTaskNotifications as $alert)
                                        @php
                                            $alertData = $alert->data;
                                            $alertEvent = $alertData['event'] ?? 'ai_task_created';
                                            $alertTone = match ($alertEvent) {
                                                'task_completed' => 'bg-emerald-50 text-emerald-600 dark:bg-emerald-950 dark:text-emerald-400',
                                                'task_reminder' => 'bg-amber-50 text-amber-600 dark:bg-amber-950 dark:text-amber-400',
                                                'test_alert' => 'bg-violet-50 text-violet-600 dark:bg-violet-950 dark:text-violet-400',
                                                'task_updated' => 'bg-indigo-50 text-indigo-600 dark:bg-indigo-950 dark:text-indigo-400',
                                                default => 'bg-blue-50 text-blue-600 dark:bg-blue-950 dark:text-blue-400',
                                            };
                                            $alertIcon = match ($alertEvent) {
                                                'task_completed', 'ai_task_created' => 'check',
                                                default => 'bell',
                                            };
                                            $alertSubtitle = match ($alertEvent) {
                                                'ai_task_created' => 'Created by Nova · '.$alert->created_at->diffForHumans(),
                                                default => ($alertData['message'] ?? 'Task alert').' · '.$alert->created_at->diffForHumans(),
                                            };
                                        @endphp
                                        <a href="{{ $alertData['task_url'] ?? route('tasks.index') }}" data-ai-task-alert-id="notif-{{ $alert->id }}" data-notification-id="{{ $alert->id }}" class="flex gap-3 border-b border-slate-100 px-4 py-3 transition hover:bg-slate-50 dark:border-slate-700 dark:hover:bg-slate-700/50 last:border-b-0 {{ $alert->read_at ? 'opacity-65' : '' }}">
                                            <span class="mt-0.5 flex h-9 w-9 shrink-0 items-center justify-center rounded-xl {{ $alertTone }}">
                                                <x-icon :name="$alertIcon" class="h-4 w-4" />
                                            </span>
                                            <span class="min-w-0 flex-1">
                                                <span class="block truncate text-sm font-bold text-slate-950 dark:text-white">{{ $alertData['title'] ?? 'New task' }}</span>
                                                <span class="mt-1 block text-xs leading-5 text-slate-500 dark:text-slate-400">{{ $alertSubtitle }}</span>
                                            </span>
                                            @if (! $alert->read_at)
                                                <span class="mt-2 h-2 w-2 shrink-0 rounded-full bg-blue-500" aria-label="Unread"></span>
                                            @endif
                                        </a>
                                    @endforeach
                                    @forelse ($notificationTasks as $task)
                                        @php
                                            $endsToday = $task->end_date->isToday();
                                            $reminderIsRead = $task->reminder_read_at && $task->reminder_read_at->gte($task->updated_at);
                                        @endphp
                                        <a href="{{ route('all-tasks', ['q' => $task->title]) }}" data-task-reminder-id="{{ $task->id }}" class="flex gap-3 border-b border-slate-100 dark:border-slate-700 px-4 py-3 transition hover:bg-slate-50 dark:hover:bg-slate-700/50 last:border-b-0 {{ $reminderIsRead ? 'opacity-65' : '' }}">
                                            <span class="mt-0.5 flex h-9 w-9 shrink-0 items-center justify-center rounded-xl {{ $endsToday ? 'bg-rose-50 text-rose-600 dark:bg-rose-950 dark:text-rose-400' : 'bg-amber-50 text-amber-600 dark:bg-amber-950 dark:text-amber-400' }}">
                                                <x-icon name="bell" class="h-4 w-4" />
                                            </span>
                                            <span class="min-w-0 flex-1">
                                                <span class="block truncate text-sm font-bold text-slate-950 dark:text-white">{{ $task->title }}</span>
                                                <span class="mt-1 block text-xs leading-5 text-slate-500 dark:text-slate-400">
                                                    {{ $endsToday ? 'End date is today' : 'End date is tomorrow' }}
                                                    - {{ $task->end_date->format('M d, Y') }}
                                                </span>
                                            </span>
                                            @unless ($reminderIsRead)
                                                <span class="mt-2 h-2 w-2 shrink-0 rounded-full bg-blue-500" aria-label="Unread"></span>
                                            @endunless
                                        </a>
                                    @empty
                                        @if ($aiTaskNotifications->isEmpty())
                                        <div class="px-4 py-8 text-center" data-notifications-empty>
                                            <span class="mx-auto flex h-11 w-11 items-center justify-center rounded-xl bg-emerald-50 text-emerald-600 dark:bg-emerald-950 dark:text-emerald-400">
                                                <x-icon name="check-circle" class="h-5 w-5" />
                                            </span>
                                            <p class="mt-3 text-sm font-bold text-slate-900 dark:text-white">No alerts</p>
                                            <p class="mt-1 text-xs text-slate-400">No tasks end today or tomorrow.</p>
                                        </div>
                                        @endif
                                    @endforelse
                                </div>

                                <div class="border-t border-slate-100 bg-slate-50/80 px-4 py-2.5 dark:border-slate-700 dark:bg-slate-900/60">
                                    <a href="{{ route('notifications.index') }}" class="flex items-center justify-between text-xs font-bold text-indigo-600 transition hover:text-indigo-700 dark:text-indigo-400 dark:hover:text-indigo-300">
                                        <span data-i18n="view_all_notifications">View all notifications</span>
                                        <x-icon name="arrow-right" class="h-3.5 w-3.5" />
                                    </a>
                                </div>
                            </div>
                        </div>
                        <a href="{{ route('profile.edit') }}" class="header-avatar" aria-label="Open your WorkMind profile" title="My Profile">
                            @if ($userAvatarData)
                                <img src="{{ $userAvatarData }}" alt="{{ $currentUser->name }}" class="h-full w-full object-cover">
                            @else
                                {{ $headerInitials ?: 'WM' }}
                            @endif
                        </a>
                        @else
                        <a href="{{ route('login') }}" class="hidden h-10 items-center justify-center rounded-xl px-3 text-xs font-bold text-slate-600 transition hover:bg-slate-100 hover:text-blue-600 sm:inline-flex dark:text-slate-300 dark:hover:bg-slate-800">
                            Sign in
                        </a>
                        <a href="{{ route('register') }}" class="inline-flex h-10 items-center justify-center rounded-xl bg-blue-600 px-3.5 text-xs font-bold text-white shadow-sm shadow-blue-500/20 transition hover:bg-blue-700">
                            Get started
                        </a>
                        @endauth
                    </div>

                </div>


                {{-- =====================================================
                MOBILE NAVIGATION
            ====================================================== --}}
                <div class="border-t border-slate-100 bg-white px-4 py-2 lg:hidden dark:border-slate-800 dark:bg-slate-900">

                    <nav
                        class="flex gap-2 overflow-x-auto pb-1
                           [scrollbar-width:none] [&::-webkit-scrollbar]:hidden">

                        @foreach ($navItems as $item)
                            <a href="{{ route($item['route']) }}" data-mobile-nav data-icon-tone="{{ $webIconTones[$item['icon']] }}" @if ($item['active']) aria-current="page" @endif
                                class="
                                inline-flex h-9 shrink-0 items-center gap-2
                                rounded-lg px-3 text-xs font-semibold transition

                                {{ $item['active'] ? 'text-white' : 'bg-slate-50 text-slate-500 hover:bg-slate-100 dark:bg-slate-800 dark:text-slate-300 dark:hover:bg-slate-700' }}
                           ">

                                <span class="mobile-nav-icon"><x-icon :name="$item['icon']" class="h-3.5 w-3.5" /></span>

                                <span data-i18n="{{ $item['key'] ?? strtolower(str_replace(' ', '_', $item['label'])) }}">{{ $item['label'] }}</span>

                                @if (($item['key'] ?? null) === 'notifications')
                                    <span data-sidebar-notification-badge class="{{ ($item['badge'] ?? 0) > 0 ? 'inline-flex' : 'hidden' }} h-4 min-w-4 items-center justify-center rounded-full bg-rose-600 px-1 text-[10px] font-bold leading-none text-white">
                                        {{ ($item['badge'] ?? 0) > 99 ? '99+' : ($item['badge'] ?? 0) }}
                                    </span>
                                @endif

                            </a>
                        @endforeach

                    </nav>

                </div>

            </header>



            {{-- =========================================================
            MAIN CONTENT
        ========================================================== --}}
