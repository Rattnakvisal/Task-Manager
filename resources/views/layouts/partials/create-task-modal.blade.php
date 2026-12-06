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
