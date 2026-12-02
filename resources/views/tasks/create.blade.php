@extends('layouts.app')

@section('title', 'Create Task - WorkMind')

@section('content')
<div class="mx-auto max-w-2xl space-y-4 pb-12">
    {{-- Top Bar Navigation --}}
    <nav class="flex items-center justify-between gap-3">
        <a href="{{ route('tasks.index') }}"
            class="group inline-flex items-center gap-1.5 rounded-xl border border-slate-200/90 bg-white px-3.5 py-2 text-xs font-bold text-slate-700 shadow-2xs transition hover:border-slate-300 hover:bg-slate-50 dark:border-slate-800 dark:bg-slate-900 dark:text-slate-300 dark:hover:bg-slate-800"
            title="Back to tasks">
            <x-icon name="arrow-left" class="h-3.5 w-3.5 transition group-hover:-translate-x-0.5" />
            <span>Back to Tasks</span>
        </a>

        <span class="inline-flex items-center gap-1.5 rounded-full border border-blue-200/80 bg-blue-50/80 px-3 py-1 text-[11px] font-extrabold uppercase tracking-wider text-blue-700 dark:border-blue-900/60 dark:bg-blue-950/50 dark:text-blue-300">
            <span class="h-1.5 w-1.5 rounded-full bg-blue-500"></span>
            New Task
        </span>
    </nav>

    {{-- Main Form Card --}}
    <div class="overflow-hidden rounded-3xl border border-slate-200/80 bg-white shadow-[0_12px_36px_-18px_rgba(15,23,42,0.18)] dark:border-slate-800 dark:bg-slate-900">
        <div class="h-1.5 bg-gradient-to-r from-blue-600 via-indigo-600 to-violet-600"></div>

        <div class="border-b border-slate-100 bg-gradient-to-br from-slate-50/90 via-white to-blue-50/40 px-6 py-5 sm:px-7 dark:border-slate-800 dark:from-slate-900 dark:via-slate-900 dark:to-indigo-950/20">
            <div class="flex items-center justify-between gap-4">
                <div>
                    <p class="text-[10px] font-extrabold uppercase tracking-[0.18em] text-blue-600 dark:text-blue-400">Workspace Planner</p>
                    <h1 class="mt-1 text-xl font-black tracking-tight text-slate-950 sm:text-2xl dark:text-white" data-i18n="create_task">
                        Create Task
                    </h1>
                    <p class="mt-1 text-xs leading-5 text-slate-500 dark:text-slate-400">
                        Structure your goal, priority, schedule, tags, and actionable milestones in one clean flow.
                    </p>
                </div>
                <span class="flex h-12 w-12 shrink-0 items-center justify-center rounded-2xl bg-gradient-to-br from-blue-600 to-indigo-600 text-white shadow-lg shadow-blue-600/25">
                    <x-icon name="plus" class="h-5 w-5" />
                </span>
            </div>
        </div>

        <form method="POST" action="{{ route('tasks.store') }}" data-task-form novalidate autocomplete="off" class="space-y-5 p-6 sm:p-7">
            @csrf
            @include('tasks._form')

            <div class="flex items-center justify-end gap-2.5 border-t border-slate-100 pt-5 dark:border-slate-800">
                <a href="{{ route('tasks.index') }}"
                    class="inline-flex h-10 items-center justify-center rounded-xl border border-slate-200 bg-white px-4 text-xs font-bold text-slate-600 transition hover:bg-slate-50 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300 dark:hover:bg-slate-750"
                    data-i18n="cancel">
                    Cancel
                </a>
                <button type="submit"
                    class="inline-flex h-10 items-center justify-center gap-1.5 rounded-xl bg-gradient-to-r from-blue-600 to-indigo-600 px-6 text-xs font-extrabold text-white shadow-md shadow-blue-600/25 transition hover:from-blue-700 hover:to-indigo-700 active:scale-95">
                    <x-icon name="check" class="h-3.5 w-3.5" />
                    <span data-i18n="create_task">Create Task</span>
                </button>
            </div>
        </form>
    </div>
</div>
@endsection
