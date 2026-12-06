        {{-- ====================================================================
            ====================================================================
            1. IPHONE / MOBILE CALENDAR EXPERIENCE
            ====================================================================
            ==================================================================== --}}
        <div id="iphone-experience-wrapper" class="block md:hidden">

            {{-- Optional iPhone Frame Container (Active when toggled on desktop) --}}
            <div id="iphone-mockup-frame" class="mx-auto max-w-[420px] transition-all duration-300">
                <div class="relative overflow-hidden rounded-[40px] border-[8px] border-slate-900 bg-[#f2f2f7] shadow-2xl dark:border-slate-800 dark:bg-slate-950 min-h-[760px] flex flex-col justify-between">

                    {{-- iOS Dynamic Island & Status Bar --}}
                    <div class="relative px-6 pt-3 pb-2 flex items-center justify-between text-slate-900 dark:text-white select-none z-30">
                        <span class="text-xs font-bold tracking-tight">9:41</span>
                        {{-- Dynamic Island --}}
                        <div class="h-6 w-24 rounded-full bg-black flex items-center justify-end pr-2">
                            <span class="h-2 w-2 rounded-full bg-emerald-500 animate-pulse"></span>
                        </div>
                        <div class="flex items-center gap-1.5 text-xs">
                            {{-- Cellular --}}
                            <svg class="h-3.5 w-3.5" fill="currentColor" viewBox="0 0 24 24"><path d="M12 3c-4.97 0-9 4.03-9 9 0 2.12.74 4.07 1.97 5.61L4.35 19.4c-.39.39-.39 1.02 0 1.41.39.39 1.02.39 1.41 0l1.9-1.9C9.22 19.58 10.57 20 12 20c4.97 0 9-4.03 9-9s-4.03-9-9-9z"/></svg>
                            {{-- Wi-Fi --}}
                            <svg class="h-3.5 w-3.5" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2.5"><path stroke-linecap="round" stroke-linejoin="round" d="M8.111 16.404a5.5 5.5 0 017.778 0M12 20h.01m-7.08-7.071c3.904-3.905 10.236-3.905 14.141 0M1.394 9.393c5.857-5.857 15.355-5.857 21.213 0"/></svg>
                            {{-- Battery --}}
                            <div class="h-3 w-5 rounded-[4px] border border-current p-0.5 flex items-center">
                                <div class="h-full w-full rounded-[2px] bg-current"></div>
                            </div>
                        </div>
                    </div>

                    {{-- iOS App Top Bar --}}
                    <div class="px-5 py-2.5 bg-[#f2f2f7]/80 dark:bg-slate-950/80 backdrop-blur-xl border-b border-slate-200/60 dark:border-slate-800/60 sticky top-0 z-20">
                        <div class="flex items-center justify-between">
                            <div class="flex items-center gap-1.5">
                                <h2 class="text-xl font-extrabold text-slate-950 dark:text-white tracking-tight">
                                    {{ $calendarMonth->format('F') }}
                                </h2>
                                <span class="text-sm font-semibold text-slate-400">{{ $calendarMonth->format('Y') }}</span>
                            </div>

                            <div class="flex items-center gap-2">
                                {{-- iOS Today Pill Button --}}
                                <button type="button" id="ios-today-btn"
                                    class="h-8 rounded-full bg-white px-3 text-xs font-bold text-blue-600 shadow-2xs hover:bg-slate-50 dark:bg-slate-900 dark:text-blue-400 dark:hover:bg-slate-850 active:scale-95 transition">
                                    Today
                                </button>

                                {{-- Search toggle --}}
                                <button type="button" id="ios-search-toggle"
                                    class="flex h-8 w-8 items-center justify-center rounded-full bg-white text-slate-700 shadow-2xs hover:bg-slate-50 dark:bg-slate-900 dark:text-slate-300 dark:hover:bg-slate-850 active:scale-95 transition">
                                    <svg class="h-4 w-4" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2"><path stroke-linecap="round" stroke-linejoin="round" d="M21 21l-6-6m2-5a7 7 0 11-14 0 7 7 0 0114 0z"/></svg>
                                </button>

                                {{-- iOS + Quick Add --}}
                                <button type="button" data-open-task-modal
                                    class="flex h-8 w-8 items-center justify-center rounded-full bg-blue-600 text-white shadow-md shadow-blue-500/25 active:scale-95 transition">
                                    <svg class="h-4 w-4" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2.5"><path stroke-linecap="round" stroke-linejoin="round" d="M12 4v16m8-8H4"/></svg>
                                </button>
                            </div>
                        </div>

                        {{-- iOS Search Input (Collapsible) --}}
                        <div id="ios-search-container" class="hidden mt-2 pt-1">
                            <input type="text" id="ios-search-input" placeholder="Search tasks..."
                                class="h-9 w-full rounded-xl bg-slate-200/70 px-3.5 text-xs font-medium text-slate-900 outline-none placeholder:text-slate-400 dark:bg-slate-850 dark:text-white">
                        </div>

                        {{-- iOS Cupertino Segmented Control --}}
                        <div class="mt-3 flex rounded-xl bg-slate-200/80 p-0.5 dark:bg-slate-850">
                            <button type="button" data-ios-view="day"
                                class="ios-tab-btn flex-1 rounded-lg py-1.5 text-xs font-bold text-slate-900 shadow-xs bg-white dark:bg-slate-700 dark:text-white transition">
                                Day
                            </button>
                            <button type="button" data-ios-view="month"
                                class="ios-tab-btn flex-1 rounded-lg py-1.5 text-xs font-semibold text-slate-500 dark:text-slate-400 hover:text-slate-900 dark:hover:text-white transition">
                                Month
                            </button>
                            <button type="button" data-ios-view="agenda"
                                class="ios-tab-btn flex-1 rounded-lg py-1.5 text-xs font-semibold text-slate-500 dark:text-slate-400 hover:text-slate-900 dark:hover:text-white transition">
                                Agenda
                            </button>
                        </div>
                    </div>

                    {{-- Apple Calendar Horizontal Week Strip --}}
                    <div class="bg-white px-3 py-2.5 dark:bg-slate-900 border-b border-slate-200/60 dark:border-slate-800/60 shadow-xs">
                        {{-- Weekday letters M T W T F S S --}}
                        <div class="grid grid-cols-7 text-center text-[11px] font-bold text-slate-400 mb-1">
                            <span>M</span>
                            <span>T</span>
                            <span>W</span>
                            <span>T</span>
                            <span>F</span>
                            <span class="text-rose-500">S</span>
                            <span class="text-rose-500">S</span>
                        </div>

                        {{-- 7-Day Apple Strip Numbers --}}
                        <div class="grid grid-cols-7 gap-1" id="ios-week-strip-days">
                            {{-- Populated dynamically with circular badges and priority dots --}}
                        </div>

                        {{-- Expand/Collapse Chevron Pull --}}
                        <div class="mt-1 flex justify-center">
                            <button type="button" id="ios-toggle-month-expand-btn" class="p-1 text-slate-400 hover:text-slate-700 dark:hover:text-slate-200 transition">
                                <svg id="ios-expand-chevron" class="h-3.5 w-3.5 transition-transform duration-200" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2.5"><path stroke-linecap="round" stroke-linejoin="round" d="M19 9l-7 7-7-7"/></svg>
                            </button>
                        </div>

                        {{-- Expanded iOS Month Grid (Slides down on demand) --}}
                        <div id="ios-expanded-month-grid" class="hidden mt-2 pt-2 border-t border-slate-100 dark:border-slate-800">
                            <div class="grid grid-cols-7 gap-1 text-center" id="ios-full-month-cells">
                                {{-- Injected dynamically --}}
                            </div>
                        </div>
                    </div>

                    {{-- iOS Main Content / Schedule Feed --}}
                    <div class="flex-1 overflow-y-auto px-4 py-3 space-y-3" id="ios-tasks-feed">
                        {{-- Day Header --}}
                        <div class="flex items-center justify-between pt-1">
                            <div>
                                <span class="text-[10px] font-extrabold uppercase tracking-wider text-blue-600 dark:text-blue-400" id="ios-feed-sublabel">SCHEDULE</span>
                                <h3 class="text-base font-extrabold text-slate-900 dark:text-white" id="ios-feed-date-title">Today</h3>
                            </div>
                            <span class="rounded-full bg-blue-100 dark:bg-blue-950 px-2 py-0.5 text-[10px] font-bold text-blue-700 dark:text-blue-300" id="ios-feed-task-count">
                                0 Tasks
                            </span>
                        </div>

                        {{-- iOS Cards Container --}}
                        <div class="space-y-2.5 pb-20" id="ios-feed-cards-list">
                            {{-- Injected dynamically by JavaScript --}}
                        </div>
                    </div>

                    {{-- iOS Bottom Floating Action Button (FAB) & Home Indicator --}}
                    <div class="relative pointer-events-none p-4 flex flex-col items-center">
                        <button type="button" data-open-task-modal
                            class="pointer-events-auto absolute right-5 -top-16 flex h-14 w-14 items-center justify-center rounded-full bg-blue-600 text-white shadow-xl shadow-blue-500/35 active:scale-95 transition">
                            <svg class="h-6 w-6" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2.5"><path stroke-linecap="round" stroke-linejoin="round" d="M12 4v16m8-8H4"/></svg>
                        </button>

                        {{-- iOS Home Indicator Bar --}}
                        <div class="h-1 w-32 rounded-full bg-slate-950/30 dark:bg-white/30 mx-auto mt-2"></div>
                    </div>

                </div>
            </div>

        </div>
