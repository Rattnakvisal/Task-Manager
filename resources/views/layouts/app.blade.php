<!DOCTYPE html>
<html lang="en">

<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="csrf-token" content="{{ csrf_token() }}">

    <title>@yield('title', 'WorkMind')</title>
    <link rel="icon" type="image/png" href="{{ asset('images/Logo/Glossy Blue Checklist App Icon.png') }}">

    @vite(['resources/css/app.css', 'resources/js/app.js'])
</head>

@php
    $currentUser = auth()->user();
    $userSyncProfile = $currentUser?->profile;
    $userAvatarData = $userSyncProfile?->avatar_data;
@endphp
<body
    data-authenticated="{{ $currentUser ? 'true' : 'false' }}"
    data-synced-lang="{{ $userSyncProfile?->preferred_language ?? '' }}"
    data-synced-theme="{{ $userSyncProfile?->preferred_theme ?? '' }}"
    class="task-manager-ui min-h-screen bg-[#f6f8fc] text-slate-900 antialiased dark:bg-slate-950 dark:text-slate-100 transition-colors duration-200 {{ request()->routeIs('dashboard', 'home') ? 'dashboard-page' : '' }} {{ request()->routeIs('tasks.show') ? 'task-details-page' : '' }}">

    @php
        $headerInitials = $currentUser
            ? collect(preg_split('/\s+/', trim($currentUser->name)))
                ->filter()
                ->take(2)
                ->map(fn ($part) => mb_strtoupper(mb_substr($part, 0, 1)))
                ->implode('')
            : 'WM';

        $notificationTasks = collect();
        $aiTaskNotifications = collect();
        $unreadAiTaskNotifications = 0;
        $unreadReminderTasks = collect();

        if ($currentUser) {
            $notificationTasks = $currentUser->tasks()
                ->dueReminders()
                ->orderBy('end_date')
                ->orderByDesc('created_at')
                ->get(['id', 'title', 'end_date', 'reminder_read_at', 'updated_at']);
            $unreadReminderTasks = $notificationTasks->filter->is_reminder_unread;
            $aiTaskNotifications = $currentUser->notifications()
                ->latest()
                ->limit(10)
                ->get();
            $unreadAiTaskNotifications = (int) $currentUser->unreadNotifications()->count();
        }

        $headerNotificationCount = $unreadReminderTasks->count() + $unreadAiTaskNotifications;

        $webIconTones = [
            'layout-dashboard' => 'indigo', 'kanban' => 'cyan', 'project' => 'violet',
            'calendar' => 'rose', 'flag' => 'amber', 'timer' => 'indigo', 'analytics' => 'emerald', 'bell' => 'rose', 'user' => 'sky',
        ];
        $navItems = [
            [
                'label' => 'Dashboard',
                'key' => 'dashboard',
                'route' => 'dashboard',
                'icon' => 'layout-dashboard',
                'group' => 'Workspace',
                'active' => request()->routeIs('dashboard') || request()->routeIs('home'),
            ],
            [
                'label' => 'My Tasks',
                'key' => 'my_tasks',
                'route' => 'tasks.index',
                'icon' => 'kanban',
                'group' => 'Workspace',
                'active' => request()->routeIs('tasks.index', 'tasks.create', 'tasks.show', 'tasks.edit', 'all-tasks'),
            ],
            [
                'label' => 'Projects',
                'key' => 'projects',
                'route' => 'projects',
                'icon' => 'project',
                'group' => 'Workspace',
                'active' => request()->routeIs('projects'),
            ],
            [
                'label' => 'Calendar',
                'key' => 'calendar',
                'route' => 'calendar',
                'icon' => 'calendar',
                'group' => 'Workspace',
                'active' => request()->routeIs('calendar'),
            ],
            [
                'label' => 'Priority',
                'key' => 'priority',
                'route' => 'priority',
                'icon' => 'flag',
                'group' => 'Workspace',
                'active' => request()->routeIs('priority'),
            ],
            [
                'label' => 'Focus Mode',
                'key' => 'focus_mode',
                'route' => 'focus',
                'icon' => 'timer',
                'group' => 'Workspace',
                'active' => request()->routeIs('focus'),
            ],
            [
                'label' => 'Analytics',
                'key' => 'analytics',
                'route' => 'analytics',
                'icon' => 'analytics',
                'group' => 'Workspace',
                'active' => request()->routeIs('analytics'),
            ],
            [
                'label' => 'Notifications',
                'key' => 'notifications',
                'route' => 'notifications.index',
                'icon' => 'bell',
                'group' => 'Workspace',
                'active' => request()->routeIs('notifications.*'),
                'badge' => $headerNotificationCount,
            ],
            [
                'label' => 'My Profile',
                'key' => 'my_profile',
                'route' => 'profile.edit',
                'icon' => 'user',
                'group' => 'Account',
                'active' => request()->routeIs('profile.*'),
            ],
        ];
    @endphp

    {{-- Global application loading skeleton --}}
    <div id="page-loading-skeleton" class="page-loading-skeleton fixed inset-0 z-[100] bg-[#f6f8fc] dark:bg-slate-950" role="status" aria-live="polite" aria-label="Loading workspace">
        <span class="sr-only">Loading workspace...</span>
        <div class="min-h-screen lg:grid lg:grid-cols-[260px_minmax(0,1fr)]">
            <aside class="hidden border-r border-slate-200/80 bg-white p-5 dark:border-slate-800 dark:bg-slate-900 lg:block">
                <div class="flex items-center gap-3 border-b border-slate-100 pb-5 dark:border-slate-800">
                    <span class="skeleton-block h-10 w-10 rounded-xl"></span>
                    <div class="flex-1 space-y-2">
                        <span class="skeleton-block block h-3.5 w-28 rounded-full"></span>
                        <span class="skeleton-block block h-2.5 w-20 rounded-full"></span>
                    </div>
                </div>
                <div class="mt-8 space-y-3">
                    @for ($i = 0; $i < 6; $i++)
                        <div class="flex items-center gap-3 rounded-xl px-2 py-2">
                            <span class="skeleton-block h-8 w-8 rounded-lg"></span>
                            <span class="skeleton-block h-3 flex-1 rounded-full"></span>
                        </div>
                    @endfor
                </div>
            </aside>

            <section>
                <div class="flex h-[72px] items-center justify-between border-b border-slate-200/80 bg-white px-4 dark:border-slate-800 dark:bg-slate-900 sm:px-6 lg:px-8">
                    <div class="space-y-2">
                        <span class="skeleton-block block h-4 w-36 rounded-full"></span>
                        <span class="skeleton-block block h-2.5 w-52 max-w-[50vw] rounded-full"></span>
                    </div>
                    <div class="flex items-center gap-2">
                        <span class="skeleton-block hidden h-10 w-44 rounded-xl sm:block"></span>
                        <span class="skeleton-block h-10 w-10 rounded-xl"></span>
                        <span class="skeleton-block h-10 w-10 rounded-xl"></span>
                    </div>
                </div>

                <div class="mx-auto max-w-[1600px] space-y-6 p-4 sm:p-6 lg:p-8">
                    <div class="grid grid-cols-2 gap-3 lg:grid-cols-4">
                        @for ($i = 0; $i < 4; $i++)
                            <div class="rounded-2xl border border-slate-200/80 bg-white p-4 dark:border-slate-800 dark:bg-slate-900">
                                <div class="flex items-center justify-between">
                                    <span class="skeleton-block h-9 w-9 rounded-xl"></span>
                                    <span class="skeleton-block h-2.5 w-12 rounded-full"></span>
                                </div>
                                <span class="skeleton-block mt-5 block h-6 w-16 rounded-lg"></span>
                                <span class="skeleton-block mt-2 block h-2.5 w-24 rounded-full"></span>
                            </div>
                        @endfor
                    </div>

                    <div class="grid gap-6 xl:grid-cols-[1.5fr_1fr]">
                        <div class="rounded-2xl border border-slate-200/80 bg-white p-5 dark:border-slate-800 dark:bg-slate-900">
                            <div class="flex items-center justify-between">
                                <span class="skeleton-block h-4 w-36 rounded-full"></span>
                                <span class="skeleton-block h-8 w-20 rounded-lg"></span>
                            </div>
                            <div class="mt-6 space-y-4">
                                @for ($i = 0; $i < 5; $i++)
                                    <div class="flex items-center gap-3">
                                        <span class="skeleton-block h-9 w-9 rounded-xl"></span>
                                        <div class="flex-1 space-y-2">
                                            <span class="skeleton-block block h-3 w-3/4 rounded-full"></span>
                                            <span class="skeleton-block block h-2.5 w-1/3 rounded-full"></span>
                                        </div>
                                    </div>
                                @endfor
                            </div>
                        </div>
                        <div class="rounded-2xl border border-slate-200/80 bg-white p-5 dark:border-slate-800 dark:bg-slate-900">
                            <span class="skeleton-block block h-4 w-32 rounded-full"></span>
                            <span class="skeleton-block mx-auto mt-8 block h-36 w-36 rounded-full"></span>
                            <div class="mt-8 space-y-3">
                                <span class="skeleton-block block h-3 w-full rounded-full"></span>
                                <span class="skeleton-block block h-3 w-4/5 rounded-full"></span>
                                <span class="skeleton-block block h-3 w-2/3 rounded-full"></span>
                            </div>
                        </div>
                    </div>
                </div>
            </section>
        </div>
    </div>


    <div class="app-shell min-h-screen lg:grid lg:grid-cols-[260px_minmax(0,1fr)]" data-app-shell>

        {{-- =========================================================
        DESKTOP SIDEBAR
    ========================================================== --}}
        <aside id="app-sidebar"
            class="fixed inset-y-0 left-0 z-50 hidden w-[260px] flex-col
               border-r border-slate-200/80 bg-white lg:flex dark:border-slate-800 dark:bg-slate-900 transition-colors duration-200">

            {{-- Logo --}}
            <div class="sidebar-brand flex h-[72px] items-center justify-between border-b border-slate-100 dark:border-slate-800 px-5">

                <a href="{{ route('dashboard') }}" class="group flex items-center gap-3">

                    <span class="workmind-logo-shell">
                        <img src="{{ asset('images/Logo/Glossy Blue Checklist App Icon.png') }}" alt="" class="workmind-logo-image">
                    </span>

                    <div class="sidebar-label">
                        <p class="text-[15px] font-bold tracking-tight text-slate-950 dark:text-white">
                            WorkMind
                        </p>

                        <p class="mt-0.5 text-[10px] font-semibold uppercase tracking-[0.16em] text-slate-400 dark:text-slate-500">
                            Workspace
                        </p>
                    </div>

                </a>

                <button type="button" data-sidebar-toggle data-icon-tone="indigo" class="sidebar-toggle hidden h-8 w-8 shrink-0 items-center justify-center rounded-lg text-slate-400 transition hover:bg-slate-100 hover:text-slate-700 dark:hover:bg-slate-800 dark:hover:text-slate-200 lg:flex" aria-label="Collapse sidebar" aria-expanded="true">
                    <x-icon name="chevron-left" class="h-4 w-4" />
                </button>

            </div>


            {{-- Navigation --}}
            <div class="sidebar-navigation flex-1 overflow-y-auto px-4 py-6">

                <nav class="space-y-1.5">

                    @php
                        $lastNavGroup = null;
                    @endphp
                    @foreach ($navItems as $item)
                        @if ($lastNavGroup !== $item['group'])
                            <p class="sidebar-section-title sidebar-label {{ $lastNavGroup ? 'mt-4' : '' }}" data-i18n="{{ strtolower($item['group']) }}">{{ $item['group'] }}</p>
                            @php
                                $lastNavGroup = $item['group'];
                            @endphp
                        @endif
                        <a href="{{ route($item['route']) }}" title="{{ $item['label'] }}" data-web-nav="{{ $item['icon'] }}" data-icon-tone="{{ $webIconTones[$item['icon']] }}" @if ($item['active']) aria-current="page" @endif
                            class="group relative flex h-11 items-center gap-3 rounded-xl px-3 text-sm font-semibold transition-all duration-200">

                            {{-- Active indicator --}}
                            @if ($item['active'])
                                <span class="web-active-indicator absolute -left-4 h-6 w-1 rounded-r-full">
                                </span>
                            @endif


                            {{-- Icon --}}
                            <span class="flex h-8 w-8 shrink-0 items-center justify-center rounded-xl transition">

                                <x-icon :name="$item['icon']" class="web-nav-symbol h-[18px] w-[18px]" />

                            </span>


                            <span class="sidebar-label flex-1" data-i18n="{{ $item['key'] ?? strtolower(str_replace(' ', '_', $item['label'])) }}">
                                {{ $item['label'] }}
                            </span>

                            @if (($item['key'] ?? null) === 'notifications')
                                <span data-sidebar-notification-badge class="sidebar-label {{ ($item['badge'] ?? 0) > 0 ? 'inline-flex' : 'hidden' }} h-5 min-w-5 items-center justify-center rounded-full bg-rose-600 px-1.5 text-[10px] font-bold leading-none text-white">
                                    {{ ($item['badge'] ?? 0) > 99 ? '99+' : ($item['badge'] ?? 0) }}
                                </span>
                            @endif

                            @if ($item['active'])
                                <span class="web-active-dot sidebar-label h-1.5 w-1.5 rounded-full"></span>
                            @endif

                        </a>
                    @endforeach

                </nav>

            </div>


            {{-- Productivity Card --}}
            <div class="sidebar-productivity sidebar-extra px-4 pb-4">

                <div
                    class="relative overflow-hidden rounded-2xl
                       bg-gradient-to-br from-blue-950 via-blue-900 to-indigo-900 dark:from-slate-900 dark:via-blue-950 dark:to-slate-900 border border-transparent dark:border-slate-800
                       p-4 text-white shadow-lg shadow-blue-950/10">

                    {{-- Decoration --}}
                    <div
                        class="pointer-events-none absolute -right-10 -top-10
                           h-28 w-28 rounded-full bg-blue-400/20 blur-2xl">
                    </div>

                    <div
                        class="pointer-events-none absolute -bottom-12 -left-8
                           h-24 w-24 rounded-full bg-indigo-400/20 blur-2xl">
                    </div>


                    <div class="relative">

                        <span
                            class="mb-3 flex h-9 w-9 items-center justify-center
                               rounded-lg bg-white/10 text-blue-100 ring-1 ring-white/10">

                            <x-icon name="layers" class="h-4 w-4" />

                        </span>


                        <p class="text-sm font-bold">
                            Stay organized
                        </p>

                        <p class="mt-1.5 text-xs leading-5 text-blue-100/70">
                            Plan your work, set priorities and stay focused.
                        </p>


                        @auth
                        <button type="button" data-open-task-modal
                            class="mt-4 inline-flex items-center gap-1.5 text-xs font-bold text-white transition hover:underline">

                            <span data-i18n="create_task">Create task</span>

                            <x-icon name="arrow-right" class="h-3.5 w-3.5" />

                        </button>
                        @else
                        <a href="{{ route('register') }}"
                            class="mt-4 inline-flex items-center gap-1.5 text-xs font-bold text-white transition hover:underline">
                            <span>Create an account</span>
                            <x-icon name="arrow-right" class="h-3.5 w-3.5" />
                        </a>
                        @endauth

                    </div>

                </div>

            </div>


            {{-- Sidebar Footer --}}
            <div class="border-t border-slate-100 dark:border-slate-800 px-4 py-4">

                @auth
                <div class="flex items-center gap-2 rounded-xl px-2 py-2">
                    <a href="{{ route('profile.edit') }}" class="group flex min-w-0 flex-1 items-center gap-3 rounded-lg" title="Open My Profile">
                        <span class="sidebar-user-avatar">
                            @if ($userAvatarData)
                                <img src="{{ $userAvatarData }}" alt="{{ $currentUser->name }}" class="h-full w-full object-cover">
                            @else
                                {{ $headerInitials ?: 'WM' }}
                            @endif
                        </span>

                        <span class="sidebar-label min-w-0 flex-1">
                            <span class="block truncate text-xs font-bold text-slate-800 group-hover:text-blue-600 dark:text-slate-200 dark:group-hover:text-blue-400">
                                {{ $currentUser->name }}
                            </span>
                            <span class="block truncate text-[11px] text-slate-400 dark:text-slate-500">
                                View and edit profile
                            </span>
                        </span>
                    </a>

                    <form method="POST" action="{{ route('logout') }}" class="sidebar-extra" data-confirm-logout>
                        @csrf
                        <button type="submit" class="rounded-lg p-2 text-slate-400 transition hover:bg-slate-100 hover:text-slate-700 dark:hover:bg-slate-800 dark:hover:text-slate-200" title="Sign out" aria-label="Sign out">
                            <x-icon name="logout" class="h-4 w-4" />
                        </button>
                    </form>

                </div>
                @else
                <div class="grid gap-2 px-1 py-1 sidebar-extra">
                    <a href="{{ route('login') }}" class="flex h-9 items-center justify-center rounded-xl border border-slate-200 bg-white text-xs font-bold text-slate-700 transition hover:border-blue-300 hover:text-blue-600 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-200">
                        Sign in
                    </a>
                    <a href="{{ route('register') }}" class="flex h-9 items-center justify-center rounded-xl bg-blue-600 text-xs font-bold text-white transition hover:bg-blue-700">
                        Create account
                    </a>
                </div>
                @endauth

            </div>

        </aside>



        {{-- =========================================================
        MAIN APPLICATION AREA
    ========================================================== --}}
        <div class="min-w-0 lg:col-start-2">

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
            <main data-page-content
                class="mx-auto min-h-[calc(100vh-72px)] max-w-[1600px]
                   px-4 py-6 sm:px-6 sm:py-8 lg:px-8">

                {{-- =====================================================
                FLASH MESSAGES FOR SWEETALERT & PAGE
            ====================================================== --}}
                @if (session('success'))
                    <div id="flash-session-success" data-message="{{ session('success') }}" class="hidden"></div>
                @endif
                @if (session('error'))
                    <div id="flash-session-error" data-message="{{ session('error') }}" class="hidden"></div>
                @endif
                @if ($errors->any())
                    <div id="flash-session-errors" data-errors="{{ json_encode($errors->all()) }}" class="hidden"></div>
                @endif

                @if (session('success'))
                    <div id="success-alert"
                        class="
                        mb-6 flex items-start justify-between gap-4
                        rounded-2xl border border-emerald-200
                        bg-emerald-50/90 px-4 py-3.5
                        text-sm text-emerald-700 shadow-sm
                    ">

                        <div class="flex items-start gap-3">

                            <span
                                class="mt-0.5 flex h-8 w-8 shrink-0
                                   items-center justify-center rounded-lg
                                   bg-emerald-100 text-emerald-600">

                                <x-icon name="check-circle" class="h-4 w-4" />

                            </span>


                            <div>

                                <p class="font-semibold text-emerald-800">
                                    Success
                                </p>

                                <p class="mt-0.5 text-xs leading-5 text-emerald-700/80">
                                    {{ session('success') }}
                                </p>

                            </div>

                        </div>


                        <button type="button" data-dismiss-alert
                            class="
                            flex h-8 w-8 shrink-0 items-center justify-center
                            rounded-lg text-emerald-600
                            transition hover:bg-emerald-100
                        "
                            aria-label="Dismiss message">

                            <x-icon name="x" class="h-4 w-4" />

                        </button>

                    </div>
                @endif

                @if ($notificationTasks->isNotEmpty() && ! request()->routeIs('notifications.*'))
                    <div class="mb-6 rounded-2xl border border-amber-200 bg-amber-50 px-4 py-4 text-sm text-amber-800 shadow-sm">
                        <div class="flex items-start justify-between gap-3">
                            <div class="flex items-start gap-3">
                                <span class="flex h-9 w-9 shrink-0 items-center justify-center rounded-xl bg-white text-amber-600 shadow-sm">
                                    <x-icon name="bell" class="h-4 w-4" />
                                </span>
                                <div>
                                    <p class="font-bold">End date alert</p>
                                    <p class="mt-1 text-xs leading-5 text-amber-700/80">
                                        {{ $notificationTasks->count() }} task{{ $notificationTasks->count() === 1 ? '' : 's' }}
                                        {{ $notificationTasks->count() === 1 ? 'ends' : 'end' }} today or tomorrow.
                                        Open the notification bell for details.
                                    </p>
                                </div>
                            </div>
                            <a href="{{ route('notifications.index') }}" class="shrink-0 rounded-xl bg-white px-3 py-1.5 text-xs font-bold text-amber-700 shadow-xs transition hover:bg-amber-100">
                                <span data-i18n="notifications">Notifications</span>
                            </a>
                        </div>
                    </div>
                @endif


                {{-- =====================================================
                VALIDATION ERRORS
            ====================================================== --}}
                @if ($errors->any())

                    <div
                        class="mb-6 rounded-2xl border border-rose-200
                           bg-rose-50 px-4 py-4 text-sm text-rose-700">

                        <div class="flex items-start gap-3">

                            <span
                                class="flex h-8 w-8 shrink-0 items-center justify-center
                                   rounded-lg bg-rose-100 text-rose-600">

                                <x-icon name="x" class="h-4 w-4" />

                            </span>


                            <div>

                                <p class="font-bold text-rose-800">
                                    Please check the following
                                </p>

                                <ul class="mt-2 list-disc space-y-1 pl-4 text-xs">

                                    @foreach ($errors->all() as $error)
                                        <li>
                                            {{ $error }}
                                        </li>
                                    @endforeach

                                </ul>

                            </div>

                        </div>

                    </div>

                @endif


                {{-- Blade Component Content --}}
                {{ $slot ?? '' }}


                {{-- Blade View Content --}}
                @yield('content')

            </main>

        </div>

    </div>


    @auth
    {{-- =============================================================
        CREATE TASK MODAL (AVAILABLE GLOBALLY ON ALL PAGES)
    ============================================================== --}}
    <div
        id="task-modal"
        class="fixed inset-0 z-50 hidden items-center justify-center overflow-y-auto bg-slate-950/50 px-4 py-6 backdrop-blur-sm"
        role="dialog"
        aria-modal="true"
        aria-labelledby="task-modal-title"
    >
        <div class="my-auto w-full max-w-xl overflow-hidden rounded-2xl border border-slate-200 bg-white shadow-2xl shadow-slate-950/20 dark:border-slate-800 dark:bg-slate-900">
            <div class="flex items-start justify-between gap-4 border-b border-slate-100 px-6 py-5 dark:border-slate-800">
                <div class="flex items-start gap-3">
                    <span class="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl bg-blue-50 text-blue-600 dark:bg-blue-950/50 dark:text-blue-400">
                        <x-icon name="plus" class="h-5 w-5" />
                    </span>
                    <div>
                        <h2 id="task-modal-title" class="text-lg font-bold text-slate-950 sm:text-xl dark:text-white" data-i18n="create_task">
                            Create New Task
                        </h2>
                        <p class="mt-1 text-sm leading-5 text-slate-500 dark:text-slate-400" data-i18n="create_task_sub">
                            Add a new task with checklist, priority, and deadline.
                        </p>
                    </div>
                </div>

                <button
                    type="button"
                    data-close-task-modal
                    class="flex h-9 w-9 shrink-0 items-center justify-center rounded-lg text-slate-400 transition hover:bg-slate-100 hover:text-slate-700 dark:hover:bg-slate-800 dark:hover:text-slate-200"
                    aria-label="Close"
                >
                    <x-icon name="x" class="h-5 w-5" />
                </button>
            </div>

            <form method="POST" action="{{ route('tasks.store') }}" data-task-form novalidate autocomplete="off">
                @csrf

                <div class="max-h-[75vh] space-y-5 overflow-y-auto px-6 py-6">
                    <div>
                        <div class="mb-2 flex items-center justify-between">
                            <label for="create_title" class="flex items-center gap-2 text-sm font-semibold text-slate-700 dark:text-slate-300">
                                <span class="flex h-6 w-6 items-center justify-center rounded-md bg-blue-50 text-blue-600 dark:bg-blue-950/50 dark:text-blue-400">
                                    <x-icon name="clipboard" class="h-3.5 w-3.5" />
                                </span>
                                <span data-i18n="task_title_or_topic">Task title or topic</span>
                                <span class="text-rose-500">*</span>
                            </label>
                            <button
                                type="button"
                                id="create-ai-suggest-btn"
                                class="inline-flex items-center gap-1.5 rounded-lg border border-purple-200/90 bg-purple-50/90 px-2.5 py-1 text-[11px] font-semibold text-purple-700 shadow-2xs transition hover:bg-purple-100 hover:border-purple-300 dark:border-purple-800 dark:bg-purple-950/40 dark:text-purple-300"
                                title="Auto-detect category & priority"
                            >
                                <x-icon name="sparkles" class="h-3 w-3 text-purple-600 dark:text-purple-400" />
                                <span data-i18n="ai_suggest">✨ AI Suggest</span>
                            </button>
                        </div>
                        <input
                            id="create_title"
                            type="text"
                            name="title"
                            placeholder="e.g. Learn Laravel, prepare a presentation, build a portfolio"
                            data-i18n-placeholder="task_topic_hint"
                            autocomplete="off"
                            required
                            class="h-12 w-full rounded-xl border border-slate-200 bg-white px-4 text-sm font-medium text-slate-900 outline-none transition-all duration-200 placeholder:text-slate-400 hover:border-slate-300 focus:border-blue-500 focus:ring-4 focus:ring-blue-100 dark:border-slate-700 dark:bg-slate-800 dark:text-white dark:focus:ring-blue-900/40"
                        >
                    </div>

                    <div>
                        <div class="mb-2 flex items-center justify-between">
                            <label for="create_description" class="flex items-center gap-2 text-sm font-semibold text-slate-700 dark:text-slate-300">
                                <span class="flex h-6 w-6 items-center justify-center rounded-md bg-violet-50 text-violet-600 dark:bg-violet-950/50 dark:text-violet-400">
                                    <x-icon name="list" class="h-3.5 w-3.5" />
                                </span>
                                <span data-i18n="description">Description</span>
                            </label>
                            <span class="text-[11px] font-medium text-slate-400" data-i18n="optional">Optional</span>
                        </div>
                        <textarea
                            id="create_description"
                            name="description"
                            rows="3"
                            placeholder="Add notes, details, or useful information..."
                            autocomplete="off"
                            class="min-h-[90px] w-full resize-none rounded-xl border border-slate-200 bg-white px-4 py-3 text-sm leading-6 text-slate-900 outline-none transition-all duration-200 placeholder:text-slate-400 hover:border-slate-300 focus:border-blue-500 focus:ring-4 focus:ring-blue-100 dark:border-slate-700 dark:bg-slate-800 dark:text-white dark:focus:ring-blue-900/40"
                        ></textarea>
                    </div>

                    <div class="grid gap-4 sm:grid-cols-2">
                        <div>
                            <label for="create_category" class="mb-2 flex items-center gap-2 text-sm font-semibold text-slate-700 dark:text-slate-300">
                                <span class="flex h-6 w-6 items-center justify-center rounded-md bg-indigo-50 text-indigo-600 dark:bg-indigo-950/50 dark:text-indigo-400">
                                    <x-icon name="layers" class="h-3.5 w-3.5" />
                                </span>
                                <span data-i18n="category">Category</span>
                            </label>
                            <select
                                id="create_category"
                                name="category"
                                class="h-12 w-full rounded-xl border border-slate-200 bg-white px-4 text-sm font-medium text-slate-800 outline-none transition-all duration-200 hover:border-slate-300 focus:border-blue-500 focus:ring-4 focus:ring-blue-100 dark:border-slate-700 dark:bg-slate-800 dark:text-white dark:focus:ring-blue-900/40"
                            >
                                <option value="" data-i18n="no_category">-- None --</option>
                                <option value="Work">💼 Work (ការងារ)</option>
                                <option value="Personal">🏠 Personal (ផ្ទាល់ខ្លួន)</option>
                                <option value="Urgent">⚡ Urgent (បន្ទាន់)</option>
                                <option value="Design">🎨 Design (រចនា)</option>
                                <option value="Dev">💻 Dev (អភិវឌ្ឍន៍)</option>
                                <option value="Study">📚 Study (ការសិក្សា)</option>
                                <option value="Finance">💵 Finance (ហិរញ្ញវត្ថុ)</option>
                            </select>
                        </div>

                        <div>
                            <label for="create_priority" class="mb-2 flex items-center gap-2 text-sm font-semibold text-slate-700 dark:text-slate-300">
                                <span class="flex h-6 w-6 items-center justify-center rounded-md bg-amber-50 text-amber-600 dark:bg-amber-950/50 dark:text-amber-400">
                                    <x-icon name="flag" class="h-3.5 w-3.5" />
                                </span>
                                <span data-i18n="priority">Priority</span>
                            </label>
                            <select
                                id="create_priority"
                                name="priority"
                                class="h-12 w-full rounded-xl border border-slate-200 bg-white px-4 text-sm font-medium text-slate-800 outline-none transition-all duration-200 hover:border-slate-300 focus:border-blue-500 focus:ring-4 focus:ring-blue-100 dark:border-slate-700 dark:bg-slate-800 dark:text-white dark:focus:ring-blue-900/40"
                            >
                                <option value="low" data-i18n="low">🟢 Low (ទាប)</option>
                                <option value="medium" selected data-i18n="medium">🟡 Medium (មធ្យម)</option>
                                <option value="high" data-i18n="high">🔴 High (ខ្ពស់)</option>
                            </select>
                        </div>
                    </div>

                    <div class="grid gap-4 sm:grid-cols-3">
                        <div>
                            <label for="create_status" class="mb-2 flex items-center gap-2 text-sm font-semibold text-slate-700 dark:text-slate-300">
                                <span class="flex h-6 w-6 items-center justify-center rounded-md bg-blue-50 text-blue-600 dark:bg-blue-950/50 dark:text-blue-400">
                                    <x-icon name="check-circle" class="h-3.5 w-3.5" />
                                </span>
                                <span data-i18n="status">Status</span>
                            </label>
                            <select
                                id="create_status"
                                name="status"
                                class="h-12 w-full rounded-xl border border-slate-200 bg-white px-4 text-sm font-medium text-slate-800 outline-none transition-all duration-200 hover:border-slate-300 focus:border-blue-500 focus:ring-4 focus:ring-blue-100 dark:border-slate-700 dark:bg-slate-800 dark:text-white dark:focus:ring-blue-900/40"
                            >
                                <option value="pending" selected data-i18n="pending">Pending (មិនទាន់ធ្វើ)</option>
                                <option value="in_progress" data-i18n="in_progress">In Progress (កំពុងដំណើរការ)</option>
                                <option value="completed" data-i18n="completed">Completed (បានបញ្ចប់)</option>
                            </select>
                        </div>

                        <div>
                            <div class="mb-2 flex items-center justify-between">
                                <label for="create_due_date" class="flex items-center gap-2 text-sm font-semibold text-slate-700 dark:text-slate-300">
                                    <span class="flex h-6 w-6 items-center justify-center rounded-md bg-emerald-50 text-emerald-600 dark:bg-emerald-950/50 dark:text-emerald-400">
                                        <x-icon name="calendar" class="h-3.5 w-3.5" />
                                    </span>
                                    <span data-i18n="due_date">Due Date</span>
                                </label>
                                <span class="text-[11px] font-medium text-slate-400" data-i18n="optional">Optional</span>
                            </div>
                            <input
                                id="create_due_date"
                                type="date"
                                name="due_date"
                                class="h-12 w-full rounded-xl border border-slate-200 bg-white px-4 text-sm font-medium text-slate-800 outline-none transition-all duration-200 hover:border-slate-300 focus:border-blue-500 focus:ring-4 focus:ring-blue-100 dark:border-slate-700 dark:bg-slate-800 dark:text-white dark:focus:ring-blue-900/40"
                            >
                        </div>

                        <div>
                            <div class="mb-2 flex items-center justify-between">
                                <label for="create_end_date" class="flex items-center gap-2 text-sm font-semibold text-slate-700 dark:text-slate-300">
                                    <span class="flex h-6 w-6 items-center justify-center rounded-md bg-amber-50 text-amber-600 dark:bg-amber-950/50 dark:text-amber-400">
                                        <x-icon name="calendar" class="h-3.5 w-3.5" />
                                    </span>
                                    <span data-i18n="end_date">End Date</span>
                                </label>
                                <span class="text-[11px] font-medium text-slate-400" data-i18n="optional">Optional</span>
                            </div>
                            <input
                                id="create_end_date"
                                type="date"
                                name="end_date"
                                class="h-12 w-full rounded-xl border border-slate-200 bg-white px-4 text-sm font-medium text-slate-800 outline-none transition-all duration-200 hover:border-slate-300 focus:border-blue-500 focus:ring-4 focus:ring-blue-100 dark:border-slate-700 dark:bg-slate-800 dark:text-white dark:focus:ring-blue-900/40"
                            >
                        </div>
                    </div>

                    {{-- Checklist / Subtasks --}}
                    <div class="rounded-xl border border-slate-200/80 bg-slate-50/70 p-4 dark:border-slate-700 dark:bg-slate-800/50">
                        <div class="mb-2 flex items-center justify-between">
                            <label class="flex items-center gap-2 text-sm font-bold text-slate-800 dark:text-slate-200">
                                <span class="flex h-6 w-6 items-center justify-center rounded-md bg-emerald-50 text-emerald-600 dark:bg-emerald-950/50 dark:text-emerald-400">
                                    <x-icon name="check" class="h-3.5 w-3.5" />
                                </span>
                                <span data-i18n="checklist">Checklist / Subtasks (កិច្ចការរង)</span>
                            </label>
                            <button
                                type="button"
                                id="create-ai-breakdown-btn"
                                class="ai-btn-magic inline-flex items-center gap-1.5 rounded-lg px-2.5 py-1 text-[11px] font-semibold text-white shadow-xs"
                                title="Generate structured subtasks with AI"
                            >
                                <x-icon name="sparkles" class="h-3 w-3" />
                                <span data-i18n="ai_magic_breakdown">✨ AI Magic Breakdown</span>
                            </button>
                        </div>

                        <div class="mb-3 grid gap-2 sm:grid-cols-[180px_minmax(0,1fr)] sm:items-end">
                            <div>
                                <label for="create_breakdown_type" class="mb-1.5 block text-[11px] font-bold uppercase tracking-wide text-slate-500 dark:text-slate-400" data-i18n="ai_plan_type">Plan type</label>
                                <select id="create_breakdown_type" class="h-10 w-full rounded-lg border border-slate-200 bg-white px-3 text-xs font-semibold text-slate-700 outline-none transition focus:border-purple-500 focus:ring-2 focus:ring-purple-100 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-200 dark:focus:ring-purple-900/40">
                                    <option value="auto">✨ Auto choose</option>
                                    <option value="task">✅ Action task</option>
                                    <option value="learning">📚 Learning roadmap</option>
                                    <option value="project">🚀 Project plan</option>
                                    <option value="personal">🌱 Personal goal</option>
                                </select>
                            </div>
                            <p class="text-[11px] leading-5 text-slate-500 dark:text-slate-400">Nova adapts the steps to the title or topic you entered above.</p>
                        </div>

                        <div id="create-ai-breakdown-insight" class="mb-3 hidden rounded-xl border border-purple-200/80 bg-purple-50/70 p-3 dark:border-purple-900/60 dark:bg-purple-950/25" aria-live="polite"></div>

                        <div id="create-subtask-list" class="space-y-2 mb-3">
                            {{-- Dynamically inserted items --}}
                        </div>

                        <div class="flex gap-2">
                            <input
                                type="text"
                                id="create-new-subtask-input"
                                placeholder="Add a checklist item / បន្ថែមកិច្ចការរង..."
                                class="h-10 flex-1 rounded-lg border border-slate-200 bg-white px-3 text-xs text-slate-800 outline-none placeholder:text-slate-400 focus:border-blue-500 dark:border-slate-700 dark:bg-slate-800 dark:text-white"
                            >
                            <button
                                type="button"
                                id="create-add-subtask-btn"
                                class="inline-flex h-10 items-center justify-center gap-1 rounded-lg bg-blue-600 px-3 text-xs font-bold text-white transition hover:bg-blue-700"
                            >
                                <x-icon name="plus" class="h-3.5 w-3.5" />
                                <span data-i18n="add">Add</span>
                            </button>
                        </div>
                        <input type="hidden" name="subtasks" id="create-subtasks-payload" value="[]">
                    </div>

                    {{-- Pin to Top --}}
                    <label class="flex cursor-pointer items-center gap-3 rounded-xl border border-slate-200 bg-white p-3.5 transition hover:bg-slate-50 dark:border-slate-700 dark:bg-slate-800 dark:hover:bg-slate-800/80">
                        <input type="checkbox" name="is_pinned" value="1" class="h-4 w-4 rounded border-slate-300 text-blue-600 focus:ring-blue-500">
                        <div class="flex items-center gap-2">
                            <x-icon name="pin" class="h-4 w-4 text-amber-500" />
                            <span class="text-sm font-semibold text-slate-800 dark:text-slate-200" data-i18n="pin_to_top">Pin to top of list (📌 ខ្ទាស់នៅខាងលើបង្អស់)</span>
                        </div>
                    </label>
                </div>

                <div class="flex flex-col-reverse gap-3 border-t border-slate-100 bg-slate-50/60 px-6 py-4 sm:flex-row sm:justify-end dark:border-slate-800 dark:bg-slate-900/60">
                    <button
                        type="button"
                        data-close-task-modal
                        class="inline-flex h-11 items-center justify-center rounded-xl border border-slate-200 bg-white px-5 text-sm font-semibold text-slate-600 shadow-sm transition hover:bg-slate-50 hover:text-slate-900 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300 dark:hover:bg-slate-700"
                        data-i18n="cancel"
                    >
                        Cancel
                    </button>
                    <button
                        type="submit"
                        class="inline-flex h-11 items-center justify-center gap-2 rounded-xl bg-blue-600 px-5 text-sm font-semibold text-white shadow-md shadow-blue-600/20 transition hover:bg-blue-700 active:scale-95 dark:bg-blue-600 dark:hover:bg-blue-500"
                    >
                        <x-icon name="plus" class="h-4 w-4" />
                        <span data-i18n="create_task">Create Task</span>
                    </button>
                </div>
            </form>
        </div>
    </div>


    {{-- =============================================================
        EDIT TASK MODAL
    ============================================================== --}}
    <div
        id="edit-task-modal"
        class="fixed inset-0 z-50 hidden items-center justify-center overflow-y-auto bg-slate-950/50 px-4 py-6 backdrop-blur-sm"
        role="dialog"
        aria-modal="true"
        aria-labelledby="edit-task-modal-title"
    >
        <div class="my-auto w-full max-w-xl overflow-hidden rounded-2xl border border-slate-200 bg-white shadow-2xl shadow-slate-950/20 dark:border-slate-800 dark:bg-slate-900">
            <div class="flex items-start justify-between gap-4 border-b border-slate-100 px-6 py-5 dark:border-slate-800">
                <div class="flex items-start gap-3">
                    <span class="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl bg-blue-50 text-blue-600 dark:bg-blue-950/50 dark:text-blue-400">
                        <x-icon name="edit" class="h-5 w-5" />
                    </span>
                    <div>
                        <h2 id="edit-task-modal-title" class="text-lg font-bold text-slate-950 sm:text-xl dark:text-white" data-i18n="edit_task">
                            Edit Task
                        </h2>
                        <p class="mt-1 text-sm leading-5 text-slate-500 dark:text-slate-400" data-i18n="edit_task_sub">
                            Update task details, checklist, priority, and status.
                        </p>
                    </div>
                </div>

                <button
                    type="button"
                    data-close-edit-modal
                    class="flex h-9 w-9 shrink-0 items-center justify-center rounded-lg text-slate-400 transition hover:bg-slate-100 hover:text-slate-700 dark:hover:bg-slate-800 dark:hover:text-slate-200"
                    aria-label="Close"
                >
                    <x-icon name="x" class="h-5 w-5" />
                </button>
            </div>

            <form method="POST" action="" data-edit-task-form novalidate autocomplete="off">
                @csrf
                @method('PUT')

                <div class="max-h-[75vh] space-y-5 overflow-y-auto px-6 py-6">
                    <div>
                        <div class="mb-2 flex items-center justify-between">
                            <label for="edit_title" class="flex items-center gap-2 text-sm font-semibold text-slate-700 dark:text-slate-300">
                                <span class="flex h-6 w-6 items-center justify-center rounded-md bg-blue-50 text-blue-600 dark:bg-blue-950/50 dark:text-blue-400">
                                    <x-icon name="clipboard" class="h-3.5 w-3.5" />
                                </span>
                                <span data-i18n="task_title_or_topic">Task title or topic</span>
                                <span class="text-rose-500">*</span>
                            </label>
                            <button
                                type="button"
                                id="edit-ai-suggest-btn"
                                class="inline-flex items-center gap-1.5 rounded-lg border border-purple-200/90 bg-purple-50/90 px-2.5 py-1 text-[11px] font-semibold text-purple-700 shadow-2xs transition hover:bg-purple-100 hover:border-purple-300 dark:border-purple-800 dark:bg-purple-950/40 dark:text-purple-300"
                                title="Auto-detect category & priority"
                            >
                                <x-icon name="sparkles" class="h-3 w-3 text-purple-600 dark:text-purple-400" />
                                <span data-i18n="ai_suggest">✨ AI Suggest</span>
                            </button>
                        </div>
                        <input
                            id="edit_title"
                            type="text"
                            name="title"
                            placeholder="e.g. Learn Laravel, prepare a presentation, build a portfolio"
                            data-i18n-placeholder="task_topic_hint"
                            autocomplete="off"
                            required
                            class="h-12 w-full rounded-xl border border-slate-200 bg-white px-4 text-sm font-medium text-slate-900 outline-none transition-all duration-200 placeholder:text-slate-400 hover:border-slate-300 focus:border-blue-500 focus:ring-4 focus:ring-blue-100 dark:border-slate-700 dark:bg-slate-800 dark:text-white dark:focus:ring-blue-900/40"
                        >
                    </div>

                    <div>
                        <div class="mb-2 flex items-center justify-between">
                            <label for="edit_description" class="flex items-center gap-2 text-sm font-semibold text-slate-700 dark:text-slate-300">
                                <span class="flex h-6 w-6 items-center justify-center rounded-md bg-violet-50 text-violet-600 dark:bg-violet-950/50 dark:text-violet-400">
                                    <x-icon name="list" class="h-3.5 w-3.5" />
                                </span>
                                <span data-i18n="description">Description</span>
                            </label>
                            <span class="text-[11px] font-medium text-slate-400" data-i18n="optional">Optional</span>
                        </div>
                        <textarea
                            id="edit_description"
                            name="description"
                            rows="3"
                            placeholder="Add notes, details, or useful information..."
                            autocomplete="off"
                            class="min-h-[90px] w-full resize-none rounded-xl border border-slate-200 bg-white px-4 py-3 text-sm leading-6 text-slate-900 outline-none transition-all duration-200 placeholder:text-slate-400 hover:border-slate-300 focus:border-blue-500 focus:ring-4 focus:ring-blue-100 dark:border-slate-700 dark:bg-slate-800 dark:text-white dark:focus:ring-blue-900/40"
                        ></textarea>
                    </div>

                    <div class="grid gap-4 sm:grid-cols-2">
                        <div>
                            <label for="edit_category" class="mb-2 flex items-center gap-2 text-sm font-semibold text-slate-700 dark:text-slate-300">
                                <span class="flex h-6 w-6 items-center justify-center rounded-md bg-indigo-50 text-indigo-600 dark:bg-indigo-950/50 dark:text-indigo-400">
                                    <x-icon name="layers" class="h-3.5 w-3.5" />
                                </span>
                                <span data-i18n="category">Category</span>
                            </label>
                            <select
                                id="edit_category"
                                name="category"
                                class="h-12 w-full rounded-xl border border-slate-200 bg-white px-4 text-sm font-medium text-slate-800 outline-none transition-all duration-200 hover:border-slate-300 focus:border-blue-500 focus:ring-4 focus:ring-blue-100 dark:border-slate-700 dark:bg-slate-800 dark:text-white dark:focus:ring-blue-900/40"
                            >
                                <option value="" data-i18n="no_category">-- None --</option>
                                <option value="Work">💼 Work (ការងារ)</option>
                                <option value="Personal">🏠 Personal (ផ្ទាល់ខ្លួន)</option>
                                <option value="Urgent">⚡ Urgent (បន្ទាន់)</option>
                                <option value="Design">🎨 Design (រចនា)</option>
                                <option value="Dev">💻 Dev (អភិវឌ្ឍន៍)</option>
                                <option value="Study">📚 Study (ការសិក្សា)</option>
                                <option value="Finance">💵 Finance (ហិរញ្ញវត្ថុ)</option>
                            </select>
                        </div>

                        <div>
                            <label for="edit_priority" class="mb-2 flex items-center gap-2 text-sm font-semibold text-slate-700 dark:text-slate-300">
                                <span class="flex h-6 w-6 items-center justify-center rounded-md bg-amber-50 text-amber-600 dark:bg-amber-950/50 dark:text-amber-400">
                                    <x-icon name="flag" class="h-3.5 w-3.5" />
                                </span>
                                <span data-i18n="priority">Priority</span>
                            </label>
                            <select
                                id="edit_priority"
                                name="priority"
                                class="h-12 w-full rounded-xl border border-slate-200 bg-white px-4 text-sm font-medium text-slate-800 outline-none transition-all duration-200 hover:border-slate-300 focus:border-blue-500 focus:ring-4 focus:ring-blue-100 dark:border-slate-700 dark:bg-slate-800 dark:text-white dark:focus:ring-blue-900/40"
                            >
                                <option value="low" data-i18n="low">🟢 Low (ទាប)</option>
                                <option value="medium" data-i18n="medium">🟡 Medium (មធ្យម)</option>
                                <option value="high" data-i18n="high">🔴 High (ខ្ពស់)</option>
                            </select>
                        </div>
                    </div>

                    <div class="grid gap-4 sm:grid-cols-3">
                        <div>
                            <label for="edit_status" class="mb-2 flex items-center gap-2 text-sm font-semibold text-slate-700 dark:text-slate-300">
                                <span class="flex h-6 w-6 items-center justify-center rounded-md bg-blue-50 text-blue-600 dark:bg-blue-950/50 dark:text-blue-400">
                                    <x-icon name="check-circle" class="h-3.5 w-3.5" />
                                </span>
                                <span data-i18n="status">Status</span>
                            </label>
                            <select
                                id="edit_status"
                                name="status"
                                class="h-12 w-full rounded-xl border border-slate-200 bg-white px-4 text-sm font-medium text-slate-800 outline-none transition-all duration-200 hover:border-slate-300 focus:border-blue-500 focus:ring-4 focus:ring-blue-100 dark:border-slate-700 dark:bg-slate-800 dark:text-white dark:focus:ring-blue-900/40"
                            >
                                <option value="pending" data-i18n="pending">Pending (មិនទាន់ធ្វើ)</option>
                                <option value="in_progress" data-i18n="in_progress">In Progress (កំពុងដំណើរការ)</option>
                                <option value="completed" data-i18n="completed">Completed (បានបញ្ចប់)</option>
                            </select>
                        </div>

                        <div>
                            <div class="mb-2 flex items-center justify-between">
                                <label for="edit_due_date" class="flex items-center gap-2 text-sm font-semibold text-slate-700 dark:text-slate-300">
                                    <span class="flex h-6 w-6 items-center justify-center rounded-md bg-emerald-50 text-emerald-600 dark:bg-emerald-950/50 dark:text-emerald-400">
                                        <x-icon name="calendar" class="h-3.5 w-3.5" />
                                    </span>
                                    <span data-i18n="due_date">Due Date</span>
                                </label>
                                <span class="text-[11px] font-medium text-slate-400" data-i18n="optional">Optional</span>
                            </div>
                            <input
                                id="edit_due_date"
                                type="date"
                                name="due_date"
                                class="h-12 w-full rounded-xl border border-slate-200 bg-white px-4 text-sm font-medium text-slate-800 outline-none transition-all duration-200 hover:border-slate-300 focus:border-blue-500 focus:ring-4 focus:ring-blue-100 dark:border-slate-700 dark:bg-slate-800 dark:text-white dark:focus:ring-blue-900/40"
                            >
                        </div>

                        <div>
                            <div class="mb-2 flex items-center justify-between">
                                <label for="edit_end_date" class="flex items-center gap-2 text-sm font-semibold text-slate-700 dark:text-slate-300">
                                    <span class="flex h-6 w-6 items-center justify-center rounded-md bg-amber-50 text-amber-600 dark:bg-amber-950/50 dark:text-amber-400">
                                        <x-icon name="calendar" class="h-3.5 w-3.5" />
                                    </span>
                                    <span data-i18n="end_date">End Date</span>
                                </label>
                                <span class="text-[11px] font-medium text-slate-400" data-i18n="optional">Optional</span>
                            </div>
                            <input
                                id="edit_end_date"
                                type="date"
                                name="end_date"
                                class="h-12 w-full rounded-xl border border-slate-200 bg-white px-4 text-sm font-medium text-slate-800 outline-none transition-all duration-200 hover:border-slate-300 focus:border-blue-500 focus:ring-4 focus:ring-blue-100 dark:border-slate-700 dark:bg-slate-800 dark:text-white dark:focus:ring-blue-900/40"
                            >
                        </div>
                    </div>

                    {{-- Checklist / Subtasks --}}
                    <div class="rounded-xl border border-slate-200/80 bg-slate-50/70 p-4 dark:border-slate-700 dark:bg-slate-800/50">
                        <div class="mb-2 flex items-center justify-between">
                            <label class="flex items-center gap-2 text-sm font-bold text-slate-800 dark:text-slate-200">
                                <span class="flex h-6 w-6 items-center justify-center rounded-md bg-emerald-50 text-emerald-600 dark:bg-emerald-950/50 dark:text-emerald-400">
                                    <x-icon name="check" class="h-3.5 w-3.5" />
                                </span>
                                <span data-i18n="checklist">Checklist / Subtasks (កិច្ចការរង)</span>
                            </label>
                            <button
                                type="button"
                                id="edit-ai-breakdown-btn"
                                class="ai-btn-magic inline-flex items-center gap-1.5 rounded-lg px-2.5 py-1 text-[11px] font-semibold text-white shadow-xs"
                                title="Generate structured subtasks with AI"
                            >
                                <x-icon name="sparkles" class="h-3 w-3" />
                                <span data-i18n="ai_magic_breakdown">✨ AI Magic Breakdown</span>
                            </button>
                        </div>

                        <div class="mb-3 grid gap-2 sm:grid-cols-[180px_minmax(0,1fr)] sm:items-end">
                            <div>
                                <label for="edit_breakdown_type" class="mb-1.5 block text-[11px] font-bold uppercase tracking-wide text-slate-500 dark:text-slate-400" data-i18n="ai_plan_type">Plan type</label>
                                <select id="edit_breakdown_type" class="h-10 w-full rounded-lg border border-slate-200 bg-white px-3 text-xs font-semibold text-slate-700 outline-none transition focus:border-purple-500 focus:ring-2 focus:ring-purple-100 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-200 dark:focus:ring-purple-900/40">
                                    <option value="auto">✨ Auto choose</option>
                                    <option value="task">✅ Action task</option>
                                    <option value="learning">📚 Learning roadmap</option>
                                    <option value="project">🚀 Project plan</option>
                                    <option value="personal">🌱 Personal goal</option>
                                </select>
                            </div>
                            <p class="text-[11px] leading-5 text-slate-500 dark:text-slate-400">Nova adapts the steps to the title or topic you entered above.</p>
                        </div>

                        <div id="edit-ai-breakdown-insight" class="mb-3 hidden rounded-xl border border-purple-200/80 bg-purple-50/70 p-3 dark:border-purple-900/60 dark:bg-purple-950/25" aria-live="polite"></div>

                        <div id="edit-subtask-list" class="space-y-2 mb-3">
                            {{-- Dynamically populated --}}
                        </div>

                        <div class="flex gap-2">
                            <input
                                type="text"
                                id="edit-new-subtask-input"
                                placeholder="Add a checklist item / បន្ថែមកិច្ចការរង..."
                                class="h-10 flex-1 rounded-lg border border-slate-200 bg-white px-3 text-xs text-slate-800 outline-none placeholder:text-slate-400 focus:border-blue-500 dark:border-slate-700 dark:bg-slate-800 dark:text-white"
                            >
                            <button
                                type="button"
                                id="edit-add-subtask-btn"
                                class="inline-flex h-10 items-center justify-center gap-1 rounded-lg bg-blue-600 px-3 text-xs font-bold text-white transition hover:bg-blue-700"
                            >
                                <x-icon name="plus" class="h-3.5 w-3.5" />
                                <span data-i18n="add">Add</span>
                            </button>
                        </div>
                        <input type="hidden" name="subtasks" id="edit-subtasks-payload" value="[]">
                    </div>

                    {{-- Pin to Top --}}
                    <label class="flex cursor-pointer items-center gap-3 rounded-xl border border-slate-200 bg-white p-3.5 transition hover:bg-slate-50 dark:border-slate-700 dark:bg-slate-800 dark:hover:bg-slate-800/80">
                        <input type="hidden" name="is_pinned" value="0">
                        <input type="checkbox" id="edit_is_pinned" name="is_pinned" value="1" class="h-4 w-4 rounded border-slate-300 text-blue-600 focus:ring-blue-500">
                        <div class="flex items-center gap-2">
                            <x-icon name="pin" class="h-4 w-4 text-amber-500" />
                            <span class="text-sm font-semibold text-slate-800 dark:text-slate-200" data-i18n="pin_to_top">Pin to top of list (📌 ខ្ទាស់នៅខាងលើបង្អស់)</span>
                        </div>
                    </label>
                </div>

                <div class="flex flex-col-reverse gap-3 border-t border-slate-100 bg-slate-50/60 px-6 py-4 sm:flex-row sm:justify-end dark:border-slate-800 dark:bg-slate-900/60">
                    <button
                        type="button"
                        data-close-edit-modal
                        class="inline-flex h-11 items-center justify-center rounded-xl border border-slate-200 bg-white px-5 text-sm font-semibold text-slate-600 shadow-sm transition hover:bg-slate-50 hover:text-slate-900 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300 dark:hover:bg-slate-700"
                        data-i18n="cancel"
                    >
                        Cancel
                    </button>
                    <button
                        type="submit"
                        class="inline-flex h-11 items-center justify-center gap-2 rounded-xl bg-blue-600 px-5 text-sm font-semibold text-white shadow-md shadow-blue-600/20 transition hover:bg-blue-700 active:scale-95 dark:bg-blue-600 dark:hover:bg-blue-500"
                    >
                        <x-icon name="check" class="h-4 w-4" />
                        <span data-i18n="done_save">Done</span>
                    </button>
                </div>
            </form>
        </div>
    </div>


    {{-- =============================================================
        COMMAND PALETTE (CTRL+K / CMD+K)
    ============================================================== --}}
    <div
        id="command-palette-modal"
        class="fixed inset-0 z-50 hidden items-start justify-center overflow-y-auto bg-slate-950/50 p-4 pt-20 backdrop-blur-sm"
        role="dialog"
        aria-modal="true"
    >
        <div class="w-full max-w-xl overflow-hidden rounded-2xl border border-slate-200 bg-white shadow-2xl dark:border-slate-800 dark:bg-slate-900">
            <div class="flex items-center gap-3 border-b border-slate-100 px-4 py-3 dark:border-slate-800">
                <x-icon name="search" class="h-5 w-5 text-slate-400" />
                <input
                    type="text"
                    id="cmd-palette-input"
                    placeholder="Type a command or search tasks... / វាយបញ្ជា ឬស្វែងរក..."
                    class="h-10 flex-1 bg-transparent text-sm text-slate-900 outline-none placeholder:text-slate-400 dark:text-white"
                    autocomplete="off"
                >
                <kbd class="rounded border border-slate-200 bg-slate-100 px-1.5 py-0.5 text-[10px] font-mono text-slate-500 dark:border-slate-700 dark:bg-slate-800">ESC</kbd>
            </div>

            <div class="max-h-96 overflow-y-auto p-2" id="cmd-palette-list">
                {{-- Quick Navigation & Actions --}}
                <div class="px-3 py-1.5 text-[10px] font-bold uppercase tracking-wider text-slate-400" data-i18n="quick_actions">
                    Quick Actions / សកម្មភាពរហ័ស
                </div>

                <button type="button" class="cmd-item flex w-full items-center justify-between rounded-xl px-3 py-2.5 text-left text-sm font-semibold text-slate-800 transition dark:text-slate-200" data-cmd="new-task">
                    <span class="flex items-center gap-3">
                        <span class="flex h-8 w-8 items-center justify-center rounded-lg bg-blue-50 text-blue-600 dark:bg-blue-950/60 dark:text-blue-400">
                            <x-icon name="plus" class="h-4 w-4" />
                        </span>
                        <span data-i18n="create_task">Create New Task</span>
                    </span>
                    <kbd class="rounded border border-slate-200 bg-slate-50 px-1.5 py-0.5 text-[10px] font-mono text-slate-400 dark:border-slate-700 dark:bg-slate-800">N</kbd>
                </button>

                <button type="button" class="cmd-item flex w-full items-center justify-between rounded-xl px-3 py-2.5 text-left text-sm font-semibold text-slate-800 transition dark:text-slate-200" data-cmd="open-ai-chat">
                    <span class="flex items-center gap-3">
                        <span class="flex h-8 w-8 items-center justify-center rounded-lg bg-indigo-50 text-indigo-600 dark:bg-indigo-950/60 dark:text-indigo-400">
                            <x-icon name="sparkles" class="h-4 w-4" />
                        </span>
                        <span data-i18n="ai_chatbot">Nova AI Assistant</span>
                    </span>
                    <kbd class="rounded border border-slate-200 bg-slate-50 px-1.5 py-0.5 text-[10px] font-mono text-slate-400 dark:border-slate-700 dark:bg-slate-800">Shift + A</kbd>
                </button>

                <button type="button" class="cmd-item flex w-full items-center justify-between rounded-xl px-3 py-2.5 text-left text-sm font-semibold text-slate-800 transition dark:text-slate-200" data-cmd="ai-standup">
                    <span class="flex items-center gap-3">
                        <span class="flex h-8 w-8 items-center justify-center rounded-lg bg-purple-50 text-purple-600 dark:bg-purple-950/60 dark:text-purple-400">
                            <x-icon name="activity" class="h-4 w-4" />
                        </span>
                        <span data-i18n="ai_briefing_title">AI Daily Standup Briefing (សង្ខេប AI)</span>
                    </span>
                    <kbd class="rounded border border-slate-200 bg-slate-50 px-1.5 py-0.5 text-[10px] font-mono text-slate-400 dark:border-slate-700 dark:bg-slate-800">B</kbd>
                </button>

                <a href="{{ route('dashboard') }}" class="cmd-item flex w-full items-center justify-between rounded-xl px-3 py-2.5 text-left text-sm font-semibold text-slate-800 transition dark:text-slate-200">
                    <span class="flex items-center gap-3">
                        <span class="flex h-8 w-8 items-center justify-center rounded-lg bg-slate-100 text-slate-600 dark:bg-slate-800 dark:text-slate-400">
                            <x-icon name="layout-dashboard" class="h-4 w-4" />
                        </span>
                        <span data-i18n="dashboard">Dashboard</span>
                    </span>
                    <kbd class="rounded border border-slate-200 bg-slate-50 px-1.5 py-0.5 text-[10px] font-mono text-slate-400 dark:border-slate-700 dark:bg-slate-800">G D</kbd>
                </a>

                <a href="{{ route('tasks.index') }}" class="cmd-item flex w-full items-center justify-between rounded-xl px-3 py-2.5 text-left text-sm font-semibold text-slate-800 transition dark:text-slate-200">
                    <span class="flex items-center gap-3">
                        <span class="flex h-8 w-8 items-center justify-center rounded-lg bg-blue-50 text-blue-600 dark:bg-blue-950/60 dark:text-blue-400">
                            <x-icon name="list" class="h-4 w-4" />
                        </span>
                        <span data-i18n="my_tasks">My Tasks</span>
                    </span>
                    <kbd class="rounded border border-slate-200 bg-slate-50 px-1.5 py-0.5 text-[10px] font-mono text-slate-400 dark:border-slate-700 dark:bg-slate-800">G T</kbd>
                </a>

                <a href="{{ route('projects') }}" class="cmd-item flex w-full items-center justify-between rounded-xl px-3 py-2.5 text-left text-sm font-semibold text-slate-800 transition dark:text-slate-200">
                    <span class="flex items-center gap-3">
                        <span class="flex h-8 w-8 items-center justify-center rounded-lg bg-indigo-50 text-indigo-600 dark:bg-indigo-950/60 dark:text-indigo-400">
                            <x-icon name="project" class="h-4 w-4" />
                        </span>
                        <span data-i18n="projects">Projects & Categories</span>
                    </span>
                    <kbd class="rounded border border-slate-200 bg-slate-50 px-1.5 py-0.5 text-[10px] font-mono text-slate-400 dark:border-slate-700 dark:bg-slate-800">G R</kbd>
                </a>

                <a href="{{ route('calendar') }}" class="cmd-item flex w-full items-center justify-between rounded-xl px-3 py-2.5 text-left text-sm font-semibold text-slate-800 transition dark:text-slate-200">
                    <span class="flex items-center gap-3">
                        <span class="flex h-8 w-8 items-center justify-center rounded-lg bg-emerald-50 text-emerald-600 dark:bg-emerald-950/60 dark:text-emerald-400">
                            <x-icon name="calendar" class="h-4 w-4" />
                        </span>
                        <span data-i18n="calendar">Calendar</span>
                    </span>
                    <kbd class="rounded border border-slate-200 bg-slate-50 px-1.5 py-0.5 text-[10px] font-mono text-slate-400 dark:border-slate-700 dark:bg-slate-800">G C</kbd>
                </a>

                <a href="{{ route('priority') }}" class="cmd-item flex w-full items-center justify-between rounded-xl px-3 py-2.5 text-left text-sm font-semibold text-slate-800 transition dark:text-slate-200">
                    <span class="flex items-center gap-3">
                        <span class="flex h-8 w-8 items-center justify-center rounded-lg bg-amber-50 text-amber-600 dark:bg-amber-950/60 dark:text-amber-400">
                            <x-icon name="flag" class="h-4 w-4" />
                        </span>
                        <span data-i18n="priority">Priority</span>
                    </span>
                    <kbd class="rounded border border-slate-200 bg-slate-50 px-1.5 py-0.5 text-[10px] font-mono text-slate-400 dark:border-slate-700 dark:bg-slate-800">G P</kbd>
                </a>

                <a href="{{ route('focus') }}" class="cmd-item flex w-full items-center justify-between rounded-xl px-3 py-2.5 text-left text-sm font-semibold text-slate-800 transition dark:text-slate-200">
                    <span class="flex items-center gap-3">
                        <span class="flex h-8 w-8 items-center justify-center rounded-lg bg-indigo-50 text-indigo-600 dark:bg-indigo-950/60 dark:text-indigo-400">
                            <x-icon name="timer" class="h-4 w-4" />
                        </span>
                        <span data-i18n="focus_mode">Focus Mode</span>
                    </span>
                    <kbd class="rounded border border-slate-200 bg-slate-50 px-1.5 py-0.5 text-[10px] font-mono text-slate-400 dark:border-slate-700 dark:bg-slate-800">G F</kbd>
                </a>

                <a href="{{ route('analytics') }}" class="cmd-item flex w-full items-center justify-between rounded-xl px-3 py-2.5 text-left text-sm font-semibold text-slate-800 transition dark:text-slate-200">
                    <span class="flex items-center gap-3">
                        <span class="flex h-8 w-8 items-center justify-center rounded-lg bg-emerald-50 text-emerald-600 dark:bg-emerald-950/60 dark:text-emerald-400">
                            <x-icon name="analytics" class="h-4 w-4" />
                        </span>
                        <span data-i18n="analytics">Analytics & Insights</span>
                    </span>
                    <kbd class="rounded border border-slate-200 bg-slate-50 px-1.5 py-0.5 text-[10px] font-mono text-slate-400 dark:border-slate-700 dark:bg-slate-800">G A</kbd>
                </a>

                <a href="{{ route('notifications.index') }}" class="cmd-item flex w-full items-center justify-between rounded-xl px-3 py-2.5 text-left text-sm font-semibold text-slate-800 transition dark:text-slate-200">
                    <span class="flex items-center gap-3">
                        <span class="flex h-8 w-8 items-center justify-center rounded-lg bg-rose-50 text-rose-600 dark:bg-rose-950/60 dark:text-rose-400">
                            <x-icon name="bell" class="h-4 w-4" />
                        </span>
                        <span data-i18n="notifications">Notifications</span>
                    </span>
                    <kbd class="rounded border border-slate-200 bg-slate-50 px-1.5 py-0.5 text-[10px] font-mono text-slate-400 dark:border-slate-700 dark:bg-slate-800">G N</kbd>
                </a>

                <a href="{{ route('tasks.today') }}" class="cmd-item flex w-full items-center gap-3 rounded-xl px-3 py-2.5 text-left text-sm font-semibold text-slate-800 transition dark:text-slate-200">
                    <span class="flex h-8 w-8 items-center justify-center rounded-lg bg-slate-100 text-slate-600 dark:bg-slate-800 dark:text-slate-400"><x-icon name="clock" class="h-4 w-4" /></span>
                    Today's Tasks
                </a>

                <a href="{{ route('tasks.overdue') }}" class="cmd-item flex w-full items-center gap-3 rounded-xl px-3 py-2.5 text-left text-sm font-semibold text-slate-800 transition dark:text-slate-200">
                    <span class="flex h-8 w-8 items-center justify-center rounded-lg bg-rose-50 text-rose-600 dark:bg-rose-950 dark:text-rose-400"><x-icon name="clock" class="h-4 w-4" /></span>
                    Overdue Tasks
                </a>

                <a href="{{ route('tasks.completed') }}" class="cmd-item flex w-full items-center gap-3 rounded-xl px-3 py-2.5 text-left text-sm font-semibold text-slate-800 transition dark:text-slate-200">
                    <span class="flex h-8 w-8 items-center justify-center rounded-lg bg-emerald-50 text-emerald-600 dark:bg-emerald-950 dark:text-emerald-400"><x-icon name="check-circle" class="h-4 w-4" /></span>
                    Completed Tasks
                </a>

                <div class="mt-2 border-t border-slate-100 pt-2 px-3 text-[10px] font-bold uppercase tracking-wider text-slate-400 dark:border-slate-800" data-i18n="tools_preferences">
                    Tools & Preferences / ឧបករណ៍ & ចំណូលចិត្ត
                </div>

                <a href="{{ route('tasks.export', 'csv') }}" class="cmd-item flex w-full items-center justify-between rounded-xl px-3 py-2.5 text-left text-sm font-semibold text-slate-800 transition dark:text-slate-200">
                    <span class="flex items-center gap-3">
                        <span class="flex h-8 w-8 items-center justify-center rounded-lg bg-violet-50 text-violet-600 dark:bg-violet-950/60 dark:text-violet-400">
                            <x-icon name="download" class="h-4 w-4" />
                        </span>
                        <span data-i18n="export_csv">Export Tasks as CSV (ទាញយក CSV)</span>
                    </span>
                </a>

                <a href="{{ route('tasks.export', 'json') }}" class="cmd-item flex w-full items-center justify-between rounded-xl px-3 py-2.5 text-left text-sm font-semibold text-slate-800 transition dark:text-slate-200">
                    <span class="flex items-center gap-3">
                        <span class="flex h-8 w-8 items-center justify-center rounded-lg bg-cyan-50 text-cyan-600 dark:bg-cyan-950/60 dark:text-cyan-400">
                            <x-icon name="download" class="h-4 w-4" />
                        </span>
                        <span data-i18n="export_json">Export Tasks as JSON (ទាញយក JSON)</span>
                    </span>
                </a>

                <button type="button" class="cmd-item flex w-full items-center justify-between rounded-xl px-3 py-2.5 text-left text-sm font-semibold text-slate-800 transition dark:text-slate-200" data-cmd="toggle-lang">
                    <span class="flex items-center gap-3">
                        <span class="flex h-8 w-8 items-center justify-center rounded-lg bg-blue-50 text-blue-600 dark:bg-blue-950/60 dark:text-blue-400">
                            <x-icon name="globe" class="h-4 w-4" />
                        </span>
                        <span data-i18n="switch_lang">Switch Language (ភាសាខ្មែរ / English)</span>
                    </span>
                    <kbd class="rounded border border-slate-200 bg-slate-50 px-1.5 py-0.5 text-[10px] font-mono text-slate-400 dark:border-slate-700 dark:bg-slate-800">L</kbd>
                </button>

                <button type="button" class="cmd-item flex w-full items-center justify-between rounded-xl px-3 py-2.5 text-left text-sm font-semibold text-slate-800 transition dark:text-slate-200" data-cmd="toggle-theme">
                    <span class="flex items-center gap-3">
                        <span class="flex h-8 w-8 items-center justify-center rounded-lg bg-amber-50 text-amber-600 dark:bg-amber-950/60 dark:text-amber-400">
                            <x-icon name="activity" class="h-4 w-4" />
                        </span>
                        <span data-i18n="toggle_dark">Toggle Dark / Light Mode</span>
                    </span>
                    <kbd class="rounded border border-slate-200 bg-slate-50 px-1.5 py-0.5 text-[10px] font-mono text-slate-400 dark:border-slate-700 dark:bg-slate-800">T</kbd>
                </button>
            </div>
        </div>
    </div>

    {{-- =============================================================
        AI TASK COPILOT CHATBOT (DRAWER & FLOATING LAUNCHER)
    ============================================================== --}}

    {{-- 1. Floating Launcher Button (FAB) --}}
    <div id="ai-chatbot-launcher" class="fixed bottom-4 right-4 sm:bottom-6 sm:right-6 z-40">
        <button
            type="button"
            id="ai-chatbot-launcher-btn"
            data-icon-tone="violet"
            class="gemini-fab-btn group relative flex h-14 w-14 items-center justify-center rounded-2xl bg-white dark:bg-slate-900 text-slate-800 dark:text-white shadow-xl shadow-slate-900/10 border border-slate-200/90 dark:border-slate-800 transition-all duration-300 hover:scale-110 hover:shadow-2xl hover:border-indigo-400 dark:hover:border-indigo-500 focus:outline-none"
            aria-label="Open Nova AI"
            title="Open Nova AI (Shift + A)"
        >
            {{-- Online status dot --}}
            <span class="absolute -top-1 -right-1 flex h-3.5 w-3.5 z-20">
                <span class="absolute inline-flex h-full w-full animate-ping rounded-full bg-emerald-400 opacity-75"></span>
                <span class="relative inline-flex h-3.5 w-3.5 rounded-full border-2 border-white dark:border-slate-900 bg-emerald-500"></span>
            </span>

            {{-- NIU Lottie Animation Logo Container --}}
            <div class="pointer-events-none relative z-10 flex h-11 w-11 items-center justify-center overflow-hidden rounded-xl p-0.5 group-hover:scale-110 transition-transform duration-300" data-lottie="niu"></div>
        </button>
    </div>

    {{-- 2. Clean & Minimalist Chatbot Drawer --}}
    <div
        id="ai-chatbot-drawer"
        class="ai-chat-drawer fixed inset-x-2 bottom-2 sm:inset-x-auto sm:bottom-6 sm:right-6 z-50 hidden flex-col overflow-hidden rounded-3xl border border-slate-200/90 bg-white shadow-2xl ring-1 ring-slate-900/5 sm:w-[420px] w-auto h-[86dvh] sm:h-[620px] max-h-[calc(100dvh-1rem)] dark:border-slate-800 dark:bg-slate-900 dark:ring-white/10 dark:shadow-slate-950/70"
        role="dialog"
        aria-labelledby="ai-chat-title"
    >
        {{-- Drawer Header (Clean & Simple) --}}
        <div class="relative flex items-center justify-between border-b border-slate-100 bg-white px-4 py-3.5 text-slate-800 shadow-2xs dark:border-slate-800 dark:bg-slate-900 dark:text-white">
            <div class="flex items-center gap-3">
                {{-- Bot Avatar with animated niu.json logo --}}
                <div class="relative flex h-9 w-9 shrink-0 items-center justify-center rounded-2xl bg-indigo-50 dark:bg-indigo-950/60 border border-indigo-100 dark:border-indigo-900/50 overflow-hidden p-0.5 shadow-2xs">
                    <div class="h-8 w-8 flex items-center justify-center pointer-events-none" data-lottie="niu"></div>
                </div>
                <div>
                    <h3 id="ai-chat-title" class="text-sm font-bold text-slate-900 dark:text-white leading-tight">Nova</h3>
                    <div class="flex items-center gap-1.5 mt-0.5">
                        <span class="h-1.5 w-1.5 rounded-full bg-emerald-500"></span>
                        <span class="text-[11px] text-slate-500 dark:text-slate-400 font-medium" data-i18n="ai_chatbot_status">Online Assistant</span>
                    </div>
                </div>
            </div>

            {{-- Header Actions --}}
            <div class="flex items-center gap-1">
                {{-- AI personalization profile button --}}
                <button
                    type="button"
                    id="ai-profile-open-btn"
                    class="flex h-8 w-8 items-center justify-center rounded-xl text-slate-400 hover:text-indigo-600 hover:bg-indigo-50 dark:hover:bg-indigo-950/40 dark:hover:text-indigo-400 transition"
                    title="Personalize Nova"
                    aria-label="Personalize Nova"
                >
                    <svg viewBox="0 0 24 24" class="h-4 w-4" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                        <path d="M20 21a8 8 0 0 0-16 0"></path>
                        <circle cx="12" cy="7" r="4"></circle>
                        <path d="M19 8v6M22 11h-6"></path>
                    </svg>
                </button>

                {{-- Clear chat history button --}}
                <button
                    type="button"
                    id="ai-chat-clear-btn"
                    class="flex h-8 w-8 items-center justify-center rounded-xl text-slate-400 hover:text-rose-600 hover:bg-rose-50 dark:hover:bg-rose-950/40 dark:hover:text-rose-400 transition"
                    title="Clear Chat History"
                    aria-label="Clear chat history"
                >
                    <x-icon name="trash" class="h-3.5 w-3.5" />
                </button>

                {{-- Close / Minimize button --}}
                <button
                    type="button"
                    id="ai-chat-close-btn"
                    class="flex h-8 w-8 items-center justify-center rounded-xl text-slate-400 hover:text-slate-700 hover:bg-slate-100 dark:hover:bg-slate-800 dark:hover:text-slate-200 transition"
                    title="Close"
                    aria-label="Close chat"
                >
                    <svg viewBox="0 0 24 24" class="h-4 w-4" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                        <line x1="18" y1="6" x2="6" y2="18"></line>
                        <line x1="6" y1="6" x2="18" y2="18"></line>
                    </svg>
                </button>
            </div>
        </div>

        {{-- AI Personalization Form --}}
        <div id="ai-profile-panel" class="hidden flex-1 overflow-y-auto bg-slate-50/70 p-4 dark:bg-slate-950/40">
            <div class="mb-4">
                <div class="flex items-start gap-3">
                    <div class="flex h-10 w-10 shrink-0 items-center justify-center rounded-2xl bg-indigo-100 text-lg dark:bg-indigo-950/70">✨</div>
                    <div>
                        <h4 class="text-sm font-extrabold text-slate-900 dark:text-white" data-i18n="ai_profile_title">Personalize your AI</h4>
                        <p class="mt-1 text-[11px] leading-relaxed text-slate-500 dark:text-slate-400" data-i18n="ai_profile_desc">Tell Nova what you learn, what you do, and what kind of help you need.</p>
                    </div>
                </div>
            </div>

            <form id="ai-profile-form" class="space-y-4">
                <div class="grid grid-cols-2 gap-3">
                    <label class="block">
                        <span class="mb-1.5 block text-[11px] font-bold text-slate-700 dark:text-slate-300" data-i18n="ai_profile_occupation">Your work / role</span>
                        <select name="occupation" required class="h-10 w-full rounded-xl border border-slate-200 bg-white px-2.5 text-[11px] text-slate-700 outline-none focus:border-indigo-500 focus:ring-2 focus:ring-indigo-100 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-200 dark:focus:ring-indigo-900/30">
                            <option value="">ជ្រើសរើស / Select</option>
                            <option value="student">Student / សិស្ស-និស្សិត</option>
                            <option value="software_it">Software & IT</option>
                            <option value="education">Education / អប់រំ</option>
                            <option value="business">Business / អាជីវកម្ម</option>
                            <option value="design_creative">Design & Creative</option>
                            <option value="marketing_sales">Marketing & Sales</option>
                            <option value="finance">Finance / ហិរញ្ញវត្ថុ</option>
                            <option value="healthcare">Healthcare / សុខាភិបាល</option>
                            <option value="engineering">Engineering / វិស្វកម្ម</option>
                            <option value="government_ngo">Government / NGO</option>
                            <option value="freelancer">Freelancer</option>
                            <option value="other">Other / ផ្សេងៗ</option>
                        </select>
                    </label>
                    <label class="block">
                        <span class="mb-1.5 block text-[11px] font-bold text-slate-700 dark:text-slate-300" data-i18n="ai_profile_level">Experience level</span>
                        <select name="experience_level" required class="h-10 w-full rounded-xl border border-slate-200 bg-white px-2.5 text-[11px] text-slate-700 outline-none focus:border-indigo-500 focus:ring-2 focus:ring-indigo-100 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-200 dark:focus:ring-indigo-900/30">
                            <option value="beginner">Beginner / ដំបូង</option>
                            <option value="intermediate">Intermediate / មធ្យម</option>
                            <option value="advanced">Advanced / ខ្ពស់</option>
                        </select>
                    </label>
                </div>

                <fieldset>
                    <legend class="mb-2 text-[11px] font-bold text-slate-700 dark:text-slate-300" data-i18n="ai_profile_learning">What do you want to learn?</legend>
                    <div class="grid grid-cols-2 gap-1.5">
                        @foreach ([
                            'technology' => '💻 Technology & IT',
                            'languages' => '🌐 Languages / ភាសា',
                            'business' => '💼 Business',
                            'design_creative' => '🎨 Design & Creative',
                            'finance' => '💰 Finance',
                            'marketing_sales' => '📣 Marketing & Sales',
                            'leadership' => '🧭 Leadership',
                            'health_wellness' => '🌿 Health & Wellness',
                            'academic' => '📚 Academic / សិក្សា',
                            'life_skills' => '🛠️ Life Skills',
                            'other' => '✨ Other / ផ្សេងៗ',
                        ] as $value => $label)
                            <label class="flex cursor-pointer items-center gap-2 rounded-xl border border-slate-200 bg-white px-2.5 py-2 text-[10.5px] font-medium text-slate-600 transition hover:border-indigo-300 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300">
                                <input type="checkbox" name="learning_interests[]" value="{{ $value }}" class="h-3.5 w-3.5 rounded border-slate-300 text-indigo-600 focus:ring-indigo-500">
                                <span>{{ $label }}</span>
                            </label>
                        @endforeach
                    </div>
                </fieldset>

                <fieldset>
                    <legend class="mb-2 text-[11px] font-bold text-slate-700 dark:text-slate-300" data-i18n="ai_profile_work_skills">Skills used or needed at work</legend>
                    <div class="flex flex-wrap gap-1.5">
                        @foreach ([
                            'communication' => 'Communication',
                            'management' => 'Management',
                            'problem_solving' => 'Problem Solving',
                            'writing' => 'Writing',
                            'data_analysis' => 'Data Analysis',
                            'digital_tools' => 'Digital Tools',
                            'customer_service' => 'Customer Service',
                            'project_management' => 'Project Management',
                            'other' => 'Other',
                        ] as $value => $label)
                            <label class="cursor-pointer">
                                <input type="checkbox" name="work_skills[]" value="{{ $value }}" class="peer sr-only">
                                <span class="inline-flex rounded-full border border-slate-200 bg-white px-2.5 py-1.5 text-[10px] font-semibold text-slate-600 transition peer-checked:border-indigo-500 peer-checked:bg-indigo-50 peer-checked:text-indigo-700 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300 dark:peer-checked:border-indigo-500 dark:peer-checked:bg-indigo-950/50 dark:peer-checked:text-indigo-300">{{ $label }}</span>
                            </label>
                        @endforeach
                    </div>
                </fieldset>

                <fieldset>
                    <legend class="mb-2 text-[11px] font-bold text-slate-700 dark:text-slate-300" data-i18n="ai_profile_help">What should Nova help you with?</legend>
                    <div class="grid grid-cols-2 gap-1.5">
                        @foreach ([
                            'learning' => '📖 Learning / រៀន',
                            'work' => '💼 Work / ការងារ',
                            'personal' => '🌱 Personal / ផ្ទាល់ខ្លួន',
                            'career' => '🚀 Career',
                            'technical' => '💻 Technical',
                            'writing_translation' => '✍️ Writing & Translation',
                            'planning' => '🗓️ Planning & Decisions',
                            'creativity' => '💡 Creativity',
                        ] as $value => $label)
                            <label class="flex cursor-pointer items-center gap-2 rounded-xl border border-slate-200 bg-white px-2.5 py-2 text-[10.5px] font-medium text-slate-600 transition hover:border-indigo-300 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300">
                                <input type="checkbox" name="assistance_areas[]" value="{{ $value }}" class="h-3.5 w-3.5 rounded border-slate-300 text-indigo-600 focus:ring-indigo-500">
                                <span>{{ $label }}</span>
                            </label>
                        @endforeach
                    </div>
                </fieldset>

                <label class="block">
                    <span class="mb-1.5 block text-[11px] font-bold text-slate-700 dark:text-slate-300" data-i18n="ai_profile_other">Other goals or needs (optional)</span>
                    <textarea name="other_needs" rows="3" maxlength="1000" data-i18n-placeholder="ai_profile_other_placeholder" placeholder="Example: Help me improve English for customer meetings..." class="w-full resize-none rounded-xl border border-slate-200 bg-white px-3 py-2.5 text-[11px] leading-relaxed text-slate-700 outline-none placeholder:text-slate-400 focus:border-indigo-500 focus:ring-2 focus:ring-indigo-100 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-200 dark:focus:ring-indigo-900/30"></textarea>
                </label>

                <p id="ai-profile-error" class="hidden rounded-xl bg-rose-50 px-3 py-2 text-[10.5px] font-medium text-rose-700 dark:bg-rose-950/40 dark:text-rose-300"></p>

                <div class="sticky bottom-0 flex items-center justify-end gap-2 border-t border-slate-200 bg-slate-50/95 pt-3 dark:border-slate-800 dark:bg-slate-950/95">
                    <button type="button" id="ai-profile-cancel-btn" class="rounded-xl px-3 py-2 text-[11px] font-bold text-slate-500 transition hover:bg-slate-200/70 hover:text-slate-700 dark:hover:bg-slate-800 dark:hover:text-slate-200" data-i18n="cancel">Cancel</button>
                    <button type="submit" id="ai-profile-save-btn" class="inline-flex items-center gap-1.5 rounded-xl bg-indigo-600 px-4 py-2 text-[11px] font-bold text-white shadow-sm transition hover:bg-indigo-700 disabled:opacity-60">
                        <span>✨</span> <span data-i18n="ai_profile_save">Save personalization</span>
                    </button>
                </div>
            </form>
        </div>

        {{-- Messages Stream Container --}}
        <div id="ai-chat-messages" class="ai-chat-scrollbar flex-1 space-y-3.5 overflow-y-auto p-4 text-xs">
            {{-- Chat history loading skeleton --}}
            <div id="ai-chat-history-skeleton" class="hidden space-y-4" role="status" aria-label="Loading conversation">
                <span class="sr-only">Loading conversation...</span>
                <div class="flex justify-end">
                    <div class="w-[68%] space-y-2 rounded-2xl rounded-tr-sm border border-slate-100 bg-white p-3 dark:border-slate-800 dark:bg-slate-900">
                        <span class="skeleton-block block h-2.5 w-full rounded-full"></span>
                        <span class="skeleton-block ml-auto block h-2.5 w-3/5 rounded-full"></span>
                    </div>
                </div>
                @for ($i = 0; $i < 3; $i++)
                    <div class="flex items-start gap-2.5">
                        <span class="skeleton-block h-8 w-8 shrink-0 rounded-2xl"></span>
                        <div class="w-[78%] space-y-2 rounded-2xl rounded-tl-sm border border-slate-100 bg-white p-3 dark:border-slate-800 dark:bg-slate-900">
                            <span class="skeleton-block block h-2.5 w-1/3 rounded-full"></span>
                            <span class="skeleton-block block h-2.5 w-full rounded-full"></span>
                            <span class="skeleton-block block h-2.5 w-4/5 rounded-full"></span>
                        </div>
                    </div>
                @endfor
            </div>

            {{-- Welcome Card (Clean, Simple & Friendly) --}}
            <div id="ai-chat-welcome" class="flex flex-col items-center justify-center text-center py-6 px-3">
                {{-- Centerpiece Animated niu.json Mascot --}}
                <div class="relative mb-3 flex h-20 w-20 items-center justify-center rounded-3xl bg-indigo-50/80 dark:bg-indigo-950/40 border border-indigo-100 dark:border-indigo-900/50 p-1 shadow-sm">
                    <div class="relative z-10 flex h-16 w-16 items-center justify-center overflow-hidden pointer-events-none" data-lottie="niu"></div>
                </div>

                <h4 class="text-base font-bold text-slate-900 dark:text-white" data-i18n="ai_welcome_title">
                    How can I help you today?
                </h4>
                <p class="mt-1 text-xs leading-relaxed text-slate-500 dark:text-slate-400 max-w-xs" data-i18n="ai_welcome_desc">
                    Ask me about IT, learning, work, personal planning, or your tasks.
                </p>

                {{-- Clean Suggestion Pills --}}
                <div class="mt-5 flex flex-wrap justify-center gap-2 max-w-xs">
                    <button type="button" id="ai-profile-welcome-btn" class="inline-flex items-center gap-1.5 rounded-full border border-indigo-200 bg-indigo-50 px-3 py-1.5 text-xs font-semibold text-indigo-700 shadow-2xs transition hover:border-indigo-400 hover:bg-indigo-100 dark:border-indigo-800 dark:bg-indigo-950/50 dark:text-indigo-300">
                        <span>✨</span> <span data-i18n="ai_profile_button">Personalize Nova</span>
                    </button>
                    <button type="button" class="ai-suggestion-chip inline-flex items-center gap-1.5 rounded-full border border-slate-200 bg-white px-3 py-1.5 text-xs font-medium text-slate-700 shadow-2xs transition hover:border-indigo-400 hover:text-indigo-600 hover:scale-102 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300 dark:hover:border-indigo-500 dark:hover:text-indigo-400" data-prompt="Teach me an IT topic for a beginner: " data-prompt-km="បង្រៀនខ្ញុំអំពីប្រធានបទ IT សម្រាប់អ្នកចាប់ផ្តើម៖ ">
                        <span>💻</span> <span data-i18n="ai_learn_it">Learn IT</span>
                    </button>
                    <button type="button" class="ai-suggestion-chip inline-flex items-center gap-1.5 rounded-full border border-slate-200 bg-white px-3 py-1.5 text-xs font-medium text-slate-700 shadow-2xs transition hover:border-indigo-400 hover:text-indigo-600 hover:scale-102 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300 dark:hover:border-indigo-500 dark:hover:text-indigo-400" data-prompt="Help me plan this work goal: " data-prompt-km="ជួយខ្ញុំរៀបចំផែនការគោលដៅការងារនេះ៖ ">
                        <span>💼</span> <span data-i18n="ai_work_help">Work Help</span>
                    </button>
                    <button type="button" class="ai-suggestion-chip inline-flex items-center gap-1.5 rounded-full border border-slate-200 bg-white px-3 py-1.5 text-xs font-medium text-slate-700 shadow-2xs transition hover:border-indigo-400 hover:text-indigo-600 hover:scale-102 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300 dark:hover:border-indigo-500 dark:hover:text-indigo-400" data-prompt="Help me organize this personal goal: " data-prompt-km="ជួយខ្ញុំរៀបចំគោលដៅផ្ទាល់ខ្លួននេះ៖ ">
                        <span>🌱</span> <span data-i18n="ai_personal_plan">Personal Plan</span>
                    </button>
                    <button type="button" class="ai-suggestion-chip inline-flex items-center gap-1.5 rounded-full border border-slate-200 bg-white px-3 py-1.5 text-xs font-medium text-slate-700 shadow-2xs transition hover:border-indigo-400 hover:text-indigo-600 hover:scale-102 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300 dark:hover:border-indigo-500 dark:hover:text-indigo-400" data-prompt="create task: " data-prompt-km="បង្កើតកិច្ចការ៖ ">
                        <span>➕</span> <span data-i18n="ai_new_task">New Task</span>
                    </button>
                </div>
            </div>

            {{-- Dynamic Message Bubbles rendered by JavaScript --}}
            <div id="ai-chat-thread" class="space-y-3"></div>

            {{-- Typing Indicator with Animated niu.json Logo --}}
            <div id="ai-chat-typing" class="hidden items-center gap-2.5 pt-1 text-slate-400">
                <div class="relative flex h-7 w-7 shrink-0 items-center justify-center rounded-xl overflow-hidden bg-indigo-50 dark:bg-indigo-950/60 border border-indigo-200/60 dark:border-indigo-800/60 p-0.5" data-lottie="niu"></div>
                <div class="flex items-center gap-1.5 rounded-2xl rounded-tl-xs bg-slate-100 px-3.5 py-2 text-slate-600 dark:bg-slate-800 dark:text-slate-300 border border-slate-200/60 dark:border-slate-700/60">
                    <span class="text-[11px] font-semibold mr-1 text-indigo-600 dark:text-indigo-400" data-i18n="ai_thinking">Nova is thinking</span>
                    <span class="typing-dot"></span>
                    <span class="typing-dot"></span>
                    <span class="typing-dot"></span>
                </div>
            </div>
        </div>

        {{-- Quick suggestion pills strip above input --}}
        <div id="ai-chat-tools" class="ai-prompts-bar no-scrollbar flex items-center gap-1.5 overflow-x-auto border-t border-slate-100 bg-slate-50/70 px-3 py-2 dark:border-slate-800 dark:bg-slate-900/60">
            <button type="button" class="ai-quick-btn shrink-0 inline-flex items-center gap-1 rounded-full border border-slate-200/80 bg-white px-2.5 py-1 text-[11px] font-medium text-slate-600 transition hover:border-indigo-300 hover:text-indigo-600 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300 dark:hover:border-indigo-500" data-prompt="standup">
                <span>☀️</span> <span data-i18n="ai_standup">Standup</span>
            </button>
            <button type="button" class="ai-quick-btn shrink-0 inline-flex items-center gap-1 rounded-full border border-slate-200/80 bg-white px-2.5 py-1 text-[11px] font-medium text-slate-600 transition hover:border-indigo-300 hover:text-indigo-600 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300 dark:hover:border-indigo-500" data-prompt="overdue">
                <span>⚠️</span> <span data-i18n="ai_overdue">Overdue</span>
            </button>
            <button type="button" class="ai-quick-btn shrink-0 inline-flex items-center gap-1 rounded-full border border-slate-200/80 bg-white px-2.5 py-1 text-[11px] font-medium text-slate-600 transition hover:border-indigo-300 hover:text-indigo-600 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300 dark:hover:border-indigo-500" data-prompt="Teach me an IT topic: " data-prompt-km="បង្រៀនខ្ញុំអំពីប្រធានបទ IT៖ ">
                <span>💻</span> <span data-i18n="ai_learn_it">Learn IT</span>
            </button>
            <button type="button" class="ai-quick-btn shrink-0 inline-flex items-center gap-1 rounded-full border border-slate-200/80 bg-white px-2.5 py-1 text-[11px] font-medium text-slate-600 transition hover:border-indigo-300 hover:text-indigo-600 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300 dark:hover:border-indigo-500" data-prompt="Help me with this work task: " data-prompt-km="ជួយខ្ញុំជាមួយការងារនេះ៖ ">
                <span>💼</span> <span data-i18n="ai_work_help">Work Help</span>
            </button>
            <button type="button" class="ai-quick-btn shrink-0 inline-flex items-center gap-1 rounded-full border border-slate-200/80 bg-white px-2.5 py-1 text-[11px] font-medium text-slate-600 transition hover:border-indigo-300 hover:text-indigo-600 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300 dark:hover:border-indigo-500" data-prompt="Help me organize this personal goal: " data-prompt-km="ជួយខ្ញុំរៀបចំគោលដៅផ្ទាល់ខ្លួននេះ៖ ">
                <span>🌱</span> <span data-i18n="ai_personal_plan">Personal Plan</span>
            </button>
            <button type="button" class="ai-quick-btn shrink-0 inline-flex items-center gap-1 rounded-full border border-slate-200/80 bg-white px-2.5 py-1 text-[11px] font-medium text-slate-600 transition hover:border-indigo-300 hover:text-indigo-600 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300 dark:hover:border-indigo-500" data-prompt="create task: " data-prompt-km="បង្កើតកិច្ចការ៖ ">
                <span>➕</span> <span data-i18n="ai_new_task">New Task</span>
            </button>
            <button type="button" class="ai-quick-btn shrink-0 inline-flex items-center gap-1 rounded-full border border-slate-200/80 bg-white px-2.5 py-1 text-[11px] font-medium text-slate-600 transition hover:border-indigo-300 hover:text-indigo-600 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300 dark:hover:border-indigo-500" data-prompt="breakdown: " data-prompt-km="បំបែក៖ ">
                <span>📋</span> <span data-i18n="ai_breakdown">Breakdown</span>
            </button>
        </div>

        {{-- Input Footer Form --}}
        <div id="ai-chat-composer" class="border-t border-slate-100 bg-white p-3 dark:border-slate-800 dark:bg-slate-900">
            <form id="ai-chat-form" class="flex items-center gap-2">
                <div class="relative flex-1 flex items-center">
                    <input
                        type="text"
                        id="ai-chat-input"
                        placeholder="Ask Nova about work, learning, life, or anything else..."
                        data-i18n-placeholder="ai_ask_placeholder"
                        class="h-10 w-full rounded-2xl border border-slate-200 bg-slate-50/80 pl-3.5 pr-8 text-[16px] sm:text-xs text-slate-800 outline-none transition placeholder:text-slate-400 focus:border-indigo-500 focus:bg-white focus:ring-2 focus:ring-indigo-100 dark:border-slate-700 dark:bg-slate-800 dark:text-white dark:focus:ring-indigo-900/30"
                        autocomplete="off"
                    >
                    <span class="pointer-events-none absolute right-3 text-slate-400">
                        <kbd class="text-[9.5px] font-sans text-slate-400 border border-slate-200 rounded px-1 py-0.5 dark:border-slate-700">↵</kbd>
                    </span>
                </div>
                <button
                    type="submit"
                    id="ai-chat-send-btn"
                    class="inline-flex h-10 w-10 shrink-0 items-center justify-center rounded-2xl bg-indigo-600 text-white shadow-sm transition hover:bg-indigo-700 active:scale-95 disabled:opacity-50"
                    aria-label="Send message"
                >
                    <svg viewBox="0 0 24 24" class="h-4 w-4" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round">
                        <line x1="22" y1="2" x2="11" y2="13"></line>
                        <polygon points="22 2 15 22 11 13 2 9 22 2"></polygon>
                    </svg>
                </button>
            </form>
            <div class="mt-2 flex items-center justify-between px-1 text-[10px] text-slate-400">
                <span>Shift+A to toggle</span>
                <span class="font-medium text-slate-500 dark:text-slate-400">Nova • Powered by Gemini</span>
            </div>
        </div>
    </div>

    {{-- Confetti canvas for celebrations --}}
    <canvas id="confetti-canvas"></canvas>
    @endauth

</body>

</html>
