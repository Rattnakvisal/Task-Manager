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

    @include('layouts.partials.loading-skeleton')

    <div class="app-shell min-h-screen lg:grid lg:grid-cols-[260px_minmax(0,1fr)]" data-app-shell>

    @include('layouts.partials.sidebar')

        {{-- =========================================================
        MAIN APPLICATION AREA
    ========================================================== --}}
        <div class="min-w-0 lg:col-start-2">

    @include('layouts.partials.header')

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
    @include('layouts.partials.create-task-modal')

    @include('layouts.partials.edit-task-modal')

    @include('layouts.partials.command-palette')

    @include('layouts.partials.nova-chat')

    {{-- Confetti canvas for celebrations --}}
    <canvas id="confetti-canvas"></canvas>
    @endauth

</body>

</html>
