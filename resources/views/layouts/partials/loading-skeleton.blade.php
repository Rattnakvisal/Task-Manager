    {{-- Global application loading skeleton --}}
    <div id="page-loading-skeleton" class="page-loading-skeleton fixed inset-0 z-[100] bg-[#f6f8fc] dark:bg-slate-950" role="status" aria-live="polite" aria-label="Loading workspace">
        <span class="sr-only">Loading workspace...</span>
        <div class="min-h-screen lg:grid lg:grid-cols-[260px_minmax(0,1fr)]">
            <aside class="hidden border-r border-slate-200/80 bg-white p-5 dark:border-slate-800 dark:bg-slate-900 lg:block">
                <div class="flex items-center gap-3 border-b border-slate-100 pb-5 dark:border-slate-800">
                    <span class="skeleton-block h-10 w-10 rounded-xl"></span>
                    <div class="flex-1 space-y-2">
                        <span class="skeleton-block block h-3.5 w-28 rounded-full"></span>
                        <span class="skeleton-block block h-2.5 w-20 rounded-full"></span>
                    </div>
                </div>
                <div class="mt-8 space-y-3">
                    @for ($i = 0; $i < 6; $i++)
                        <div class="flex items-center gap-3 rounded-xl px-2 py-2">
                            <span class="skeleton-block h-8 w-8 rounded-lg"></span>
                            <span class="skeleton-block h-3 flex-1 rounded-full"></span>
                        </div>
                    @endfor
                </div>
            </aside>

            <section>
                <div class="flex h-[72px] items-center justify-between border-b border-slate-200/80 bg-white px-4 dark:border-slate-800 dark:bg-slate-900 sm:px-6 lg:px-8">
                    <div class="space-y-2">
                        <span class="skeleton-block block h-4 w-36 rounded-full"></span>
                        <span class="skeleton-block block h-2.5 w-52 max-w-[50vw] rounded-full"></span>
                    </div>
                    <div class="flex items-center gap-2">
                        <span class="skeleton-block hidden h-10 w-44 rounded-xl sm:block"></span>
                        <span class="skeleton-block h-10 w-10 rounded-xl"></span>
                        <span class="skeleton-block h-10 w-10 rounded-xl"></span>
                    </div>
                </div>

                <div class="mx-auto max-w-[1600px] space-y-6 p-4 sm:p-6 lg:p-8">
                    <div class="grid grid-cols-2 gap-3 lg:grid-cols-4">
                        @for ($i = 0; $i < 4; $i++)
                            <div class="rounded-2xl border border-slate-200/80 bg-white p-4 dark:border-slate-800 dark:bg-slate-900">
                                <div class="flex items-center justify-between">
                                    <span class="skeleton-block h-9 w-9 rounded-xl"></span>
                                    <span class="skeleton-block h-2.5 w-12 rounded-full"></span>
                                </div>
                                <span class="skeleton-block mt-5 block h-6 w-16 rounded-lg"></span>
                                <span class="skeleton-block mt-2 block h-2.5 w-24 rounded-full"></span>
                            </div>
                        @endfor
                    </div>

                    <div class="grid gap-6 xl:grid-cols-[1.5fr_1fr]">
                        <div class="rounded-2xl border border-slate-200/80 bg-white p-5 dark:border-slate-800 dark:bg-slate-900">
                            <div class="flex items-center justify-between">
                                <span class="skeleton-block h-4 w-36 rounded-full"></span>
                                <span class="skeleton-block h-8 w-20 rounded-lg"></span>
                            </div>
                            <div class="mt-6 space-y-4">
                                @for ($i = 0; $i < 5; $i++)
                                    <div class="flex items-center gap-3">
                                        <span class="skeleton-block h-9 w-9 rounded-xl"></span>
                                        <div class="flex-1 space-y-2">
                                            <span class="skeleton-block block h-3 w-3/4 rounded-full"></span>
                                            <span class="skeleton-block block h-2.5 w-1/3 rounded-full"></span>
                                        </div>
                                    </div>
                                @endfor
                            </div>
                        </div>
                        <div class="rounded-2xl border border-slate-200/80 bg-white p-5 dark:border-slate-800 dark:bg-slate-900">
                            <span class="skeleton-block block h-4 w-32 rounded-full"></span>
                            <span class="skeleton-block mx-auto mt-8 block h-36 w-36 rounded-full"></span>
                            <div class="mt-8 space-y-3">
                                <span class="skeleton-block block h-3 w-full rounded-full"></span>
                                <span class="skeleton-block block h-3 w-4/5 rounded-full"></span>
                                <span class="skeleton-block block h-3 w-2/3 rounded-full"></span>
                            </div>
                        </div>
                    </div>
                </div>
            </section>
        </div>
    </div>
