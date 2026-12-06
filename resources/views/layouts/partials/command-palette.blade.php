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
