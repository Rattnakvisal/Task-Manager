        {{-- =========================================================
            DESKTOP / MOBILE MODE SWITCHER PILL (VISIBLE ON DESKTOP)
        ========================================================== --}}
        <div class="hidden md:flex items-center justify-between pb-1">
            <div class="flex items-center gap-2">
                <span class="text-xs font-bold text-slate-400 uppercase tracking-wider">Device Experience</span>
            </div>
            <div class="flex items-center rounded-2xl border border-slate-200 bg-white p-1 shadow-2xs dark:border-slate-800 dark:bg-slate-900">
                <button type="button" id="switch-desktop-view-btn"
                    class="device-switch-btn flex items-center gap-1.5 rounded-xl px-3.5 py-1.5 text-xs font-bold transition bg-blue-50 text-blue-600 dark:bg-blue-950 dark:text-blue-400">
                    <x-icon name="grid" class="h-3.5 w-3.5" />
                    <span>Desktop Mode</span>
                </button>
                <button type="button" id="switch-iphone-view-btn"
                    class="device-switch-btn flex items-center gap-1.5 rounded-xl px-3.5 py-1.5 text-xs font-bold transition text-slate-500 hover:text-slate-900 dark:text-slate-400 dark:hover:text-white">
                    <svg class="h-3.5 w-3.5" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2"><rect x="5" y="2" width="14" height="20" rx="4"/><line x1="12" y1="18" x2="12.01" y2="18"/></svg>
                    <span>iPhone App Mode</span>
                </button>
            </div>
        </div>
