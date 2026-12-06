    {{-- =========================================================
        TASK QUICK-PREVIEW & BOTTOM SHEET (IOS + DESKTOP)
    ========================================================== --}}
    <div id="task-preview-drawer" class="fixed inset-0 z-50 hidden" role="dialog" aria-modal="true">
        <div id="drawer-backdrop" class="fixed inset-0 bg-slate-950/40 backdrop-blur-xs transition-opacity"></div>
        <div class="fixed inset-x-0 bottom-0 md:inset-y-0 md:right-0 md:left-auto md:max-w-md w-full flex">
            <div class="w-full bg-white dark:bg-slate-900 rounded-t-[32px] md:rounded-t-none md:border-l border-slate-200 dark:border-slate-800 shadow-2xl flex flex-col justify-between max-h-[85vh] md:max-h-full">

                {{-- iOS Grab Handle (Mobile only) --}}
                <div class="md:hidden pt-3 pb-1 flex justify-center">
                    <div class="h-1.5 w-12 rounded-full bg-slate-300 dark:bg-slate-700"></div>
                </div>

                {{-- Drawer Header --}}
                <div class="p-5 md:p-6 border-b border-slate-100 dark:border-slate-800 flex items-start justify-between">
                    <div>
                        <div class="flex items-center gap-2 mb-1.5">
                            <span id="drawer-priority-badge" class="rounded-full px-2 py-0.5 text-[10px] font-bold">Priority</span>
                            <span id="drawer-category-badge" class="rounded-full px-2 py-0.5 text-[10px] font-semibold bg-slate-100 text-slate-700 dark:bg-slate-800 dark:text-slate-300">Category</span>
                        </div>
                        <h3 id="drawer-title" class="text-lg font-extrabold text-slate-900 dark:text-white leading-snug">Task Title</h3>
                    </div>
                    <button type="button" id="close-drawer-btn" class="p-2 text-slate-400 hover:text-slate-700 dark:hover:text-white rounded-xl hover:bg-slate-100 dark:hover:bg-slate-800 transition">
                        <x-icon name="x" class="h-5 w-5" />
                    </button>
                </div>

                {{-- Drawer Body --}}
                <div class="p-5 md:p-6 overflow-y-auto space-y-5 flex-1">
                    {{-- Status Switcher Buttons --}}
                    <div>
                        <label class="text-xs font-bold text-slate-400 uppercase tracking-wider block mb-2">Status</label>
                        <div class="grid grid-cols-3 gap-2" id="drawer-status-group">
                            <button type="button" data-set-status="pending" class="status-btn py-2 text-xs font-bold rounded-xl border border-slate-200 dark:border-slate-700 text-slate-700 dark:text-slate-300 hover:bg-slate-50 dark:hover:bg-slate-800">
                                Pending
                            </button>
                            <button type="button" data-set-status="in_progress" class="status-btn py-2 text-xs font-bold rounded-xl border border-slate-200 dark:border-slate-700 text-slate-700 dark:text-slate-300 hover:bg-slate-50 dark:hover:bg-slate-800">
                                In Progress
                            </button>
                            <button type="button" data-set-status="completed" class="status-btn py-2 text-xs font-bold rounded-xl border border-slate-200 dark:border-slate-700 text-slate-700 dark:text-slate-300 hover:bg-slate-50 dark:hover:bg-slate-800">
                                Completed
                            </button>
                        </div>
                    </div>

                    {{-- Schedule Date Info & Quick Edit --}}
                    <div class="rounded-2xl bg-slate-50 p-4 dark:bg-slate-800/50 border border-slate-100 dark:border-slate-800 flex items-center justify-between">
                        <div class="flex items-center gap-3">
                            <span class="flex h-9 w-9 items-center justify-center rounded-xl bg-blue-50 text-blue-600 dark:bg-blue-950 dark:text-blue-400">
                                <x-icon name="calendar" class="h-4 w-4" />
                            </span>
                            <div>
                                <span class="text-[10px] font-bold text-slate-400 uppercase">Deadline</span>
                                <p id="drawer-due-date" class="text-xs font-bold text-slate-900 dark:text-white">Not set</p>
                            </div>
                        </div>
                        <input type="date" id="drawer-quick-date-picker" class="text-xs rounded-xl border border-slate-200 dark:border-slate-700 bg-white dark:bg-slate-800 px-2.5 py-1.5 font-semibold text-slate-800 dark:text-slate-200 outline-none">
                    </div>

                    {{-- Description --}}
                    <div>
                        <label class="text-xs font-bold text-slate-400 uppercase tracking-wider block mb-2">Description</label>
                        <div id="drawer-description" class="text-xs text-slate-600 dark:text-slate-300 whitespace-pre-wrap leading-relaxed rounded-2xl bg-slate-50/60 p-4 dark:bg-slate-800/40 border border-slate-100 dark:border-slate-800 min-h-[60px]">
                            No description provided.
                        </div>
                    </div>

                    {{-- Subtasks Checklist --}}
                    <div>
                        <div class="flex items-center justify-between mb-2">
                            <label class="text-xs font-bold text-slate-400 uppercase tracking-wider">Subtasks Checklist</label>
                            <span id="drawer-subtasks-count" class="text-xs font-bold text-slate-500">0/0</span>
                        </div>
                        <div id="drawer-subtasks-list" class="space-y-2">
                            {{-- Populated dynamically --}}
                        </div>
                    </div>
                </div>

                {{-- Drawer Footer Actions --}}
                <div class="p-5 md:p-6 border-t border-slate-100 dark:border-slate-800 flex items-center justify-between gap-3 bg-slate-50/50 dark:bg-slate-850/50">
                    <a id="drawer-full-details-link" href="#" class="inline-flex items-center gap-1.5 text-xs font-bold text-slate-600 hover:text-blue-600 dark:text-slate-300 dark:hover:text-blue-400">
                        <span>Full Details</span>
                        <svg class="h-3 w-3" fill="none" viewBox="0 0 24 24" stroke="currentColor"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M10 6H6a2 2 0 00-2 2v10a2 2 0 002 2h10a2 2 0 002-2v-4M14 4h6m0 0v6m0-6L10 14" /></svg>
                    </a>

                    <div class="flex items-center gap-2">
                        <button type="button" id="drawer-edit-btn" class="inline-flex items-center gap-1.5 rounded-xl border border-slate-200 bg-white px-4 py-2 text-xs font-bold text-slate-700 shadow-xs hover:bg-slate-50 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-200">
                            <x-icon name="edit" class="h-3.5 w-3.5" />
                            <span>Edit</span>
                        </button>
                    </div>
                </div>
            </div>
        </div>
    </div>
