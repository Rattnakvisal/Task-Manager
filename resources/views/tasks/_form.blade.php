@php
    $task = $task ?? null;
    $currentPriority = old('priority', $task->priority ?? 'medium');
    $currentStatus = old('status', $task->status ?? 'pending');
    $currentCategory = old('category', $task->category ?? 'Work');

    // Decode existing or old subtasks
    $initialSubtasks = [];
    if (old('subtasks')) {
        $oldSt = old('subtasks');
        $initialSubtasks = is_array($oldSt) ? $oldSt : (json_decode($oldSt, true) ?: []);
    } elseif ($task && !empty($task->subtasks)) {
        $initialSubtasks = is_array($task->subtasks) ? $task->subtasks : (json_decode($task->subtasks, true) ?: []);
    }

    // Decode existing or old tags
    $initialTags = [];
    if (old('tags')) {
        $oldTags = old('tags');
        $initialTags = is_array($oldTags) ? $oldTags : (json_decode($oldTags, true) ?: array_filter(array_map('trim', explode(',', $oldTags))));
    } elseif ($task && !empty($task->tags)) {
        $initialTags = is_array($task->tags) ? $task->tags : (json_decode($task->tags, true) ?: []);
    }
    $initialTags = array_values(array_unique(array_filter(array_map(fn ($t) => trim((string) $t), $initialTags))));

    $subtaskIconPalette = [
        ['icon' => 'book', 'style' => 'bg-blue-50 text-blue-600 border border-blue-100 dark:bg-blue-950/60 dark:text-blue-300 dark:border-blue-900/50'],
        ['icon' => 'layers', 'style' => 'bg-purple-50 text-purple-600 border border-purple-100 dark:bg-purple-950/60 dark:text-purple-300 dark:border-purple-900/50'],
        ['icon' => 'zap', 'style' => 'bg-emerald-50 text-emerald-600 border border-emerald-100 dark:bg-emerald-950/60 dark:text-emerald-300 dark:border-emerald-900/50'],
        ['icon' => 'folder', 'style' => 'bg-amber-50 text-amber-600 border border-amber-100 dark:bg-amber-950/60 dark:text-amber-300 dark:border-amber-900/50'],
        ['icon' => 'flask', 'style' => 'bg-rose-50 text-rose-600 border border-rose-100 dark:bg-rose-950/60 dark:text-rose-300 dark:border-rose-900/50'],
    ];

    $categoriesList = [
        ['name' => 'Work', 'icon' => 'briefcase', 'color' => 'bg-purple-50 text-purple-700 border-purple-200 dark:bg-purple-950/50 dark:text-purple-300 dark:border-purple-800'],
        ['name' => 'Personal', 'icon' => 'home', 'color' => 'bg-indigo-50 text-indigo-700 border-indigo-200 dark:bg-indigo-950/50 dark:text-indigo-300 dark:border-indigo-800'],
        ['name' => 'Dev', 'icon' => 'code', 'color' => 'bg-sky-50 text-sky-700 border-sky-200 dark:bg-sky-950/50 dark:text-sky-300 dark:border-sky-800'],
        ['name' => 'Design', 'icon' => 'palette', 'color' => 'bg-pink-50 text-pink-700 border-pink-200 dark:bg-pink-950/50 dark:text-pink-300 dark:border-pink-800'],
        ['name' => 'Urgent', 'icon' => 'zap', 'color' => 'bg-rose-50 text-rose-700 border-rose-200 dark:bg-rose-950/50 dark:text-rose-300 dark:border-rose-800'],
        ['name' => 'Study', 'icon' => 'book', 'color' => 'bg-teal-50 text-teal-700 border-teal-200 dark:bg-teal-950/50 dark:text-teal-300 dark:border-teal-800'],
        ['name' => 'Finance', 'icon' => 'credit-card', 'color' => 'bg-emerald-50 text-emerald-700 border-emerald-200 dark:bg-emerald-950/50 dark:text-emerald-300 dark:border-emerald-800'],
    ];

    $suggestedTags = ['software-dev', 'api', 'urgent', 'design', 'review', 'testing'];
@endphp

<div class="space-y-4" id="clean-task-small-form">

    {{-- Hidden Form Values --}}
    <input type="hidden" name="priority" id="hidden-task-priority" value="{{ $currentPriority }}">
    <input type="hidden" name="status" id="hidden-task-status" value="{{ $currentStatus }}">
    <input type="hidden" name="category" id="hidden-task-category" value="{{ $currentCategory }}">
    <input type="hidden" name="subtasks" id="hidden-task-subtasks" value="{{ json_encode($initialSubtasks) }}">
    <input type="hidden" name="tags" id="hidden-task-tags" value="{{ json_encode($initialTags) }}">

    {{-- =========================================================
         1. TITLE + DESCRIPTION CARD
    ========================================================== --}}
    <div class="space-y-4 rounded-2xl border border-slate-200/80 bg-slate-50/50 p-4 dark:border-slate-800 dark:bg-slate-800/35">
        <div class="space-y-1.5">
            <div class="flex items-center justify-between gap-2">
                <label for="task-title-input" class="flex items-center gap-1.5 text-xs font-bold text-slate-800 dark:text-slate-200">
                    <span class="flex h-5 w-5 items-center justify-center rounded-md bg-blue-100/80 text-blue-600 dark:bg-blue-950/60 dark:text-blue-400">
                        <x-icon name="clipboard" class="h-3 w-3" />
                    </span>
                    <span>Task Title</span>
                    <span class="text-rose-500">*</span>
                </label>

                <div class="flex items-center gap-2">
                    <span id="form-title-counter" class="font-mono text-[10px] font-semibold text-slate-400">
                        {{ mb_strlen((string) old('title', $task->title ?? '')) }}/255
                    </span>
                    <button type="button"
                        id="btn-small-form-ai-suggest"
                        class="inline-flex items-center gap-1 rounded-lg border border-purple-200/90 bg-purple-50/90 px-2.5 py-1 text-[11px] font-bold text-purple-700 shadow-2xs transition hover:border-purple-300 hover:bg-purple-100 dark:border-purple-900/50 dark:bg-purple-950/40 dark:text-purple-300"
                        title="Auto-detect priority and category">
                        <x-icon name="sparkles" class="h-3 w-3 text-purple-600 dark:text-purple-400" />
                        <span>AI Suggest</span>
                    </button>
                </div>
            </div>

            <input
                id="task-title-input"
                type="text"
                name="title"
                maxlength="255"
                value="{{ old('title', $task->title ?? '') }}"
                placeholder="e.g. Prepare the project brief, study REST API security..."
                required
                autocomplete="off"
                class="h-11 w-full rounded-xl border bg-white px-3.5 text-sm font-bold text-slate-900 outline-none transition placeholder:font-normal placeholder:text-slate-400 hover:border-slate-300 focus:border-blue-500 focus:ring-3 focus:ring-blue-100 dark:border-slate-700 dark:bg-slate-900 dark:text-white dark:hover:border-slate-600 dark:focus:ring-blue-900/40 {{ $errors->has('title') ? 'border-rose-300 bg-rose-50/30' : 'border-slate-200' }}"
            >

            @error('title')
                <p class="flex items-center gap-1 text-[11px] font-medium text-rose-600 dark:text-rose-400">
                    <span class="h-1 w-1 rounded-full bg-rose-500"></span>
                    <span>{{ $message }}</span>
                </p>
            @enderror
        </div>

        <div class="space-y-1.5">
            <div class="flex items-center justify-between">
                <label for="task-desc-input" class="flex items-center gap-1.5 text-xs font-bold text-slate-800 dark:text-slate-200">
                    <span class="flex h-5 w-5 items-center justify-center rounded-md bg-purple-100/80 text-purple-600 dark:bg-purple-950/60 dark:text-purple-400">
                        <x-icon name="list" class="h-3 w-3" />
                    </span>
                    <span>Description</span>
                </label>
                <span class="text-[10px] font-medium text-slate-400">Optional</span>
            </div>

            <textarea
                id="task-desc-input"
                name="description"
                rows="3"
                placeholder="Add goals, links, technical notes, or context..."
                class="w-full resize-y rounded-xl border border-slate-200 bg-white p-3 text-xs leading-relaxed text-slate-800 outline-none transition placeholder:text-slate-400 hover:border-slate-300 focus:border-blue-500 focus:ring-3 focus:ring-blue-100 dark:border-slate-700 dark:bg-slate-900 dark:text-slate-200 dark:placeholder:text-slate-500 dark:focus:ring-blue-900/40"
            >{{ old('description', $task->description ?? '') }}</textarea>
        </div>
    </div>

    {{-- =========================================================
         2. PRIORITY & STATUS: SEGMENTED PILLS
    ========================================================== --}}
    <div class="grid grid-cols-1 gap-3.5 sm:grid-cols-2">
        <div class="rounded-2xl border border-slate-200/80 bg-white p-3.5 dark:border-slate-800 dark:bg-slate-900/80">
            <p class="mb-2 text-[11px] font-extrabold uppercase tracking-wider text-slate-500 dark:text-slate-400">Priority Level</p>
            <div class="flex items-center gap-1.5 rounded-xl border border-slate-200/80 bg-slate-50/90 p-1 dark:border-slate-800 dark:bg-slate-800/80" id="priority-pill-selector">
                @foreach ([
                    'low' => ['label' => 'Low', 'dot' => 'bg-emerald-500', 'active' => 'bg-white text-emerald-700 shadow-2xs border border-emerald-200 dark:bg-slate-900 dark:text-emerald-400 dark:border-emerald-800'],
                    'medium' => ['label' => 'Medium', 'dot' => 'bg-amber-500', 'active' => 'bg-white text-amber-700 shadow-2xs border border-amber-200 dark:bg-slate-900 dark:text-amber-400 dark:border-amber-800'],
                    'high' => ['label' => 'High', 'dot' => 'bg-rose-500', 'active' => 'bg-white text-rose-700 shadow-2xs border border-rose-200 dark:bg-slate-900 dark:text-rose-400 dark:border-rose-800'],
                ] as $val => $pCfg)
                    <button type="button"
                        data-priority-val="{{ $val }}"
                        data-active-class="{{ $pCfg['active'] }}"
                        class="priority-opt-btn flex flex-1 items-center justify-center gap-1.5 rounded-lg py-1.5 text-xs font-bold transition {{ $currentPriority === $val ? $pCfg['active'] : 'text-slate-600 hover:text-slate-900 dark:text-slate-400 dark:hover:text-white' }}">
                        <span class="h-2 w-2 rounded-full {{ $pCfg['dot'] }}"></span>
                        <span>{{ $pCfg['label'] }}</span>
                    </button>
                @endforeach
            </div>
        </div>

        <div class="rounded-2xl border border-slate-200/80 bg-white p-3.5 dark:border-slate-800 dark:bg-slate-900/80">
            <p class="mb-2 text-[11px] font-extrabold uppercase tracking-wider text-slate-500 dark:text-slate-400">Task Status</p>
            <div class="flex items-center gap-1.5 rounded-xl border border-slate-200/80 bg-slate-50/90 p-1 dark:border-slate-800 dark:bg-slate-800/80" id="status-pill-selector">
                @foreach ([
                    'pending' => ['label' => 'Pending', 'active' => 'bg-white text-slate-900 shadow-2xs border border-slate-200 dark:bg-slate-900 dark:text-white dark:border-slate-700'],
                    'in_progress' => ['label' => 'In Progress', 'active' => 'bg-white text-blue-600 shadow-2xs border border-blue-200 dark:bg-slate-900 dark:text-blue-400 dark:border-blue-800'],
                    'completed' => ['label' => 'Completed', 'active' => 'bg-white text-emerald-600 shadow-2xs border border-emerald-200 dark:bg-slate-900 dark:text-emerald-400 dark:border-emerald-800'],
                ] as $sVal => $sCfg)
                    <button type="button"
                        data-status-val="{{ $sVal }}"
                        data-active-class="{{ $sCfg['active'] }}"
                        class="status-opt-btn flex-1 rounded-lg py-1.5 text-center text-xs font-bold transition {{ $currentStatus === $sVal ? $sCfg['active'] : 'text-slate-600 hover:text-slate-900 dark:text-slate-400 dark:hover:text-white' }}">
                        {{ $sCfg['label'] }}
                    </button>
                @endforeach
            </div>
        </div>
    </div>

    {{-- =========================================================
         3. CATEGORY PILLS
    ========================================================== --}}
    <div class="rounded-2xl border border-slate-200/80 bg-white p-3.5 dark:border-slate-800 dark:bg-slate-900/80">
        <p class="mb-2 text-[11px] font-extrabold uppercase tracking-wider text-slate-500 dark:text-slate-400">Category</p>
        <div class="flex flex-wrap items-center gap-1.5" id="category-pills-container">
            @foreach($categoriesList as $cat)
                @php
                    $isSelected = ($currentCategory === $cat['name']);
                @endphp
                <button type="button"
                    data-category-val="{{ $cat['name'] }}"
                    data-active-class="{{ $cat['color'] }} shadow-2xs ring-2 ring-blue-500/20"
                    class="cat-opt-pill inline-flex items-center gap-1.5 rounded-xl border px-3 py-1.5 text-xs font-bold transition {{ $isSelected ? $cat['color'] . ' shadow-2xs ring-2 ring-blue-500/20' : 'border-slate-200/90 bg-slate-50/60 text-slate-600 hover:border-slate-300 hover:bg-slate-100 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300 dark:hover:bg-slate-750' }}">
                    <x-icon :name="$cat['icon']" class="h-3.5 w-3.5" />
                    <span>{{ $cat['name'] }}</span>
                </button>
            @endforeach
        </div>
    </div>

    {{-- =========================================================
         4. SCHEDULE: DUE DATE & END DATE
    ========================================================== --}}
    <div class="rounded-2xl border border-slate-200/80 bg-white p-3.5 dark:border-slate-800 dark:bg-slate-900/80">
        <div class="mb-2.5 flex flex-wrap items-center justify-between gap-2">
            <p class="text-[11px] font-extrabold uppercase tracking-wider text-slate-500 dark:text-slate-400">Schedule & Timeline</p>
            <div class="flex items-center gap-1">
                <button type="button" data-set-date-preset="today" class="rounded-lg bg-blue-50 px-2 py-0.5 text-[10.5px] font-bold text-blue-700 transition hover:bg-blue-100 dark:bg-blue-950/50 dark:text-blue-300">Today</button>
                <button type="button" data-set-date-preset="tomorrow" class="rounded-lg bg-blue-50 px-2 py-0.5 text-[10.5px] font-bold text-blue-700 transition hover:bg-blue-100 dark:bg-blue-950/50 dark:text-blue-300">Tomorrow</button>
                <button type="button" data-set-date-preset="next3" class="rounded-lg bg-slate-100 px-2 py-0.5 text-[10.5px] font-bold text-slate-600 transition hover:bg-slate-200 dark:bg-slate-800 dark:text-slate-300">+3 Days</button>
                <button type="button" data-clear-dates class="rounded-lg px-2 py-0.5 text-[10.5px] font-bold text-rose-600 transition hover:bg-rose-50 dark:text-rose-400 dark:hover:bg-rose-950/40">Clear</button>
            </div>
        </div>
        <div class="grid grid-cols-1 gap-3 sm:grid-cols-2">
            <div>
                <label for="task-due-date" class="mb-1 flex items-center gap-1 text-xs font-bold text-slate-700 dark:text-slate-300">
                    <x-icon name="calendar" class="h-3.5 w-3.5 text-blue-500" />
                    <span>Due Date</span>
                </label>
                <input
                    id="task-due-date"
                    type="date"
                    name="due_date"
                    value="{{ old('due_date', isset($task->due_date) ? $task->due_date->format('Y-m-d') : '') }}"
                    class="h-10 w-full rounded-xl border border-slate-200 bg-slate-50/50 px-3 text-xs font-semibold text-slate-800 outline-none transition hover:border-slate-300 focus:border-blue-500 focus:bg-white focus:ring-2 focus:ring-blue-100 dark:border-slate-700 dark:bg-slate-800 dark:text-white dark:focus:ring-blue-900/40"
                >
            </div>

            <div>
                <label for="task-end-date" class="mb-1 flex items-center gap-1 text-xs font-bold text-slate-700 dark:text-slate-300">
                    <x-icon name="clock" class="h-3.5 w-3.5 text-emerald-500" />
                    <span>End Date</span>
                    <span class="text-[10px] font-normal text-slate-400">(Optional)</span>
                </label>
                <input
                    id="task-end-date"
                    type="date"
                    name="end_date"
                    value="{{ old('end_date', isset($task->end_date) ? $task->end_date->format('Y-m-d') : '') }}"
                    class="h-10 w-full rounded-xl border border-slate-200 bg-slate-50/50 px-3 text-xs font-semibold text-slate-800 outline-none transition hover:border-slate-300 focus:border-blue-500 focus:bg-white focus:ring-2 focus:ring-blue-100 dark:border-slate-700 dark:bg-slate-800 dark:text-white dark:focus:ring-blue-900/40"
                >
            </div>
        </div>
    </div>

    {{-- =========================================================
         5. TAGS BUILDER
    ========================================================== --}}
    <div class="rounded-2xl border border-slate-200/80 bg-white p-3.5 dark:border-slate-800 dark:bg-slate-900/80" id="form-tags-builder">
        <div class="mb-2 flex items-center justify-between">
            <p class="text-[11px] font-extrabold uppercase tracking-wider text-slate-500 dark:text-slate-400">Tags</p>
            <span class="text-[10px] font-medium text-slate-400">Press Enter to add</span>
        </div>

        <div id="form-tags-list" class="mb-2.5 flex flex-wrap gap-1.5 {{ empty($initialTags) ? 'hidden' : '' }}"></div>

        <div class="flex items-center gap-1.5">
            <input type="text"
                id="input-form-new-tag"
                placeholder="Add a tag (e.g. software-dev, api)..."
                class="h-9 flex-1 rounded-xl border border-slate-200 bg-slate-50/50 px-3 text-xs text-slate-800 placeholder:text-slate-400 outline-none transition focus:border-blue-500 focus:bg-white focus:ring-2 focus:ring-blue-100 dark:border-slate-700 dark:bg-slate-800 dark:text-white">
            <button type="button"
                id="btn-form-add-tag"
                class="inline-flex h-9 items-center gap-1 rounded-xl border border-slate-200 bg-slate-100 px-3 text-xs font-bold text-slate-700 transition hover:bg-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-200 dark:hover:bg-slate-700">
                <x-icon name="plus" class="h-3 w-3" />
                <span>Tag</span>
            </button>
        </div>

        <div class="mt-2.5 flex flex-wrap items-center gap-1.5">
            @foreach ($suggestedTags as $sTag)
                <button type="button"
                    data-quick-tag="{{ $sTag }}"
                    class="rounded-lg border border-slate-200/80 bg-slate-50 px-2 py-0.5 text-[11px] font-semibold text-slate-600 transition hover:border-indigo-200 hover:bg-indigo-50 hover:text-indigo-700 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300">
                    + #{{ $sTag }}
                </button>
            @endforeach
        </div>
    </div>

    {{-- =========================================================
         6. CHECKLIST BUILDER
    ========================================================== --}}
    <div class="rounded-2xl border border-slate-200/80 bg-slate-50/60 p-4 dark:border-slate-800 dark:bg-slate-800/40" id="form-checklist-builder">
        <div class="flex items-center justify-between pb-3">
            <div class="flex items-center gap-2">
                <x-icon name="check-circle" class="h-4 w-4 text-emerald-500" />
                <span class="text-xs font-extrabold text-slate-900 dark:text-white">Checklist Milestones</span>
                <span id="form-checklist-badge" class="rounded-full bg-slate-200/80 px-2 py-0.5 text-[10px] font-bold text-slate-700 dark:bg-slate-700 dark:text-slate-300">
                    <span id="form-subtask-count">{{ count($initialSubtasks) }}</span> steps
                </span>
            </div>

            <button type="button"
                id="btn-small-form-ai-breakdown"
                class="inline-flex items-center gap-1 rounded-lg border border-purple-200/80 bg-purple-50/90 px-2.5 py-1 text-[11px] font-bold text-purple-700 shadow-2xs transition hover:border-purple-300 hover:bg-purple-100 dark:border-purple-900/50 dark:bg-purple-950/40 dark:text-purple-300"
                title="Generate smart milestones using AI">
                <x-icon name="sparkles" class="h-3 w-3 text-purple-600 dark:text-purple-400" />
                <span>AI Breakdown</span>
            </button>
        </div>

        <div class="space-y-1.5" id="form-subtasks-items-list">
            @forelse($initialSubtasks as $idx => $st)
                @php
                    $palette = $subtaskIconPalette[$idx % count($subtaskIconPalette)];
                    $stTitle = is_array($st) ? ($st['title'] ?? '') : (string) $st;
                    $stId = is_array($st) ? ($st['id'] ?? 'st_' . $idx) : 'st_' . $idx;
                @endphp
                <div class="group flex items-center justify-between gap-2 rounded-xl border border-slate-200/70 bg-white p-2.5 text-xs shadow-2xs dark:border-slate-700/60 dark:bg-slate-900" data-form-st-id="{{ $stId }}">
                    <div class="flex items-center gap-2 min-w-0 flex-1">
                        <span class="flex h-6 w-6 shrink-0 items-center justify-center rounded-lg {{ $palette['style'] }}">
                            <x-icon :name="$palette['icon']" class="h-3 w-3" />
                        </span>
                        <span class="truncate font-semibold text-slate-800 dark:text-slate-200">{{ $stTitle }}</span>
                    </div>
                    <button type="button" class="btn-remove-form-st rounded-lg p-1 text-slate-400 opacity-70 transition hover:bg-rose-50 hover:text-rose-600 hover:opacity-100 dark:hover:bg-rose-950/50" title="Remove step">
                        ✕
                    </button>
                </div>
            @empty
                <div id="form-subtasks-empty" class="rounded-xl border border-dashed border-slate-200 bg-white/60 py-3 text-center text-xs text-slate-400 dark:border-slate-700 dark:bg-slate-900/40">
                    No steps added yet. Type below to add milestones.
                </div>
            @endforelse
        </div>

        <div class="mt-3 flex items-center gap-1.5">
            <input type="text"
                id="input-form-new-step"
                placeholder="Add a new checklist step... (Press Enter)"
                class="h-9 flex-1 rounded-xl border border-slate-200 bg-white px-3 text-xs text-slate-800 placeholder:text-slate-400 outline-none transition focus:border-blue-500 focus:ring-2 focus:ring-blue-100 dark:border-slate-700 dark:bg-slate-900 dark:text-white">
            <button type="button"
                id="btn-form-add-step"
                class="inline-flex h-9 items-center gap-1 rounded-xl bg-blue-600 px-3.5 text-xs font-bold text-white shadow-xs transition hover:bg-blue-700 active:scale-95">
                <x-icon name="plus" class="h-3 w-3" />
                <span>Add Step</span>
            </button>
        </div>
    </div>

    {{-- =========================================================
         7. PIN TO TOP TOGGLE
    ========================================================== --}}
    <label class="flex cursor-pointer items-center justify-between rounded-2xl border border-slate-200/80 bg-white p-3.5 transition hover:border-slate-300 hover:bg-slate-50/70 dark:border-slate-800 dark:bg-slate-900 dark:hover:bg-slate-800/80">
        <div class="flex items-center gap-3">
            <span class="flex h-8 w-8 items-center justify-center rounded-xl bg-amber-50 text-amber-500 dark:bg-amber-950/60 dark:text-amber-400">
                <x-icon name="pin" class="h-4 w-4" />
            </span>
            <div>
                <span class="block text-xs font-extrabold text-slate-800 dark:text-slate-200">Pin to top of list</span>
                <span class="block text-[11px] text-slate-400">Highlights this task at the top of your dashboard</span>
            </div>
        </div>
        <span class="relative inline-flex items-center">
            <input type="hidden" name="is_pinned" value="0">
            <input type="checkbox" name="is_pinned" value="1" @checked(old('is_pinned', $task->is_pinned ?? false)) class="peer sr-only">
            <span class="h-6 w-11 rounded-full bg-slate-200 transition-colors peer-checked:bg-blue-600 dark:bg-slate-700"></span>
            <span class="absolute left-0.5 top-0.5 h-5 w-5 rounded-full bg-white shadow-sm transition-transform peer-checked:translate-x-5"></span>
        </span>
    </label>

</div>

<script nonce="{{ Vite::cspNonce() }}">
(() => {
    const root = document.getElementById('clean-task-small-form');
    if (!root) return;

    const titleInput = document.getElementById('task-title-input');
    const titleCounter = document.getElementById('form-title-counter');
    titleInput?.addEventListener('input', () => {
        if (titleCounter) titleCounter.textContent = `${titleInput.value.length}/255`;
    });

    // 1. Priority Switcher
    const hiddenPriority = document.getElementById('hidden-task-priority');
    const basePriorityClass = 'priority-opt-btn flex flex-1 items-center justify-center gap-1.5 rounded-lg py-1.5 text-xs font-bold transition';
    const inactivePriorityClass = 'text-slate-600 hover:text-slate-900 dark:text-slate-400 dark:hover:text-white';
    root.querySelectorAll('.priority-opt-btn').forEach((btn) => {
        btn.addEventListener('click', () => {
            hiddenPriority.value = btn.dataset.priorityVal;
            root.querySelectorAll('.priority-opt-btn').forEach((b) => {
                b.className = `${basePriorityClass} ${inactivePriorityClass}`;
            });
            btn.className = `${basePriorityClass} ${btn.dataset.activeClass || ''}`;
        });
    });

    // 2. Status Switcher
    const hiddenStatus = document.getElementById('hidden-task-status');
    const baseStatusClass = 'status-opt-btn flex-1 rounded-lg py-1.5 text-center text-xs font-bold transition';
    const inactiveStatusClass = 'text-slate-600 hover:text-slate-900 dark:text-slate-400 dark:hover:text-white';
    root.querySelectorAll('.status-opt-btn').forEach((btn) => {
        btn.addEventListener('click', () => {
            hiddenStatus.value = btn.dataset.statusVal;
            root.querySelectorAll('.status-opt-btn').forEach((b) => {
                b.className = `${baseStatusClass} ${inactiveStatusClass}`;
            });
            btn.className = `${baseStatusClass} ${btn.dataset.activeClass || ''}`;
        });
    });

    // 3. Category Switcher (preserves authentic category color)
    const hiddenCat = document.getElementById('hidden-task-category');
    const baseCatClass = 'cat-opt-pill inline-flex items-center gap-1.5 rounded-xl border px-3 py-1.5 text-xs font-bold transition';
    const inactiveCatClass = 'border-slate-200/90 bg-slate-50/60 text-slate-600 hover:border-slate-300 hover:bg-slate-100 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300 dark:hover:bg-slate-750';
    root.querySelectorAll('.cat-opt-pill').forEach((btn) => {
        btn.addEventListener('click', () => {
            hiddenCat.value = btn.dataset.categoryVal;
            root.querySelectorAll('.cat-opt-pill').forEach((b) => {
                b.className = `${baseCatClass} ${inactiveCatClass}`;
            });
            btn.className = `${baseCatClass} ${btn.dataset.activeClass || ''}`;
        });
    });

    // 4. Local-timezone Quick Date Presets
    const dueDateInput = document.getElementById('task-due-date');
    const endDateInput = document.getElementById('task-end-date');
    const toLocalIsoDate = (offsetDays) => {
        const d = new Date();
        d.setDate(d.getDate() + offsetDays);
        const y = d.getFullYear();
        const m = String(d.getMonth() + 1).padStart(2, '0');
        const day = String(d.getDate()).padStart(2, '0');
        return `${y}-${m}-${day}`;
    };
    root.querySelectorAll('[data-set-date-preset]').forEach((btn) => {
        btn.addEventListener('click', () => {
            if (!dueDateInput) return;
            const p = btn.dataset.setDatePreset;
            const offset = p === 'tomorrow' ? 1 : p === 'next3' ? 3 : 0;
            dueDateInput.value = toLocalIsoDate(offset);
        });
    });
    root.querySelector('[data-clear-dates]')?.addEventListener('click', () => {
        if (dueDateInput) dueDateInput.value = '';
        if (endDateInput) endDateInput.value = '';
    });

    // 5. Tags Manager
    const hiddenTags = document.getElementById('hidden-task-tags');
    const tagsList = document.getElementById('form-tags-list');
    const tagInput = document.getElementById('input-form-new-tag');
    const addTagBtn = document.getElementById('btn-form-add-tag');
    let tagsData = [];
    try {
        tagsData = JSON.parse(hiddenTags?.value || '[]');
        if (!Array.isArray(tagsData)) tagsData = [];
    } catch (_) { tagsData = []; }

    const renderTags = () => {
        if (!tagsList || !hiddenTags) return;
        hiddenTags.value = JSON.stringify(tagsData);
        tagsList.innerHTML = '';
        tagsList.classList.toggle('hidden', tagsData.length === 0);
        tagsData.forEach((tag) => {
            const chip = document.createElement('span');
            chip.className = 'inline-flex items-center gap-1 rounded-full border border-indigo-200 bg-indigo-50 px-2.5 py-1 text-[11px] font-bold text-indigo-700 dark:border-indigo-900/60 dark:bg-indigo-950/50 dark:text-indigo-300';
            const label = document.createElement('span');
            label.textContent = `#${tag}`;
            const removeBtn = document.createElement('button');
            removeBtn.type = 'button';
            removeBtn.className = 'ml-0.5 text-indigo-400 hover:text-rose-600 transition';
            removeBtn.textContent = '×';
            removeBtn.addEventListener('click', () => {
                tagsData = tagsData.filter((item) => item !== tag);
                renderTags();
            });
            chip.appendChild(label);
            chip.appendChild(removeBtn);
            tagsList.appendChild(chip);
        });
    };

    const addTag = (raw) => {
        const clean = String(raw || '').replace(/#/g, '').trim().toLowerCase();
        if (!clean || tagsData.includes(clean)) return;
        tagsData.push(clean);
        renderTags();
        if (tagInput) tagInput.value = '';
    };

    addTagBtn?.addEventListener('click', () => addTag(tagInput?.value));
    tagInput?.addEventListener('keydown', (e) => {
        if (e.key === 'Enter') {
            e.preventDefault();
            addTag(tagInput.value);
        }
    });
    root.querySelectorAll('[data-quick-tag]').forEach((btn) => {
        btn.addEventListener('click', () => addTag(btn.dataset.quickTag));
    });
    renderTags();

    // 6. Checklist Items Manager (safe textContent rendering)
    const hiddenSubtasks = document.getElementById('hidden-task-subtasks');
    const itemsList = document.getElementById('form-subtasks-items-list');
    const stepInput = document.getElementById('input-form-new-step');
    const addStepBtn = document.getElementById('btn-form-add-step');
    const countBadge = document.getElementById('form-subtask-count');

    let subtasksData = [];
    try {
        subtasksData = JSON.parse(hiddenSubtasks?.value || '[]');
        if (!Array.isArray(subtasksData)) subtasksData = [];
    } catch (_) { subtasksData = []; }

    const iconStyles = [
        'bg-blue-50 text-blue-600 border border-blue-100 dark:bg-blue-950/60 dark:text-blue-300 dark:border-blue-900/50',
        'bg-purple-50 text-purple-600 border border-purple-100 dark:bg-purple-950/60 dark:text-purple-300 dark:border-purple-900/50',
        'bg-emerald-50 text-emerald-600 border border-emerald-100 dark:bg-emerald-950/60 dark:text-emerald-300 dark:border-emerald-900/50',
        'bg-amber-50 text-amber-600 border border-amber-100 dark:bg-amber-950/60 dark:text-amber-300 dark:border-amber-900/50',
        'bg-rose-50 text-rose-600 border border-rose-100 dark:bg-rose-950/60 dark:text-rose-300 dark:border-rose-900/50',
    ];

    function updateSubtasks() {
        hiddenSubtasks.value = JSON.stringify(subtasksData);
        if (countBadge) countBadge.textContent = subtasksData.length;
    }

    function renderSubtasksUI() {
        if (!itemsList) return;
        itemsList.innerHTML = '';
        if (subtasksData.length === 0) {
            const empty = document.createElement('div');
            empty.id = 'form-subtasks-empty';
            empty.className = 'rounded-xl border border-dashed border-slate-200 bg-white/60 py-3 text-center text-xs text-slate-400 dark:border-slate-700 dark:bg-slate-900/40';
            empty.textContent = 'No steps added yet. Type below to add milestones.';
            itemsList.appendChild(empty);
            return;
        }

        subtasksData.forEach((st, idx) => {
            const style = iconStyles[idx % iconStyles.length];
            const row = document.createElement('div');
            row.className = 'group flex items-center justify-between gap-2 rounded-xl border border-slate-200/70 bg-white p-2.5 text-xs shadow-2xs dark:border-slate-700/60 dark:bg-slate-900';
            row.dataset.formStId = st.id || `st_${idx}`;

            const left = document.createElement('div');
            left.className = 'flex items-center gap-2 min-w-0 flex-1';

            const badge = document.createElement('span');
            badge.className = `flex h-6 w-6 shrink-0 items-center justify-center rounded-lg text-[10px] font-extrabold ${style}`;
            badge.textContent = String(idx + 1);

            const titleSpan = document.createElement('span');
            titleSpan.className = 'truncate font-semibold text-slate-800 dark:text-slate-200';
            titleSpan.textContent = st.title || '';

            const removeBtn = document.createElement('button');
            removeBtn.type = 'button';
            removeBtn.className = 'btn-remove-form-st rounded-lg p-1 text-slate-400 opacity-70 transition hover:bg-rose-50 hover:text-rose-600 hover:opacity-100 dark:hover:bg-rose-950/50';
            removeBtn.title = 'Remove step';
            removeBtn.textContent = '✕';
            removeBtn.addEventListener('click', () => {
                subtasksData = subtasksData.filter((s) => s.id !== st.id);
                renderSubtasksUI();
                updateSubtasks();
            });

            left.appendChild(badge);
            left.appendChild(titleSpan);
            row.appendChild(left);
            row.appendChild(removeBtn);
            itemsList.appendChild(row);
        });
    }

    function addSubtask(title) {
        const clean = String(title || '').trim();
        if (!clean) return;
        const newId = 'st_' + Date.now().toString(36) + Math.random().toString(36).slice(2, 6);
        subtasksData.push({ id: newId, title: clean, completed: false });
        renderSubtasksUI();
        updateSubtasks();
        if (stepInput) stepInput.value = '';
    }

    root.querySelectorAll('.btn-remove-form-st').forEach((btn) => {
        btn.addEventListener('click', () => {
            const id = btn.closest('[data-form-st-id]')?.dataset.formStId;
            if (!id) return;
            subtasksData = subtasksData.filter((s) => String(s.id) !== String(id));
            renderSubtasksUI();
            updateSubtasks();
        });
    });

    addStepBtn?.addEventListener('click', () => addSubtask(stepInput?.value));
    stepInput?.addEventListener('keydown', (e) => {
        if (e.key === 'Enter') {
            e.preventDefault();
            addSubtask(stepInput.value);
        }
    });

    // 7. AI Suggest in Form
    const suggestBtn = document.getElementById('btn-small-form-ai-suggest');
    suggestBtn?.addEventListener('click', async () => {
        const title = titleInput?.value.trim();
        if (!title) {
            titleInput?.focus();
            return;
        }
        suggestBtn.disabled = true;
        suggestBtn.textContent = 'Analyzing...';
        try {
            const csrfToken = document.querySelector('meta[name="csrf-token"]')?.getAttribute('content');
            const res = await fetch('/tasks/ai/enhance', {
                method: 'POST',
                headers: {
                    'Content-Type': 'application/json',
                    'Accept': 'application/json',
                    'X-CSRF-TOKEN': csrfToken || '',
                },
                body: JSON.stringify({ title }),
            });
            if (res.ok) {
                const data = await res.json();
                if (data.priority) root.querySelector(`[data-priority-val="${data.priority}"]`)?.click();
                if (data.category) root.querySelector(`[data-category-val="${data.category}"]`)?.click();
            }
        } catch (_) {}
        finally {
            suggestBtn.disabled = false;
            suggestBtn.textContent = 'AI Suggest';
        }
    });

    // 8. AI Breakdown in Form
    const breakdownBtn = document.getElementById('btn-small-form-ai-breakdown');
    breakdownBtn?.addEventListener('click', async () => {
        const title = titleInput?.value.trim();
        if (!title) {
            titleInput?.focus();
            return;
        }
        breakdownBtn.disabled = true;
        breakdownBtn.textContent = 'Generating...';
        try {
            const csrfToken = document.querySelector('meta[name="csrf-token"]')?.getAttribute('content');
            const res = await fetch('/tasks/ai/breakdown', {
                method: 'POST',
                headers: {
                    'Content-Type': 'application/json',
                    'Accept': 'application/json',
                    'X-CSRF-TOKEN': csrfToken || '',
                },
                body: JSON.stringify({
                    title,
                    description: document.getElementById('task-desc-input')?.value || null,
                    category: hiddenCat?.value || null,
                }),
            });
            if (res.ok) {
                const data = await res.json();
                if (data.subtasks && Array.isArray(data.subtasks)) {
                    data.subtasks.forEach((s) => {
                        const sTitle = typeof s === 'string' ? s : (s.title || '');
                        if (sTitle) {
                            subtasksData.push({
                                id: 'st_' + Date.now().toString(36) + Math.random().toString(36).slice(2, 6),
                                title: sTitle,
                                completed: false,
                            });
                        }
                    });
                    renderSubtasksUI();
                    updateSubtasks();
                }
            }
        } catch (_) {}
        finally {
            breakdownBtn.disabled = false;
            breakdownBtn.textContent = 'AI Breakdown';
        }
    });
})();
</script>
