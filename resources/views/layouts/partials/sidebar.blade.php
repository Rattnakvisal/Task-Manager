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
