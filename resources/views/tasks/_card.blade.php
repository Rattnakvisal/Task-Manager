@php
    $priorityColors = [
        'low' => 'bg-emerald-50 text-emerald-700 border-emerald-200/80 dark:bg-emerald-950/40 dark:text-emerald-300 dark:border-emerald-900/50',
        'medium' => 'bg-amber-50 text-amber-700 border-amber-200/80 dark:bg-amber-950/40 dark:text-amber-300 dark:border-amber-900/50',
        'high' => 'bg-rose-50 text-rose-700 border-rose-200/80 dark:bg-rose-950/40 dark:text-rose-300 dark:border-rose-900/50',
    ];

    $priorityDots = [
        'low' => 'bg-emerald-500',
        'medium' => 'bg-amber-500',
        'high' => 'bg-rose-500',
    ];

    $priorityStrip = [
        'low' => 'bg-emerald-500/80',
        'medium' => 'bg-amber-500/80',
        'high' => 'bg-rose-500',
    ];

    $categoryColors = [
        'Work' => 'bg-indigo-50 text-indigo-700 border-indigo-200/80 dark:bg-indigo-950/50 dark:text-indigo-300 dark:border-indigo-800/70',
        'Personal' => 'bg-purple-50 text-purple-700 border-purple-200/80 dark:bg-purple-950/50 dark:text-purple-300 dark:border-purple-800/70',
        'Urgent' => 'bg-rose-50 text-rose-700 border-rose-200/80 dark:bg-rose-950/50 dark:text-rose-300 dark:border-rose-800/70',
        'Design' => 'bg-pink-50 text-pink-700 border-pink-200/80 dark:bg-pink-950/50 dark:text-pink-300 dark:border-pink-800/70',
        'Dev' => 'bg-sky-50 text-sky-700 border-sky-200/80 dark:bg-sky-950/50 dark:text-sky-300 dark:border-sky-800/70',
        'Study' => 'bg-teal-50 text-teal-700 border-teal-200/80 dark:bg-teal-950/50 dark:text-teal-300 dark:border-teal-800/70',
        'Finance' => 'bg-emerald-50 text-emerald-700 border-emerald-200/80 dark:bg-emerald-950/50 dark:text-emerald-300 dark:border-emerald-800/70',
    ];

    $dueLabel = null;
    $dueStyle = 'border-slate-200/80 bg-slate-50 text-slate-600 dark:border-slate-800 dark:bg-slate-800/70 dark:text-slate-300';
    if ($task->due_date) {
        if ($task->is_overdue) {
            $dueLabel = $task->due_date->format('M d') . ' · Overdue';
            $dueStyle = 'border-rose-200/90 bg-rose-50 text-rose-700 dark:border-rose-900/60 dark:bg-rose-950/50 dark:text-rose-300';
        } elseif ($task->due_date->isToday()) {
            $dueLabel = 'Today';
            $dueStyle = 'border-indigo-200/90 bg-indigo-50 text-indigo-700 dark:border-indigo-900/60 dark:bg-indigo-950/50 dark:text-indigo-300';
        } elseif ($task->due_date->isTomorrow()) {
            $dueLabel = 'Tomorrow';
            $dueStyle = 'border-sky-200/90 bg-sky-50 text-sky-700 dark:border-sky-900/60 dark:bg-sky-950/50 dark:text-sky-300';
        } else {
            $dueLabel = $task->due_date->format('M d');
        }
    }

    $taskTags = is_array($task->tags) ? array_values(array_filter($task->tags)) : [];
    $searchBlob = implode(' ', array_filter([
        $task->title,
        $task->description,
        $task->category,
        $task->priority,
        implode(' ', $taskTags),
    ]));
@endphp

<div
    class="task-card group relative rounded-2xl border border-slate-200/85 bg-white p-4 shadow-2xs transition-all hover:border-indigo-200/90 dark:border-slate-800 dark:bg-slate-900 dark:hover:border-slate-700 {{ $task->status === 'completed' ? 'opacity-85 bg-slate-50/60 dark:bg-slate-900/70' : '' }} {{ $task->is_pinned ? 'is-pinned-card' : '' }}"
    draggable="true"
    data-task-id="{{ $task->id }}"
    data-task-status="{{ $task->status }}"
    data-search-text="{{ $searchBlob }}"
    id="task-card-{{ $task->id }}"
>
    {{-- Left Priority Accent Bar --}}
    <span class="pointer-events-none absolute bottom-4 left-0 top-4 w-1 rounded-r-full {{ $priorityStrip[$task->priority] ?? 'bg-slate-300' }}"></span>

    {{-- Card Header: Badges, Pin, Quick Menu & Complete --}}
    <div class="mb-2.5 flex items-center justify-between gap-2 pl-1.5">
        <div class="flex flex-wrap items-center gap-1.5">
            @if ($task->category)
                <span class="rounded-full border px-2.5 py-0.5 text-[10.5px] font-bold tracking-wide {{ $categoryColors[$task->category] ?? 'bg-slate-100 text-slate-700 border-slate-200 dark:bg-slate-800 dark:text-slate-300 dark:border-slate-700' }}">
                    {{ $task->category }}
                </span>
            @endif

            <span class="inline-flex items-center gap-1 rounded-full border px-2 py-0.5 text-[10px] font-bold uppercase tracking-wider {{ $priorityColors[$task->priority] ?? 'bg-slate-100 text-slate-600 border-slate-200' }}">
                <span class="h-1.5 w-1.5 rounded-full {{ $priorityDots[$task->priority] ?? 'bg-slate-400' }}"></span>
                {{ $task->priority }}
            </span>
        </div>

        <div class="flex items-center gap-1">
            {{-- Pin toggle button --}}
            <button
                type="button"
                data-toggle-pin-id="{{ $task->id }}"
                class="flex h-6 w-6 items-center justify-center rounded-lg transition {{ $task->is_pinned ? 'bg-amber-50 text-amber-500 dark:bg-amber-950/40' : 'text-slate-300 hover:bg-slate-100 hover:text-amber-500 dark:text-slate-600 dark:hover:bg-slate-800' }}"
                title="{{ $task->is_pinned ? 'Unpin' : 'Pin to top' }}"
            >
                <x-icon name="pin" class="h-3.5 w-3.5" />
            </button>

            {{-- Card Quick Actions Dropdown --}}
            <div class="relative" data-dropdown>
                <button
                    type="button"
                    data-dropdown-toggle
                    aria-haspopup="menu"
                    aria-expanded="false"
                    class="flex h-6 w-6 items-center justify-center rounded-lg text-slate-400 transition hover:bg-slate-100 hover:text-slate-700 dark:text-slate-500 dark:hover:bg-slate-800 dark:hover:text-slate-200"
                    title="More actions"
                >
                    <x-icon name="more-horizontal" class="h-3.5 w-3.5" />
                </button>
                <div class="wm-dropdown-panel absolute right-0 top-7 z-40 hidden w-48" data-dropdown-menu role="menu">
                    <a href="{{ route('tasks.show', $task) }}" role="menuitem" class="wm-dropdown-item">
                        <x-icon name="eye" class="h-3.5 w-3.5 text-indigo-500" />
                        <span data-i18n="open_details">Open Details</span>
                    </a>
                    <a href="{{ route('focus', ['task' => $task->id]) }}" role="menuitem" class="wm-dropdown-item">
                        <x-icon name="timer" class="h-3.5 w-3.5 text-violet-500" />
                        <span data-i18n="start_focus_session">Start Focus</span>
                    </a>
                    <button type="button" role="menuitem" data-edit-task-id="{{ $task->id }}" class="wm-dropdown-item">
                        <x-icon name="edit" class="h-3.5 w-3.5 text-blue-500" />
                        <span data-i18n="edit_task">Edit Task</span>
                    </button>

                    <div class="wm-dropdown-divider"></div>

                    @if ($task->status !== 'pending')
                        <button type="button" role="menuitem" data-quick-status-id="{{ $task->id }}" data-quick-status-val="pending" class="wm-dropdown-item">
                            <span class="wm-opt-dot wm-opt-dot--amber"></span>
                            <span data-i18n="move_to_pending">Move to Pending</span>
                        </button>
                    @endif
                    @if ($task->status !== 'in_progress')
                        <button type="button" role="menuitem" data-quick-status-id="{{ $task->id }}" data-quick-status-val="in_progress" class="wm-dropdown-item">
                            <span class="wm-opt-dot wm-opt-dot--blue"></span>
                            <span data-i18n="move_to_progress">Move to In Progress</span>
                        </button>
                    @endif
                    @if ($task->status !== 'completed')
                        <button type="button" role="menuitem" data-quick-status-id="{{ $task->id }}" data-quick-status-val="completed" class="wm-dropdown-item">
                            <span class="wm-opt-dot wm-opt-dot--emerald"></span>
                            <span data-i18n="move_to_completed">Mark as Completed</span>
                        </button>
                    @endif

                    <div class="wm-dropdown-divider"></div>

                    <button type="button" role="menuitem" data-copy-task-url="{{ route('tasks.show', $task) }}" class="wm-dropdown-item">
                        <x-icon name="copy" class="h-3.5 w-3.5 text-slate-400" />
                        <span data-i18n="copy_task_link">Copy Task Link</span>
                    </button>

                    <form method="POST" action="{{ route('tasks.destroy', $task) }}" data-confirm="Delete this task?">
                        @csrf
                        @method('DELETE')
                        <button type="submit" role="menuitem" class="wm-dropdown-item wm-dropdown-item--danger">
                            <x-icon name="trash" class="h-3.5 w-3.5" />
                            <span>Delete Task</span>
                        </button>
                    </form>
                </div>
            </div>

            {{-- 1-Click Complete Checkbox --}}
            <button
                type="button"
                data-toggle-complete-id="{{ $task->id }}"
                class="card-complete-checkbox flex h-6 w-6 items-center justify-center rounded-lg border transition {{ $task->status === 'completed' ? 'border-emerald-500 bg-emerald-500 text-white shadow-sm shadow-emerald-500/25' : 'border-slate-300 bg-white hover:border-emerald-500 dark:border-slate-700 dark:bg-slate-800' }}"
                title="{{ $task->status === 'completed' ? 'Mark as incomplete' : 'Mark as complete' }}"
            >
                @if ($task->status === 'completed')
                    <x-icon name="check" class="h-3.5 w-3.5" />
                @endif
            </button>
        </div>
    </div>

    {{-- Task Title --}}
    <h4
        class="pl-1.5 text-[14.5px] font-bold leading-snug text-slate-950 transition dark:text-white {{ $task->status === 'completed' ? 'task-completed-text' : '' }}"
        id="card-title-{{ $task->id }}"
    >
        <a href="{{ route('tasks.show', $task) }}" class="transition hover:text-indigo-600 dark:hover:text-indigo-400">{{ $task->title }}</a>
    </h4>

    {{-- Description --}}
    @if ($task->description && $task->description !== 'Created via Nova in WorkMind.')
        <p class="mt-1.5 line-clamp-2 pl-1.5 text-xs leading-relaxed text-slate-500 dark:text-slate-400">
            {{ $task->description }}
        </p>
    @endif

    {{-- Tags Chips --}}
    @if (count($taskTags) > 0)
        <div class="mt-2.5 flex flex-wrap items-center gap-1 pl-1.5">
            @foreach (array_slice($taskTags, 0, 3) as $tTag)
                <span class="inline-flex items-center rounded-md bg-slate-100 px-1.5 py-0.5 text-[10px] font-semibold text-slate-600 dark:bg-slate-800 dark:text-slate-400">
                    #{{ $tTag }}
                </span>
            @endforeach
            @if (count($taskTags) > 3)
                <span class="rounded-md bg-slate-100 px-1.5 py-0.5 text-[10px] font-bold text-slate-500 dark:bg-slate-800 dark:text-slate-400">
                    +{{ count($taskTags) - 3 }}
                </span>
            @endif
        </div>
    @endif

    {{-- 1-Click AI Breakdown Trigger when no subtasks --}}
    @if ($task->subtasks_count === 0 && $task->status !== 'completed')
        <div class="mt-2.5 pl-1.5" id="ai-breakdown-slot-{{ $task->id }}">
            <button
                type="button"
                data-ai-card-breakdown="{{ $task->id }}"
                class="ai-card-btn inline-flex items-center gap-1.5 rounded-lg border border-purple-200/80 bg-purple-50/70 px-2.5 py-1 text-[11px] font-semibold text-purple-700 transition hover:border-purple-300 hover:bg-purple-100 hover:shadow-2xs dark:border-purple-900/50 dark:bg-purple-950/40 dark:text-purple-300 dark:hover:bg-purple-900/60"
                title="Generate smart subtasks with AI"
            >
                <x-icon name="sparkles" class="h-3 w-3 text-purple-600 dark:text-purple-400" />
                <span class="ai-btn-text">AI Breakdown</span>
            </button>
        </div>
    @endif

    {{-- Subtasks / Checklist container slot --}}
    <div class="pl-1.5" id="card-subtasks-container-{{ $task->id }}">
        @if ($task->subtasks_count > 0)
            <div class="mt-3 rounded-xl border border-slate-100 bg-slate-50/85 p-2.5 dark:border-slate-800/90 dark:bg-slate-800/45">
                <div class="flex items-center justify-between text-[11px] font-bold text-slate-600 dark:text-slate-300">
                    <span class="flex items-center gap-1.5">
                        <x-icon name="check-circle" class="h-3.5 w-3.5 text-emerald-500" />
                        <span>Checklist (<span id="card-completed-count-{{ $task->id }}">{{ $task->completed_subtasks_count }}</span>/<span id="card-total-count-{{ $task->id }}">{{ $task->subtasks_count }}</span>)</span>
                    </span>
                    <span class="font-extrabold text-emerald-600 dark:text-emerald-400" id="card-progress-text-{{ $task->id }}">{{ $task->subtasks_progress }}%</span>
                </div>

                <div class="mt-1.5 h-1.5 w-full overflow-hidden rounded-full bg-slate-200/90 dark:bg-slate-700">
                    <div id="card-progress-bar-{{ $task->id }}" class="h-full rounded-full bg-gradient-to-r from-emerald-500 to-teal-400 transition-all duration-300" style="width: {{ $task->subtasks_progress }}%"></div>
                </div>

                <div class="mt-2 space-y-1.5 max-h-28 overflow-y-auto pr-1" id="card-subtasks-list-{{ $task->id }}">
                    @foreach ($task->subtasks as $st)
                        <label class="flex items-center gap-2 cursor-pointer text-[11px] text-slate-600 hover:text-slate-900 dark:text-slate-400 dark:hover:text-slate-200">
                            <input
                                type="checkbox"
                                data-task-subtask-toggle="{{ $task->id }}"
                                data-subtask-id="{{ $st['id'] ?? '' }}"
                                @checked(!empty($st['completed']))
                                class="h-3.5 w-3.5 rounded border-slate-300 text-emerald-600 focus:ring-emerald-500 dark:border-slate-700"
                            >
                            <span class="truncate {{ !empty($st['completed']) ? 'line-through text-slate-400' : '' }}">
                                {{ $st['title'] ?? '' }}
                            </span>
                        </label>
                    @endforeach
                </div>
            </div>
        @endif
    </div>

    {{-- Card Footer: Due Chip & Quick Actions --}}
    <div class="mt-3 flex items-center justify-between border-t border-slate-100 pl-1.5 pt-2.5 text-xs dark:border-slate-800/80">
        <div class="flex items-center gap-1.5">
            @if ($dueLabel)
                <span class="inline-flex items-center gap-1 rounded-lg border px-2 py-0.5 text-[10.5px] font-bold {{ $dueStyle }}">
                    <x-icon name="calendar" class="h-3 w-3" />
                    <span>{{ $dueLabel }}</span>
                </span>
            @else
                <span class="text-[11px] font-medium text-slate-400 dark:text-slate-500">
                    #{{ $task->id }}
                </span>
            @endif
        </div>

        <div class="flex items-center gap-1 opacity-85 transition group-hover:opacity-100">
            @if ($task->status !== 'completed')
                <button
                    type="button"
                    data-toggle-complete-id="{{ $task->id }}"
                    class="inline-flex items-center gap-1 rounded-lg border border-emerald-200/80 bg-emerald-50/85 px-2 py-1 text-[10.5px] font-bold text-emerald-700 transition hover:bg-emerald-100 hover:text-emerald-800 dark:border-emerald-800/60 dark:bg-emerald-950/40 dark:text-emerald-300 dark:hover:bg-emerald-900/60"
                    title="Mark as Done"
                >
                    <x-icon name="check" class="h-3 w-3" />
                    <span>Done</span>
                </button>
            @endif

            <a
                href="{{ route('focus', ['task' => $task->id]) }}"
                class="rounded-lg p-1.5 text-slate-400 transition hover:bg-indigo-50 hover:text-indigo-600 dark:hover:bg-indigo-950/50 dark:hover:text-indigo-400"
                title="Start Focus Session"
            >
                <x-icon name="timer" class="h-3.5 w-3.5" />
            </a>

            <button
                type="button"
                data-edit-task-id="{{ $task->id }}"
                class="rounded-lg p-1.5 text-slate-400 transition hover:bg-blue-50 hover:text-blue-600 dark:hover:bg-slate-800 dark:hover:text-blue-400"
                title="Edit Task"
            >
                <x-icon name="edit" class="h-3.5 w-3.5" />
            </button>
        </div>
    </div>
</div>
