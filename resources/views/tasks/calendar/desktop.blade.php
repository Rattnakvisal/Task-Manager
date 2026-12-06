        {{-- ====================================================================
            ====================================================================
            2. DESKTOP WORKSPACE (FULL MODERN DESKTOP EXPERIENCE)
            ====================================================================
            ==================================================================== --}}
        <div id="desktop-experience-wrapper" class="hidden md:block space-y-6">

            {{-- =========================================================
                HERO HEADER & NAVIGATION CONTROLS
            ========================================================== --}}
            <section class="relative overflow-hidden rounded-3xl border border-slate-200/80 bg-white p-6 sm:p-8 shadow-sm dark:border-slate-800 dark:bg-slate-900 transition-colors duration-200">
                <div class="pointer-events-none absolute -right-24 -top-24 h-72 w-72 rounded-full bg-blue-100/50 blur-3xl dark:bg-blue-900/20"></div>
                <div class="pointer-events-none absolute right-52 top-10 h-36 w-36 rounded-full bg-indigo-100/50 blur-3xl dark:bg-indigo-900/20"></div>

                <div class="relative flex flex-col gap-6 lg:flex-row lg:items-center lg:justify-between">
                    <div>
                        <div class="mb-3 flex flex-wrap items-center gap-2">
                            <span class="inline-flex items-center gap-2 rounded-full bg-blue-50 px-3 py-1.5 text-xs font-bold text-blue-700 dark:bg-blue-950/70 dark:text-blue-400">
                                <span class="h-2 w-2 rounded-full bg-blue-500 animate-ping"></span>
                                <span data-i18n="calendar">Interactive Schedule</span>
                            </span>
                            <span class="rounded-full bg-slate-100 px-3 py-1 text-xs font-semibold text-slate-700 dark:bg-slate-800 dark:text-slate-300">
                                {{ $calendarMonth->format('F Y') }}
                            </span>
                            @if ($overdueCount > 0)
                                <span class="inline-flex items-center gap-1.5 rounded-full bg-rose-50 px-2.5 py-1 text-xs font-bold text-rose-700 dark:bg-rose-950/60 dark:text-rose-400 ring-1 ring-rose-500/20 animate-pulse">
                                    <span class="h-1.5 w-1.5 rounded-full bg-rose-500"></span>
                                    <span>{{ $overdueCount }} Overdue</span>
                                </span>
                            @endif
                        </div>

                        <h1 class="text-3xl font-extrabold tracking-tight text-slate-950 sm:text-4xl dark:text-white" data-i18n="calendar">
                            Calendar & Schedule
                        </h1>

                        <p class="mt-2 max-w-xl text-sm leading-6 text-slate-500 sm:text-base dark:text-slate-400" data-i18n="next_deadlines">
                            Plan workload, visualize deadlines, and drag & drop tasks across your calendar timeline.
                        </p>
                    </div>

                    <div class="flex flex-wrap items-center gap-3">
                        {{-- Month Navigator --}}
                        <div class="relative flex items-center rounded-2xl border border-slate-200 bg-white p-1 shadow-xs dark:border-slate-700 dark:bg-slate-800">
                            <a href="{{ route('calendar', ['month' => $prevMonth->format('Y-m')]) }}"
                               class="flex h-10 w-10 items-center justify-center rounded-xl text-slate-600 hover:bg-slate-100 hover:text-slate-900 dark:text-slate-300 dark:hover:bg-slate-700 transition"
                               title="Previous Month (Alt + ←)">
                                <svg class="h-4 w-4" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2.5"><path stroke-linecap="round" stroke-linejoin="round" d="M15 19l-7-7 7-7" /></svg>
                            </a>

                            {{-- Month picker dropdown trigger --}}
                            <button type="button" id="month-picker-toggle"
                                    class="flex items-center gap-1.5 px-3 py-1.5 text-xs font-extrabold text-slate-800 hover:text-blue-600 dark:text-slate-200 dark:hover:text-blue-400 transition rounded-lg hover:bg-slate-50 dark:hover:bg-slate-750">
                                <span>{{ $calendarMonth->format('M Y') }}</span>
                                <svg class="h-3 w-3 opacity-60" fill="none" viewBox="0 0 24 24" stroke="currentColor"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M19 9l-7 7-7-7" /></svg>
                            </button>

                            <a href="{{ route('calendar', ['month' => $nextMonth->format('Y-m')]) }}"
                               class="flex h-10 w-10 items-center justify-center rounded-xl text-slate-600 hover:bg-slate-100 hover:text-slate-900 dark:text-slate-300 dark:hover:bg-slate-700 transition"
                               title="Next Month (Alt + →)">
                                <svg class="h-4 w-4" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2.5"><path stroke-linecap="round" stroke-linejoin="round" d="M9 5l7 7-7 7" /></svg>
                            </a>

                            {{-- Month / Year Quick Jump Popover --}}
                            <div id="month-picker-popover" class="hidden absolute top-full left-0 mt-2 z-40 w-64 rounded-2xl border border-slate-200 bg-white p-4 shadow-xl dark:border-slate-700 dark:bg-slate-850">
                                <div class="flex items-center justify-between pb-3 border-b border-slate-100 dark:border-slate-800">
                                    <span class="text-xs font-bold text-slate-400">Select Month & Year</span>
                                    <div class="flex items-center gap-1">
                                        <button type="button" id="picker-prev-year" class="p-1 text-slate-400 hover:text-slate-700 dark:hover:text-white rounded">
                                            <svg class="h-3.5 w-3.5" fill="none" viewBox="0 0 24 24" stroke="currentColor"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M15 19l-7-7 7-7" /></svg>
                                        </button>
                                        <span id="picker-year-label" class="text-xs font-bold text-slate-900 dark:text-white px-1">{{ $calendarMonth->format('Y') }}</span>
                                        <button type="button" id="picker-next-year" class="p-1 text-slate-400 hover:text-slate-700 dark:hover:text-white rounded">
                                            <svg class="h-3.5 w-3.5" fill="none" viewBox="0 0 24 24" stroke="currentColor"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M9 5l7 7-7 7" /></svg>
                                        </button>
                                    </div>
                                </div>
                                <div class="mt-3 grid grid-cols-3 gap-1.5 text-center text-xs">
                                    @foreach (['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'] as $mIndex => $mName)
                                        @php $mPad = str_pad($mIndex + 1, 2, '0', STR_PAD_LEFT); @endphp
                                        <button type="button" data-picker-month="{{ $mPad }}"
                                            class="picker-month-btn rounded-xl py-2 font-semibold transition {{ $calendarMonth->format('m') === $mPad ? 'bg-blue-600 text-white font-bold shadow-xs' : 'text-slate-700 hover:bg-slate-100 dark:text-slate-300 dark:hover:bg-slate-800' }}">
                                            {{ $mName }}
                                        </button>
                                    @endforeach
                                </div>
                            </div>
                        </div>

                        {{-- Today Jump Button --}}
                        <button type="button" id="jump-today-btn"
                            class="inline-flex h-11 items-center justify-center gap-1.5 rounded-2xl border border-slate-200 bg-white px-4 text-xs font-bold text-slate-700 shadow-xs transition hover:bg-slate-50 hover:text-blue-600 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-200 dark:hover:bg-slate-750 dark:hover:text-blue-400"
                            title="Jump to Today (Key: T)">
                            <span class="h-2 w-2 rounded-full bg-blue-500"></span>
                            <span>Today</span>
                        </button>

                        {{-- View Mode Switcher (Month / Week / Agenda) --}}
                        <div class="flex items-center rounded-2xl border border-slate-200 bg-slate-50/80 p-1 dark:border-slate-700 dark:bg-slate-800">
                            <button type="button" data-calendar-view="month"
                                class="cal-view-btn flex items-center gap-1.5 rounded-xl px-3.5 py-2 text-xs font-bold transition bg-white text-blue-600 shadow-xs dark:bg-slate-900 dark:text-blue-400"
                                title="Month View (Key: M)">
                                <x-icon name="grid" class="h-3.5 w-3.5" />
                                <span>Month</span>
                            </button>
                            <button type="button" data-calendar-view="week"
                                class="cal-view-btn flex items-center gap-1.5 rounded-xl px-3.5 py-2 text-xs font-bold transition text-slate-500 hover:text-slate-800 dark:text-slate-400 dark:hover:text-white"
                                title="Week View (Key: W)">
                                <x-icon name="columns" class="h-3.5 w-3.5" />
                                <span>Week</span>
                            </button>
                            <button type="button" data-calendar-view="agenda"
                                class="cal-view-btn flex items-center gap-1.5 rounded-xl px-3.5 py-2 text-xs font-bold transition text-slate-500 hover:text-slate-800 dark:text-slate-400 dark:hover:text-white"
                                title="Agenda View (Key: A)">
                                <x-icon name="list" class="h-3.5 w-3.5" />
                                <span>Agenda</span>
                            </button>
                        </div>

                        {{-- Kanban shortcut --}}
                        <a href="{{ route('tasks.index') }}"
                            class="inline-flex h-11 items-center justify-center gap-2 rounded-2xl border border-slate-200 bg-white px-4 text-xs font-bold text-slate-700 shadow-xs transition hover:bg-slate-50 hover:text-slate-900 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-200 dark:hover:bg-slate-700">
                            <x-icon name="kanban" class="h-4 w-4" />
                            <span data-i18n="my_tasks">Kanban</span>
                        </a>

                        {{-- Add Task Modal Trigger --}}
                        <button type="button" data-open-task-modal id="header-add-task-btn"
                            class="inline-flex h-11 items-center justify-center gap-2 rounded-2xl bg-blue-600 px-5 text-xs font-bold text-white shadow-md shadow-blue-600/20 transition duration-200 hover:-translate-y-0.5 hover:bg-blue-700 active:translate-y-0">
                            <x-icon name="plus" class="h-4 w-4" />
                            <span data-i18n="new_task">Add Task</span>
                        </button>
                    </div>
                </div>

                {{-- Metric Summary Badges --}}
                <div class="mt-6 pt-6 border-t border-slate-100 dark:border-slate-800 grid grid-cols-2 gap-3 sm:grid-cols-5">
                    <button type="button" data-filter-status="all" class="metric-card text-left rounded-2xl bg-slate-50/70 p-3.5 dark:bg-slate-800/40 border border-slate-100 dark:border-slate-800/60 hover:border-slate-300 dark:hover:border-slate-700 transition">
                        <span class="text-xs font-medium text-slate-400">Total Tasks</span>
                        <p class="mt-1 text-2xl font-black text-slate-900 dark:text-white">{{ $totalCount }}</p>
                    </button>
                    <div class="metric-card rounded-2xl bg-blue-50/70 p-3.5 dark:bg-blue-950/30 border border-blue-100/60 dark:border-blue-900/40">
                        <span class="text-xs font-medium text-blue-600 dark:text-blue-400">{{ $monthTaskCount }} scheduled in {{ $calendarMonth->format('M') }}</span>
                        <p class="mt-1 text-2xl font-black text-blue-700 dark:text-blue-300">{{ $scheduledCount }}</p>
                    </div>
                    <button type="button" id="stat-due-today-btn" class="metric-card text-left rounded-2xl bg-emerald-50/70 p-3.5 dark:bg-emerald-950/30 border border-emerald-100/60 dark:border-emerald-900/40 hover:ring-2 hover:ring-emerald-400/40 transition">
                        <span class="text-xs font-medium text-emerald-600 dark:text-emerald-400">Due Today</span>
                        <p class="mt-1 text-2xl font-black text-emerald-700 dark:text-emerald-300">{{ $todayCount }}</p>
                    </button>
                    <button type="button" id="stat-overdue-btn" class="metric-card text-left rounded-2xl {{ $overdueCount > 0 ? 'bg-rose-50/80 dark:bg-rose-950/40 border-rose-200 dark:border-rose-900/50 hover:ring-2 hover:ring-rose-400/40' : 'bg-slate-50/70 dark:bg-slate-800/40 border-slate-100 dark:border-slate-800/60' }} p-3.5 border transition">
                        <span class="text-xs font-medium {{ $overdueCount > 0 ? 'text-rose-600 dark:text-rose-400' : 'text-slate-400' }}">Overdue Tasks</span>
                        <p class="mt-1 text-2xl font-black {{ $overdueCount > 0 ? 'text-rose-600 dark:text-rose-300' : 'text-slate-700 dark:text-slate-400' }}">{{ $overdueCount }}</p>
                    </button>
                    <button type="button" id="stat-backlog-btn" class="metric-card text-left col-span-2 sm:col-span-1 rounded-2xl bg-amber-50/70 p-3.5 dark:bg-amber-950/30 border border-amber-100/60 dark:border-amber-900/40 hover:ring-2 hover:ring-amber-400/40 transition">
                        <span class="text-xs font-medium text-amber-600 dark:text-amber-400">Unscheduled</span>
                        <p class="mt-1 text-2xl font-black text-amber-700 dark:text-amber-300">{{ $unscheduledCount }}</p>
                    </button>
                </div>
            </section>

            {{-- =========================================================
                FILTER & SEARCH TOOLBAR
            ========================================================== --}}
            <section class="rounded-2xl border border-slate-200/80 bg-white p-4 shadow-xs dark:border-slate-800 dark:bg-slate-900 transition-colors">
                <div class="flex flex-col gap-3 lg:flex-row lg:items-center lg:justify-between">
                    {{-- Live Search input --}}
                    <div class="relative flex-1 max-w-md">
                        <div class="pointer-events-none absolute inset-y-0 left-0 flex items-center pl-3.5 text-slate-400">
                            <svg class="h-4 w-4" fill="none" viewBox="0 0 24 24" stroke="currentColor"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M21 21l-6-6m2-5a7 7 0 11-14 0 7 7 0 0114 0z" /></svg>
                        </div>
                        <input type="text" id="calendar-search-input"
                            placeholder="Search tasks on calendar by title or tag..."
                            class="h-10 w-full rounded-xl border border-slate-200 bg-slate-50/60 pl-10 pr-4 text-xs font-medium text-slate-900 outline-none transition placeholder:text-slate-400 focus:border-blue-500 focus:bg-white focus:ring-2 focus:ring-blue-100 dark:border-slate-700 dark:bg-slate-800 dark:text-white dark:focus:ring-blue-900/40">
                    </div>

                    {{-- Filter Selectors --}}
                    <div class="flex flex-wrap items-center gap-2">
                        {{-- Priority filter --}}
                        <select id="filter-priority-select" class="h-10 rounded-xl border border-slate-200 bg-white px-3 text-xs font-semibold text-slate-700 outline-none transition hover:border-slate-300 focus:border-blue-500 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300">
                            <option value="">Priority: All</option>
                            <option value="high">🔴 High Priority</option>
                            <option value="medium">🟡 Medium Priority</option>
                            <option value="low">🟢 Low Priority</option>
                        </select>

                        {{-- Status filter --}}
                        <select id="filter-status-select" class="h-10 rounded-xl border border-slate-200 bg-white px-3 text-xs font-semibold text-slate-700 outline-none transition hover:border-slate-300 focus:border-blue-500 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300">
                            <option value="">Status: All</option>
                            <option value="pending">⏳ Pending</option>
                            <option value="in_progress">🔄 In Progress</option>
                            <option value="completed">✅ Completed</option>
                        </select>

                        {{-- Category filter --}}
                        @if ($allCategories->isNotEmpty())
                            <select id="filter-category-select" class="h-10 rounded-xl border border-slate-200 bg-white px-3 text-xs font-semibold text-slate-700 outline-none transition hover:border-slate-300 focus:border-blue-500 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300">
                                <option value="">Category: All</option>
                                @foreach ($allCategories as $cat)
                                    <option value="{{ $cat }}">{{ $cat }}</option>
                                @endforeach
                            </select>
                        @endif

                        {{-- Reset filter button --}}
                        <button type="button" id="clear-filters-btn" class="hidden h-10 items-center gap-1.5 rounded-xl border border-rose-200 bg-rose-50 px-3 text-xs font-bold text-rose-700 hover:bg-rose-100 dark:border-rose-900/60 dark:bg-rose-950/40 dark:text-rose-300 transition">
                            <x-icon name="x" class="h-3 w-3" />
                            <span>Clear</span>
                        </button>
                    </div>
                </div>
            </section>

            {{-- =========================================================
                MAIN CALENDAR WORKSPACE (GRID / WEEK / AGENDA + SIDE PANEL)
            ========================================================== --}}
            <div class="grid gap-6 xl:grid-cols-[minmax(0,1fr)_380px]">

                <div class="space-y-6">

                    {{-- VIEW 1: MONTH GRID VIEW --}}
                    <section id="month-view-container" class="cal-view-panel rounded-3xl border border-slate-200/80 bg-white p-5 sm:p-6 shadow-sm dark:border-slate-800 dark:bg-slate-900 transition-colors duration-200">
                        <div class="flex items-center justify-between mb-4">
                            <div class="flex items-center gap-2.5">
                                <span class="flex h-8 w-8 items-center justify-center rounded-xl bg-blue-50 text-blue-600 dark:bg-blue-950 dark:text-blue-400">
                                    <x-icon name="calendar" class="h-4 w-4" />
                                </span>
                                <h2 class="text-base font-bold text-slate-900 dark:text-white">
                                    {{ $calendarMonth->format('F Y') }}
                                </h2>
                            </div>
                            <div class="flex items-center gap-2 text-xs text-slate-400">
                                <span>Tip: Drag tasks to reschedule · Click cell to inspect</span>
                            </div>
                        </div>

                        {{-- Day of Week Headers --}}
                        <div class="grid grid-cols-7 gap-1.5 text-center text-xs font-extrabold uppercase tracking-wider text-slate-400 mb-2">
                            <div class="py-1">Mon</div>
                            <div class="py-1">Tue</div>
                            <div class="py-1">Wed</div>
                            <div class="py-1">Thu</div>
                            <div class="py-1">Fri</div>
                            <div class="py-1 text-indigo-600 dark:text-indigo-400">Sat</div>
                            <div class="py-1 text-indigo-600 dark:text-indigo-400">Sun</div>
                        </div>

                        {{-- Calendar Month Grid Cells --}}
                        <div class="grid grid-cols-7 gap-1.5 sm:gap-2" id="month-cells-grid">
                            {{-- 1. Leading days from previous month --}}
                            @for ($i = $startDayOfWeek; $i > 0; $i--)
                                @php
                                    $prevDayNum = $prevMonthDays - $i + 1;
                                    $prevDateObj = $prevMonth->copy()->day($prevDayNum);
                                    $prevDateStr = $prevDateObj->toDateString();
                                @endphp
                                <div data-calendar-date="{{ $prevDateStr }}"
                                     class="month-cell group min-h-[92px] sm:min-h-[120px] rounded-2xl border border-slate-100/60 bg-slate-50/30 p-2 opacity-50 dark:border-slate-800/40 dark:bg-slate-850/20 transition hover:opacity-80">
                                    <span class="text-xs font-semibold text-slate-400">{{ $prevDayNum }}</span>
                                </div>
                            @endfor

                            {{-- 2. Days of current month --}}
                            @for ($day = 1; $day <= $daysInMonth; $day++)
                                @php
                                    $dayDate = $calendarMonth->copy()->day($day);
                                    $dateStr = $dayDate->toDateString();
                                    $isToday = $dayDate->isToday();
                                    $dayTasks = $groupedTasks->get($dateStr, collect());
                                    $hasTasks = $dayTasks->isNotEmpty();
                                    $isWeekend = in_array($dayDate->dayOfWeekIso, [6, 7]);
                                @endphp

                                <div data-calendar-date="{{ $dateStr }}"
                                     class="month-cell group relative min-h-[92px] sm:min-h-[120px] rounded-2xl border p-2 sm:p-2.5 transition-all duration-200 flex flex-col justify-between cursor-pointer
                                            {{ $isToday ? 'border-blue-500 bg-blue-50/40 shadow-xs dark:bg-blue-950/30 dark:border-blue-500' : 'border-slate-100 bg-white hover:border-slate-300 hover:shadow-xs dark:border-slate-800/80 dark:bg-slate-850/60 dark:hover:border-slate-700' }}
                                            {{ $isWeekend && !$isToday ? 'bg-slate-50/30 dark:bg-slate-850/30' : '' }}"
                                     title="Click to inspect agenda for {{ $dayDate->format('M d') }}">

                                    {{-- Cell Header: Day number + Add button + Counter --}}
                                    <div class="flex items-center justify-between pointer-events-auto">
                                        <span class="day-number flex h-6 w-6 items-center justify-center rounded-lg text-xs font-extrabold transition
                                                     {{ $isToday ? 'bg-blue-600 text-white shadow-xs' : 'text-slate-700 group-hover:text-slate-900 dark:text-slate-300 dark:group-hover:text-white' }}">
                                            {{ $day }}
                                        </span>

                                        <div class="flex items-center gap-1">
                                            {{-- Quick Add Task for this day --}}
                                            <button type="button"
                                                    data-add-task-date="{{ $dateStr }}"
                                                    class="opacity-0 group-hover:opacity-100 flex h-6 w-6 items-center justify-center rounded-lg bg-slate-100 text-slate-600 hover:bg-blue-600 hover:text-white dark:bg-slate-800 dark:text-slate-300 dark:hover:bg-blue-600 transition"
                                                    title="Create task for {{ $dayDate->format('M d, Y') }}">
                                                <svg class="h-3 w-3" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2.5"><path stroke-linecap="round" stroke-linejoin="round" d="M12 4v16m8-8H4" /></svg>
                                            </button>

                                            @if ($hasTasks)
                                                <span class="rounded-full bg-blue-100 px-1.5 py-0.5 text-[10px] font-bold text-blue-700 dark:bg-blue-900/80 dark:text-blue-300">
                                                    {{ $dayTasks->count() }}
                                                </span>
                                            @endif
                                        </div>
                                    </div>

                                    {{-- Task Chips Container --}}
                                    <div class="mt-1.5 space-y-1 flex-1 overflow-hidden" data-day-tasks-container="{{ $dateStr }}">
                                        @foreach ($dayTasks->take(3) as $task)
                                            <div draggable="true"
                                                 data-task-id="{{ $task->id }}"
                                                 data-preview-task-id="{{ $task->id }}"
                                                 data-task-priority="{{ $task->priority }}"
                                                 data-task-status="{{ $task->status }}"
                                                 data-task-category="{{ $task->category }}"
                                                 class="task-chip hidden sm:flex items-center gap-1.5 truncate rounded-lg px-2 py-1 text-[11px] font-semibold border transition duration-150 cursor-grab active:cursor-grabbing hover:shadow-xs
                                                        {{ $task->status === 'completed' ? 'border-emerald-200 bg-emerald-50 text-emerald-700 line-through dark:border-emerald-900/40 dark:bg-emerald-950/40 dark:text-emerald-400' : 'border-slate-200/70 bg-slate-50 text-slate-800 hover:border-slate-300 dark:border-slate-750 dark:bg-slate-800 dark:text-slate-200' }}"
                                                 title="{{ $task->title }} ({{ ucfirst($task->priority) }} Priority)">
                                                <span class="h-1.5 w-1.5 rounded-full shrink-0 {{ $task->priority === 'high' ? 'bg-rose-500' : ($task->priority === 'medium' ? 'bg-amber-500' : 'bg-emerald-500') }}"></span>
                                                <span class="truncate">{{ $task->title }}</span>
                                            </div>
                                        @endforeach

                                        @if ($dayTasks->count() > 3)
                                            <button type="button" data-select-calendar-date="{{ $dateStr }}" class="hidden sm:block text-[10px] font-bold text-blue-600 dark:text-blue-400 px-1 hover:underline">
                                                +{{ $dayTasks->count() - 3 }} more
                                            </button>
                                        @endif
                                    </div>
                                </div>
                            @endfor

                            {{-- 3. Trailing days from next month --}}
                            @for ($j = 1; $j <= $trailingDaysCount; $j++)
                                @php
                                    $nextDateObj = $nextMonth->copy()->day($j);
                                    $nextDateStr = $nextDateObj->toDateString();
                                @endphp
                                <div data-calendar-date="{{ $nextDateStr }}"
                                     class="month-cell group min-h-[92px] sm:min-h-[120px] rounded-2xl border border-slate-100/60 bg-slate-50/30 p-2 opacity-50 dark:border-slate-800/40 dark:bg-slate-850/20 transition hover:opacity-80">
                                    <span class="text-xs font-semibold text-slate-400">{{ $j }}</span>
                                </div>
                            @endfor
                        </div>
                    </section>


                    {{-- VIEW 2: WEEK SCHEDULE BOARD VIEW --}}
                    <section id="week-view-container" class="cal-view-panel hidden rounded-3xl border border-slate-200/80 bg-white p-5 sm:p-6 shadow-sm dark:border-slate-800 dark:bg-slate-900 transition-colors duration-200">
                        <div class="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-3 mb-5">
                            <div class="flex items-center gap-3">
                                <span class="flex h-8 w-8 items-center justify-center rounded-xl bg-blue-50 text-blue-600 dark:bg-blue-950 dark:text-blue-400">
                                    <x-icon name="columns" class="h-4 w-4" />
                                </span>
                                <div>
                                    <h2 class="text-base font-bold text-slate-900 dark:text-white" id="week-view-range-label">
                                        Week Schedule
                                    </h2>
                                    <p class="text-xs text-slate-400">7-day workload distribution & drag to reorganize</p>
                                </div>
                            </div>

                            <div class="flex items-center gap-2">
                                <button type="button" id="week-prev-btn" class="flex h-9 w-9 items-center justify-center rounded-xl border border-slate-200 bg-white text-slate-600 hover:bg-slate-50 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300">
                                    <svg class="h-4 w-4" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2.5"><path stroke-linecap="round" stroke-linejoin="round" d="M15 19l-7-7 7-7" /></svg>
                                </button>
                                <button type="button" id="week-today-btn" class="px-3 py-1.5 text-xs font-bold rounded-xl border border-slate-200 bg-white text-slate-700 hover:bg-slate-50 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-200">
                                    This Week
                                </button>
                                <button type="button" id="week-next-btn" class="flex h-9 w-9 items-center justify-center rounded-xl border border-slate-200 bg-white text-slate-600 hover:bg-slate-50 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300">
                                    <svg class="h-4 w-4" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2.5"><path stroke-linecap="round" stroke-linejoin="round" d="M9 5l7 7-7 7" /></svg>
                                </button>
                            </div>
                        </div>

                        {{-- 7 Week Columns --}}
                        <div class="grid grid-cols-1 md:grid-cols-7 gap-3" id="week-columns-grid">
                            {{-- Injected dynamically by JavaScript --}}
                        </div>
                    </section>


                    {{-- VIEW 3: AGENDA TIMELINE VIEW --}}
                    <section id="agenda-view-container" class="cal-view-panel hidden overflow-hidden rounded-3xl border border-slate-200/80 bg-white shadow-sm dark:border-slate-800 dark:bg-slate-900 transition-colors duration-200">
                        <div class="flex items-center justify-between border-b border-slate-100 px-6 py-5 dark:border-slate-800">
                            <div class="flex items-center gap-3">
                                <span class="flex h-10 w-10 items-center justify-center rounded-xl bg-blue-50 text-blue-600 dark:bg-blue-950/60 dark:text-blue-400">
                                    <x-icon name="list" class="h-5 w-5" />
                                </span>
                                <div>
                                    <h2 class="font-bold text-slate-950 dark:text-white">Agenda Timeline</h2>
                                    <p class="text-xs text-slate-500 dark:text-slate-400">All scheduled tasks ordered chronologically</p>
                                </div>
                            </div>
                            <span class="rounded-full bg-slate-100 px-3 py-1 text-xs font-bold text-slate-600 dark:bg-slate-800 dark:text-slate-300" id="agenda-total-counter">
                                {{ $scheduledCount }} Tasks
                            </span>
                        </div>

                        <div class="divide-y divide-slate-100 dark:divide-slate-800" id="agenda-groups-list">
                            @forelse ($groupedTasks as $date => $tasks)
                                @php
                                    $calendarDate = \Carbon\Carbon::parse($date);
                                    $isToday = $calendarDate->isToday();
                                    $isPast = $calendarDate->isPast() && !$calendarDate->isToday();
                                    $dateTone = $isToday
                                        ? 'bg-blue-600 text-white shadow-md shadow-blue-600/20'
                                        : ($isPast ? 'bg-rose-500 text-white shadow-md shadow-rose-500/20' : 'bg-slate-100 text-slate-700 dark:bg-slate-800 dark:text-slate-300');
                                @endphp

                                <div id="date-{{ $date }}" data-agenda-date="{{ $date }}" class="agenda-date-group scroll-mt-24 p-6 transition hover:bg-slate-50/40 dark:hover:bg-slate-850/40">
                                    <div class="mb-4 flex items-center justify-between">
                                        <div class="flex items-center gap-3">
                                            <div class="flex h-12 w-12 shrink-0 flex-col items-center justify-center rounded-2xl {{ $dateTone }}">
                                                <span class="text-[9px] font-bold uppercase tracking-wider">{{ $calendarDate->format('M') }}</span>
                                                <span class="text-base font-extrabold leading-none">{{ $calendarDate->format('d') }}</span>
                                            </div>
                                            <div>
                                                <div class="flex items-center gap-2">
                                                    <h3 class="font-bold text-slate-900 dark:text-white">{{ $calendarDate->format('l') }}</h3>
                                                    @if ($isToday)
                                                        <span class="rounded-full bg-blue-100 px-2 py-0.5 text-[10px] font-bold text-blue-700 dark:bg-blue-950 dark:text-blue-300">Today</span>
                                                    @elseif ($isPast)
                                                        <span class="rounded-full bg-rose-100 px-2 py-0.5 text-[10px] font-bold text-rose-700 dark:bg-rose-950 dark:text-rose-400">Overdue</span>
                                                    @endif
                                                </div>
                                                <p class="text-xs text-slate-400">{{ $calendarDate->format('F d, Y') }} · {{ $tasks->count() }} {{ Str::plural('task', $tasks->count()) }}</p>
                                            </div>
                                        </div>

                                        <button type="button" data-add-task-date="{{ $date }}" class="inline-flex items-center gap-1.5 rounded-xl border border-slate-200 bg-white px-3 py-1.5 text-xs font-semibold text-slate-700 hover:bg-slate-50 hover:text-blue-600 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300 dark:hover:bg-slate-700 transition">
                                            <x-icon name="plus" class="h-3.5 w-3.5" />
                                            <span>Add</span>
                                        </button>
                                    </div>

                                    <div class="space-y-3">
                                        @foreach ($tasks as $task)
                                            <div data-agenda-task-id="{{ $task->id }}"
                                                 class="agenda-task-card group relative flex flex-col gap-3 rounded-2xl border border-slate-200/70 bg-white p-4 transition-all duration-200 hover:-translate-y-0.5 hover:border-slate-300 hover:shadow-md sm:flex-row sm:items-center sm:justify-between dark:border-slate-800 dark:bg-slate-850 dark:hover:border-slate-700">
                                                <div class="flex items-start gap-3 min-w-0">
                                                    <button type="button"
                                                            data-toggle-task-id="{{ $task->id }}"
                                                            class="toggle-status-btn mt-0.5 flex h-6 w-6 shrink-0 items-center justify-center rounded-lg border transition {{ $task->status === 'completed' ? 'bg-emerald-500 border-emerald-500 text-white' : 'border-slate-300 dark:border-slate-700 text-transparent hover:text-slate-400 hover:border-slate-400' }}">
                                                        <x-icon name="check" class="h-3.5 w-3.5" />
                                                    </button>

                                                    <div class="min-w-0 flex-1">
                                                        <div class="flex flex-wrap items-center gap-2">
                                                            <button type="button" data-preview-task-id="{{ $task->id }}"
                                                               class="task-title-btn text-left font-bold text-sm text-slate-900 dark:text-white hover:text-blue-600 transition {{ $task->status === 'completed' ? 'line-through text-slate-400 dark:text-slate-500' : '' }}">
                                                                {{ $task->title }}
                                                            </button>

                                                            @if ($task->priority === 'high')
                                                                <span class="rounded-full bg-rose-50 px-2 py-0.5 text-[10px] font-bold text-rose-600 dark:bg-rose-950/60 dark:text-rose-400 ring-1 ring-rose-500/20">High</span>
                                                            @elseif ($task->priority === 'medium')
                                                                <span class="rounded-full bg-amber-50 px-2 py-0.5 text-[10px] font-bold text-amber-600 dark:bg-amber-950/60 dark:text-amber-400 ring-1 ring-amber-500/20">Medium</span>
                                                            @endif

                                                            @if ($task->category)
                                                                <span class="rounded-full bg-slate-100 px-2 py-0.5 text-[10px] font-semibold text-slate-600 dark:bg-slate-700 dark:text-slate-300">
                                                                    {{ $task->category }}
                                                                </span>
                                                            @endif

                                                            @if ($task->subtasks_count > 0)
                                                                <span class="inline-flex items-center gap-1 rounded-full bg-slate-100 px-2 py-0.5 text-[10px] font-semibold text-slate-600 dark:bg-slate-800 dark:text-slate-400">
                                                                    <x-icon name="check-circle" class="h-3 w-3" />
                                                                    <span data-agenda-checklist-progress>{{ $task->completed_subtasks_count }}/{{ $task->subtasks_count }}</span>
                                                                </span>
                                                            @endif
                                                        </div>

                                                        @if ($task->description)
                                                            <p class="mt-1 text-xs text-slate-500 dark:text-slate-400 line-clamp-1">
                                                                {{ $task->description }}
                                                            </p>
                                                        @endif
                                                    </div>
                                                </div>

                                                <div class="flex items-center gap-2 shrink-0 self-end sm:self-center">
                                                    <button type="button"
                                                            data-preview-task-id="{{ $task->id }}"
                                                            class="rounded-lg p-1.5 text-slate-400 hover:bg-slate-100 hover:text-slate-700 dark:hover:bg-slate-800 dark:hover:text-slate-200 transition"
                                                            title="Quick Preview">
                                                        <x-icon name="eye" class="h-4 w-4" />
                                                    </button>
                                                    <a href="{{ route('tasks.edit', $task) }}"
                                                       data-edit-task-id="{{ $task->id }}"
                                                       class="rounded-lg p-1.5 text-slate-400 hover:bg-slate-100 hover:text-slate-700 dark:hover:bg-slate-800 dark:hover:text-slate-200 transition"
                                                       title="Edit Task">
                                                        <x-icon name="edit" class="h-4 w-4" />
                                                    </a>
                                                </div>
                                            </div>
                                        @endforeach
                                    </div>
                                </div>
                            @empty
                                <div class="p-12 text-center">
                                    <span class="mx-auto flex h-12 w-12 items-center justify-center rounded-2xl bg-blue-50 text-blue-600 dark:bg-blue-950 dark:text-blue-400">
                                        <x-icon name="calendar" class="h-6 w-6" />
                                    </span>
                                    <h3 class="mt-4 text-base font-bold text-slate-900 dark:text-white">No scheduled tasks yet</h3>
                                    <p class="mt-1 text-xs text-slate-500 dark:text-slate-400">Add due dates to your tasks to see them organized on the calendar timeline.</p>
                                    <button type="button" data-open-task-modal class="mt-4 inline-flex items-center gap-1.5 rounded-xl bg-blue-600 px-4 py-2 text-xs font-bold text-white shadow-sm hover:bg-blue-700 transition">
                                        <x-icon name="plus" class="h-3.5 w-3.5" />
                                        <span>Create First Task</span>
                                    </button>
                                </div>
                            @endforelse
                        </div>
                    </section>

                </div>


                {{-- =========================================================
                    RIGHT PANEL: DAY INSPECTOR & UNSCHEDULED BACKLOG
                ========================================================== --}}
                <aside class="space-y-6">

                    <div class="sticky top-6 rounded-3xl border border-slate-200/80 bg-white shadow-sm dark:border-slate-800 dark:bg-slate-900 transition-colors duration-200 overflow-hidden">
                        {{-- Tab Switcher --}}
                        <div class="flex items-center border-b border-slate-100 dark:border-slate-800 bg-slate-50/60 dark:bg-slate-850/60 p-1.5">
                            <button type="button" id="tab-btn-inspector"
                                class="flex-1 rounded-xl py-2 px-3 text-xs font-bold transition bg-white text-blue-600 shadow-xs dark:bg-slate-900 dark:text-blue-400 flex items-center justify-center gap-1.5">
                                <x-icon name="calendar" class="h-3.5 w-3.5" />
                                <span>Day Inspector</span>
                            </button>
                            <button type="button" id="tab-btn-backlog"
                                class="flex-1 rounded-xl py-2 px-3 text-xs font-bold transition text-slate-500 hover:text-slate-800 dark:text-slate-400 dark:hover:text-white flex items-center justify-center gap-1.5">
                                <x-icon name="inbox" class="h-3.5 w-3.5" />
                                <span>Backlog ({{ $unscheduledCount }})</span>
                            </button>
                        </div>

                        {{-- TAB 1: DAY INSPECTOR CONTENT --}}
                        <div id="inspector-panel" class="p-6 space-y-4">
                            <div class="flex items-center justify-between">
                                <div>
                                    <span class="text-[10px] font-extrabold uppercase tracking-wider text-blue-600 dark:text-blue-400" id="inspector-badge-label">Selected Date</span>
                                    <h3 class="text-base font-extrabold text-slate-900 dark:text-white" id="inspector-date-heading">Today</h3>
                                    <p class="text-xs text-slate-400" id="inspector-date-sub">{{ now()->format('l, F d, Y') }}</p>
                                </div>

                                <button type="button" id="inspector-add-btn"
                                    class="inline-flex h-9 w-9 items-center justify-center rounded-xl bg-blue-50 text-blue-600 hover:bg-blue-600 hover:text-white dark:bg-blue-950 dark:text-blue-400 dark:hover:bg-blue-600 dark:hover:text-white transition"
                                    title="Add task for this day">
                                    <x-icon name="plus" class="h-4 w-4" />
                                </button>
                            </div>

                            {{-- Day completion progress bar --}}
                            <div class="rounded-2xl bg-slate-50 p-3.5 dark:bg-slate-800/50 border border-slate-100 dark:border-slate-800">
                                <div class="flex items-center justify-between text-xs font-semibold mb-2">
                                    <span class="text-slate-500 dark:text-slate-400">Day Progress</span>
                                    <span id="inspector-progress-text" class="text-slate-800 dark:text-slate-200">0%</span>
                                </div>
                                <div class="h-2 w-full rounded-full bg-slate-200 dark:bg-slate-700 overflow-hidden">
                                    <div id="inspector-progress-bar" class="h-full rounded-full bg-blue-600 transition-all duration-300" style="width: 0%"></div>
                                </div>
                            </div>

                            {{-- Tasks list for selected day --}}
                            <div class="space-y-2.5 max-h-[460px] overflow-y-auto pr-1" id="inspector-tasks-list">
                                {{-- Populated dynamically by JavaScript --}}
                            </div>
                        </div>

                        {{-- TAB 2: UNSCHEDULED BACKLOG CONTENT --}}
                        <div id="backlog-panel" class="hidden p-6 space-y-4">
                            <div class="flex items-center justify-between pb-3 border-b border-slate-100 dark:border-slate-800">
                                <div>
                                    <h3 class="font-bold text-slate-900 dark:text-white">Unscheduled Tasks</h3>
                                    <p class="text-xs text-slate-400">Drag to calendar or click date to schedule</p>
                                </div>
                                <span class="rounded-full bg-amber-50 px-2.5 py-1 text-xs font-bold text-amber-700 dark:bg-amber-950 dark:text-amber-400">
                                    {{ $unscheduledCount }}
                                </span>
                            </div>

                            <div class="space-y-3 max-h-[500px] overflow-y-auto pr-1" id="backlog-tasks-list">
                                @forelse ($unscheduledTasks as $task)
                                    <div draggable="true"
                                         data-task-id="{{ $task->id }}"
                                         data-backlog-item
                                         class="group rounded-2xl border border-slate-200/80 bg-slate-50/70 p-3.5 transition hover:border-slate-300 hover:bg-white hover:shadow-xs dark:border-slate-800 dark:bg-slate-850/80 dark:hover:border-slate-700 dark:hover:bg-slate-800 cursor-grab active:cursor-grabbing">
                                        <div class="flex items-start justify-between gap-2">
                                            <div class="min-w-0 flex-1">
                                                <button type="button" data-preview-task-id="{{ $task->id }}"
                                                    class="text-left text-xs font-bold text-slate-900 dark:text-slate-100 hover:text-blue-600 transition truncate block w-full">
                                                    {{ $task->title }}
                                                </button>
                                                @if ($task->description)
                                                    <p class="mt-0.5 text-[11px] text-slate-400 line-clamp-1">{{ $task->description }}</p>
                                                @endif
                                            </div>
                                            <span class="h-2 w-2 rounded-full shrink-0 {{ $task->priority === 'high' ? 'bg-rose-500' : ($task->priority === 'medium' ? 'bg-amber-500' : 'bg-emerald-500') }}" title="{{ ucfirst($task->priority) }} Priority"></span>
                                        </div>

                                        <div class="mt-3 flex items-center justify-between text-[11px] pt-2 border-t border-slate-200/60 dark:border-slate-800">
                                            <span class="rounded bg-slate-200/60 px-1.5 py-0.5 font-medium text-slate-600 dark:bg-slate-700 dark:text-slate-300">
                                                {{ $task->category ?: 'General' }}
                                            </span>

                                            <div class="flex items-center gap-1.5">
                                                <button type="button"
                                                    data-schedule-today="{{ $task->id }}"
                                                    class="font-bold text-blue-600 dark:text-blue-400 hover:underline">
                                                    + Due Today
                                                </button>
                                                <a href="{{ route('tasks.edit', $task) }}" data-edit-task-id="{{ $task->id }}" class="text-slate-400 hover:text-slate-700 dark:hover:text-white p-1 rounded">
                                                    <x-icon name="edit" class="h-3 w-3" />
                                                </a>
                                            </div>
                                        </div>
                                    </div>
                                @empty
                                    <div class="py-12 text-center">
                                        <span class="mx-auto flex h-10 w-10 items-center justify-center rounded-xl bg-emerald-50 text-emerald-600 dark:bg-emerald-950 dark:text-emerald-400">
                                            <x-icon name="check-circle" class="h-5 w-5" />
                                        </span>
                                        <p class="mt-3 text-xs font-bold text-slate-700 dark:text-slate-300">Backlog is empty!</p>
                                        <p class="mt-1 text-[11px] text-slate-400">All of your tasks have scheduled deadlines.</p>
                                    </div>
                                @endforelse
                            </div>
                        </div>
                    </div>

                </aside>

            </div>

        </div>
