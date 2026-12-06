    {{-- =========================================================
        CLIENT-SIDE INTERACTIVE CALENDAR ENGINE
    ========================================================== --}}
    <script nonce="{{ Vite::cspNonce() }}">
        document.addEventListener('DOMContentLoaded', () => {
            const rawTasksData = document.getElementById('calendar-tasks-data')?.textContent || '[]';
            let tasks = [];
            try {
                tasks = JSON.parse(rawTasksData);
            } catch (e) {
                console.error('Failed to parse calendar tasks data:', e);
            }

            const csrfToken = document.querySelector('meta[name="csrf-token"]')?.getAttribute('content');
            const calendar = document.getElementById('calendar-app');
            const { currentMonth: currentMonthStr, today: todayStr, selectedDate } = calendar.dataset;
            let selectedDateStr = selectedDate;
            let currentView = 'month'; // 'month', 'week', 'agenda'
            let iosView = 'day'; // 'day', 'month', 'agenda'
            let isIosMonthExpanded = false;

            // Filters
            let searchQuery = '';
            let filterPriority = '';
            let filterStatus = '';
            let filterCategory = '';

            // Week state
            let currentWeekStartDate = getMondayOfWeek(parseCalendarDate(selectedDateStr));

            // -------------------------------------------------------------
            // Helper: Date operations
            // -------------------------------------------------------------
            function getMondayOfWeek(date) {
                const d = new Date(date);
                const day = d.getDay();
                const diff = d.getDate() - day + (day === 0 ? -6 : 1);
                return new Date(d.setDate(diff));
            }

            function formatDateISO(d) {
                const year = d.getFullYear();
                const month = String(d.getMonth() + 1).padStart(2, '0');
                const day = String(d.getDate()).padStart(2, '0');
                return `${year}-${month}-${day}`;
            }

            function parseCalendarDate(dateStr) {
                return new Date(`${dateStr}T00:00:00`);
            }

            function formatHumanDate(dateStr) {
                return parseCalendarDate(dateStr).toLocaleDateString('en-US', { weekday: 'short', month: 'short', day: 'numeric', year: 'numeric' });
            }

            // -------------------------------------------------------------
            // Filter Evaluation
            // -------------------------------------------------------------
            function taskMatchesFilters(task) {
                if (searchQuery) {
                    const q = searchQuery.toLowerCase();
                    const titleMatch = (task.title || '').toLowerCase().includes(q);
                    const descMatch = (task.description || '').toLowerCase().includes(q);
                    const catMatch = (task.category || '').toLowerCase().includes(q);
                    if (!titleMatch && !descMatch && !catMatch) return false;
                }
                if (filterPriority && task.priority !== filterPriority) return false;
                if (filterStatus && task.status !== filterStatus) return false;
                if (filterCategory && task.category !== filterCategory) return false;
                return true;
            }

            // -------------------------------------------------------------
            // Drag and Drop Rescheduling Engine (Desktop)
            // -------------------------------------------------------------
            let draggedTask = null;
            let dropCell = null;
            const dropClasses = ['outline-2', 'outline-blue-500', 'bg-blue-100/40', 'dark:bg-blue-900/40'];

            calendar.addEventListener('dragstart', (e) => {
                draggedTask = e.target.closest('[draggable="true"][data-task-id]');
                if (!draggedTask) return;
                e.dataTransfer.setData('text/plain', draggedTask.dataset.taskId);
                e.dataTransfer.effectAllowed = 'move';
                draggedTask.classList.add('opacity-40');
            });

            calendar.addEventListener('dragover', (e) => {
                const cell = e.target.closest('[data-calendar-date]');
                if (!draggedTask || !cell) return;
                e.preventDefault();
                e.dataTransfer.dropEffect = 'move';
                if (dropCell !== cell) {
                    dropCell?.classList.remove(...dropClasses);
                    dropCell = cell;
                    dropCell.classList.add(...dropClasses);
                }
            });

            calendar.addEventListener('dragleave', (e) => {
                if (dropCell && !dropCell.contains(e.relatedTarget)) {
                    dropCell.classList.remove(...dropClasses);
                    dropCell = null;
                }
            });

            calendar.addEventListener('drop', (e) => {
                const cell = e.target.closest('[data-calendar-date]');
                if (!draggedTask || !cell) return;
                e.preventDefault();
                rescheduleTask(draggedTask.dataset.taskId, cell.dataset.calendarDate);
            });

            calendar.addEventListener('dragend', () => {
                draggedTask?.classList.remove('opacity-40');
                dropCell?.classList.remove(...dropClasses);
                draggedTask = null;
                dropCell = null;
            });

            let rescheduleInProgress = false;

            async function rescheduleTask(taskId, targetDate) {
                const task = tasks.find(t => String(t.id) === String(taskId));
                if (!task || rescheduleInProgress || task.due_date === targetDate) return;

                const endDate = task.end_date ? new Date(
                    Date.parse(targetDate) + Date.parse(task.end_date) - Date.parse(task.due_date)
                ).toISOString().slice(0, 10) : null;
                const dueDate = task.has_due_date || !task.end_date ? targetDate : null;
                rescheduleInProgress = true;

                try {
                    const response = await fetch(task.quick_update_url, {
                        method: 'PATCH',
                        headers: {
                            'Content-Type': 'application/json',
                            'Accept': 'application/json',
                            'X-CSRF-TOKEN': csrfToken,
                        },
                        body: JSON.stringify({
                            due_date: dueDate,
                            end_date: endDate,
                        }),
                    });

                    if (!response.ok) throw new Error('Reschedule failed');
                    const url = new URL(window.location.href);
                    url.searchParams.delete('month');
                    url.searchParams.set('date', targetDate);
                    url.hash = '';
                    window.location.assign(url);
                } catch {
                    if (activeDrawerTask === task) openTaskPreview(task.id);
                    window.showToast?.('error', 'Could not update the task date. Try again.');
                    rescheduleInProgress = false;
                }
            }

            // -------------------------------------------------------------
            // Month View Live Filter & Highlight (Desktop)
            // -------------------------------------------------------------
            function updateMonthGridChips() {
                document.querySelectorAll('.month-cell[data-calendar-date]').forEach(cell => {
                    const cellDate = cell.dataset.calendarDate;
                    const container = cell.querySelector('[data-day-tasks-container]');
                    if (!container) return;

                    const dayTasks = tasks.filter(t => t.due_date === cellDate && taskMatchesFilters(t));
                    container.innerHTML = '';

                    dayTasks.slice(0, 3).forEach(task => {
                        const chip = document.createElement('div');
                        chip.setAttribute('draggable', 'true');
                        chip.dataset.taskId = task.id;
                        chip.dataset.previewTaskId = task.id;
                        chip.className = `task-chip hidden sm:flex items-center gap-1.5 truncate rounded-lg px-2 py-1 text-[11px] font-semibold border transition duration-150 cursor-grab active:cursor-grabbing hover:shadow-xs ${
                            task.status === 'completed'
                                ? 'border-emerald-200 bg-emerald-50 text-emerald-700 line-through dark:border-emerald-900/40 dark:bg-emerald-950/40 dark:text-emerald-400'
                                : 'border-slate-200/70 bg-slate-50 text-slate-800 hover:border-slate-300 dark:border-slate-750 dark:bg-slate-800 dark:text-slate-200'
                        }`;
                        chip.title = `${task.title} (${task.priority} Priority)`;

                        const dotColor = task.priority === 'high' ? 'bg-rose-500' : (task.priority === 'medium' ? 'bg-amber-500' : 'bg-emerald-500');
                        chip.innerHTML = `
                            <span class="h-1.5 w-1.5 rounded-full shrink-0 ${dotColor}"></span>
                            <span class="truncate">${escapeHtml(task.title)}</span>
                        `;
                        container.appendChild(chip);
                    });

                    if (dayTasks.length > 3) {
                        const moreBtn = document.createElement('button');
                        moreBtn.type = 'button';
                        moreBtn.dataset.selectCalendarDate = cellDate;
                        moreBtn.className = 'hidden sm:block text-[10px] font-bold text-blue-600 dark:text-blue-400 px-1 hover:underline cursor-pointer';
                        moreBtn.textContent = `+${dayTasks.length - 3} more`;
                        container.appendChild(moreBtn);
                    }
                });
            }

            // -------------------------------------------------------------
            // Day Selection & Day Inspector (Desktop)
            // -------------------------------------------------------------
            function selectCalendarDate(dateStr) {
                selectedDateStr = dateStr;

                // Visual cell highlight in desktop month grid
                document.querySelectorAll('.month-cell').forEach(cell => {
                    const isSelected = cell.dataset.calendarDate === dateStr;
                    cell.classList.toggle('ring-2', isSelected);
                    cell.classList.toggle('ring-blue-600', isSelected);
                    cell.classList.toggle('shadow-md', isSelected);
                });
                renderDayInspector(dateStr);
                renderIosView();
            }

            function renderDayInspector(dateStr) {
                const heading = document.getElementById('inspector-date-heading');
                const sub = document.getElementById('inspector-date-sub');
                const badge = document.getElementById('inspector-badge-label');
                const list = document.getElementById('inspector-tasks-list');
                const pText = document.getElementById('inspector-progress-text');
                const pBar = document.getElementById('inspector-progress-bar');
                if (!heading || !list) return;

                const isToday = dateStr === todayStr;
                heading.textContent = isToday ? 'Today' : formatHumanDate(dateStr);
                if (sub) sub.textContent = formatHumanDate(dateStr);
                if (badge) badge.textContent = isToday ? 'Current Day' : 'Selected Date';

                const dayTasks = tasks.filter(t => t.due_date === dateStr);
                const total = dayTasks.length;
                const completed = dayTasks.filter(t => t.status === 'completed').length;
                const progressPct = total > 0 ? Math.round((completed / total) * 100) : 0;

                if (pText) pText.textContent = `${completed}/${total} completed (${progressPct}%)`;
                if (pBar) pBar.style.width = `${progressPct}%`;

                list.innerHTML = '';
                if (dayTasks.length === 0) {
                    list.innerHTML = `
                        <div class="py-10 text-center">
                            <span class="mx-auto flex h-10 w-10 items-center justify-center rounded-xl bg-slate-100 text-slate-400 dark:bg-slate-800 dark:text-slate-500">
                                <svg class="h-5 w-5" fill="none" viewBox="0 0 24 24" stroke="currentColor"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M8 7V3m8 4V3m-9 8h10M5 21h14a2 2 0 002-2V7a2 2 0 00-2-2H5a2 2 0 00-2 2v12a2 2 0 002 2z"/></svg>
                            </span>
                            <p class="mt-3 text-xs font-bold text-slate-700 dark:text-slate-300">No tasks for this day</p>
                            <p class="mt-1 text-[11px] text-slate-400">Enjoy some focus time or add a new task.</p>
                            <button type="button" data-add-task-date="${dateStr}" class="mt-3 inline-flex items-center gap-1.5 rounded-xl bg-blue-50 px-3 py-1.5 text-xs font-bold text-blue-600 hover:bg-blue-100 dark:bg-blue-950 dark:text-blue-300 transition">
                                <svg class="h-3.5 w-3.5" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2.5"><path stroke-linecap="round" stroke-linejoin="round" d="M12 4v16m8-8H4" /></svg>
                                <span>Schedule Task</span>
                            </button>
                        </div>
                    `;
                    return;
                }

                dayTasks.forEach(task => {
                    const card = document.createElement('div');
                    card.className = 'group rounded-2xl border border-slate-200/80 bg-white p-3.5 shadow-2xs transition hover:border-slate-300 dark:border-slate-800 dark:bg-slate-850 dark:hover:border-slate-700';

                    const isDone = task.status === 'completed';
                    const priorityColor = task.priority === 'high' ? 'bg-rose-50 text-rose-700 ring-rose-500/20' : (task.priority === 'medium' ? 'bg-amber-50 text-amber-700 ring-amber-500/20' : 'bg-emerald-50 text-emerald-700 ring-emerald-500/20');

                    card.innerHTML = `
                        <div class="flex items-start gap-3">
                            <button type="button" data-inspector-toggle="${task.id}"
                                class="mt-0.5 flex h-5 w-5 shrink-0 items-center justify-center rounded-lg border transition ${isDone ? 'bg-emerald-500 border-emerald-500 text-white' : 'border-slate-300 dark:border-slate-700 text-transparent hover:border-slate-400'}">
                                <svg class="h-3 w-3" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="3"><path stroke-linecap="round" stroke-linejoin="round" d="M5 13l4 4L19 7" /></svg>
                            </button>
                            <div class="min-w-0 flex-1">
                                <div class="flex items-center gap-2">
                                    <button type="button" data-preview-task-id="${task.id}" class="text-left text-xs font-bold text-slate-900 dark:text-white hover:text-blue-600 transition truncate ${isDone ? 'line-through text-slate-400 dark:text-slate-500' : ''}">
                                        ${escapeHtml(task.title)}
                                    </button>
                                </div>
                                <div class="mt-1 flex items-center gap-2">
                                    <span class="rounded-full px-1.5 py-0.2 text-[10px] font-bold ring-1 ${priorityColor}">${task.priority}</span>
                                    ${task.category ? `<span class="rounded bg-slate-100 px-1.5 py-0.2 text-[10px] font-medium text-slate-600 dark:bg-slate-750 dark:text-slate-300">${escapeHtml(task.category)}</span>` : ''}
                                </div>
                            </div>
                            <div class="flex items-center gap-1">
                                <button type="button" data-preview-task-id="${task.id}" class="p-1 text-slate-400 hover:text-slate-700 dark:hover:text-white rounded" title="Quick view">
                                    <svg class="h-3.5 w-3.5" fill="none" viewBox="0 0 24 24" stroke="currentColor"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M15 12a3 3 0 11-6 0 3 3 0 016 0z"/><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M2.458 12C3.732 7.943 7.523 5 12 5c4.478 0 8.268 2.943 9.542 7-1.274 4.057-5.064 7-9.542 7-4.477 0-8.268-2.943-9.542-7z"/></svg>
                                </button>
                                <a href="${task.edit_url}" data-edit-task-id="${task.id}" class="p-1 text-slate-400 hover:text-slate-700 dark:hover:text-white rounded" title="Edit">
                                    <svg class="h-3.5 w-3.5" fill="none" viewBox="0 0 24 24" stroke="currentColor"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M11 5H6a2 2 0 00-2 2v11a2 2 0 002 2h11a2 2 0 002-2v-5m-1.414-9.414a2 2 0 112.828 2.828L11.828 15H9v-2.828l8.586-8.586z"/></svg>
                                </a>
                            </div>
                        </div>
                    `;
                    list.appendChild(card);
                });
            }

            // -------------------------------------------------------------
            // VIEW 2: WEEK VIEW RENDERER (Desktop)
            // -------------------------------------------------------------
            function renderWeekView() {
                const weekGrid = document.getElementById('week-columns-grid');
                const rangeLabel = document.getElementById('week-view-range-label');
                if (!weekGrid) return;

                const days = [];
                for (let i = 0; i < 7; i++) {
                    const d = new Date(currentWeekStartDate);
                    d.setDate(d.getDate() + i);
                    days.push(d);
                }

                if (rangeLabel) {
                    const startFmt = days[0].toLocaleDateString('en-US', { month: 'short', day: 'numeric' });
                    const endFmt = days[6].toLocaleDateString('en-US', { month: 'short', day: 'numeric', year: 'numeric' });
                    rangeLabel.textContent = `Week: ${startFmt} - ${endFmt}`;
                }

                weekGrid.innerHTML = '';
                days.forEach(dayDate => {
                    const dateStr = formatDateISO(dayDate);
                    const isToday = dateStr === todayStr;
                    const dayTasks = tasks.filter(t => t.due_date === dateStr && taskMatchesFilters(t));

                    const col = document.createElement('div');
                    col.setAttribute('data-calendar-date', dateStr);
                    col.className = `flex flex-col rounded-2xl border p-3 transition min-h-[400px] ${
                        isToday ? 'border-blue-500 bg-blue-50/30 dark:border-blue-500 dark:bg-blue-950/20' : 'border-slate-100 bg-slate-50/50 dark:border-slate-800 dark:bg-slate-850/50'
                    }`;

                    col.innerHTML = `
                        <div class="flex items-center justify-between pb-2.5 mb-2.5 border-b border-slate-200/60 dark:border-slate-800">
                            <div>
                                <span class="text-[10px] font-extrabold uppercase tracking-wider text-slate-400 block">${dayDate.toLocaleDateString('en-US', { weekday: 'short' })}</span>
                                <span class="text-sm font-extrabold ${isToday ? 'text-blue-600 dark:text-blue-400' : 'text-slate-800 dark:text-white'}">${dayDate.getDate()}</span>
                            </div>
                            <div class="flex items-center gap-1">
                                <span class="rounded-full bg-slate-200/60 dark:bg-slate-700 px-1.5 py-0.2 text-[10px] font-bold text-slate-600 dark:text-slate-300">${dayTasks.length}</span>
                                <button type="button" data-add-task-date="${dateStr}" class="p-1 text-slate-400 hover:text-blue-600 dark:hover:text-blue-400 rounded" title="Add task">
                                    <svg class="h-3.5 w-3.5" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2"><path stroke-linecap="round" stroke-linejoin="round" d="M12 4v16m8-8H4" /></svg>
                                </button>
                            </div>
                        </div>

                        <div class="week-task-cards space-y-2 flex-1">
                            ${dayTasks.map(task => {
                                const isDone = task.status === 'completed';
                                const dotColor = task.priority === 'high' ? 'bg-rose-500' : (task.priority === 'medium' ? 'bg-amber-500' : 'bg-emerald-500');
                                return `
                                    <div draggable="true" data-task-id="${task.id}"
                                         class="rounded-xl border border-slate-200/80 bg-white p-2.5 shadow-2xs transition hover:border-slate-300 dark:border-slate-800 dark:bg-slate-850 cursor-grab active:cursor-grabbing">
                                        <div class="flex items-center justify-between gap-1 mb-1">
                                            <span class="h-2 w-2 rounded-full ${dotColor}"></span>
                                            <span class="text-[10px] text-slate-400">${escapeHtml(task.category || '')}</span>
                                        </div>
                                        <button type="button" data-preview-task-id="${task.id}" class="text-left text-xs font-bold text-slate-900 dark:text-white hover:text-blue-600 transition truncate block w-full ${isDone ? 'line-through text-slate-400' : ''}">
                                            ${escapeHtml(task.title)}
                                        </button>
                                        ${task.subtasks_count > 0 ? `
                                            <div class="mt-2 flex items-center justify-between text-[10px] text-slate-400">
                                                <span>Checklist</span>
                                                <span class="font-bold">${task.completed_subtasks_count}/${task.subtasks_count}</span>
                                            </div>
                                            <div class="h-1 w-full rounded-full bg-slate-100 dark:bg-slate-700 mt-1 overflow-hidden">
                                                <div class="h-full bg-blue-600 rounded-full" style="width: ${task.subtasks_progress}%"></div>
                                            </div>
                                        ` : ''}
                                    </div>
                                `;
                            }).join('')}
                            ${dayTasks.length === 0 ? `
                                <div class="h-full flex flex-col items-center justify-center p-3 text-center border border-dashed border-slate-200 dark:border-slate-800 rounded-xl opacity-60">
                                    <span class="text-[11px] text-slate-400">No tasks</span>
                                </div>
                            ` : ''}
                        </div>
                    `;
                    weekGrid.appendChild(col);
                });

            }

            // -------------------------------------------------------------
            // VIEW 3: AGENDA TIMELINE FILTER (Desktop)
            // -------------------------------------------------------------
            function filterAgendaView() {
                let totalVisible = 0;
                document.querySelectorAll('.agenda-date-group').forEach(group => {
                    const cards = group.querySelectorAll('.agenda-task-card');
                    let groupVisibleCount = 0;

                    cards.forEach(card => {
                        const taskId = card.dataset.agendaTaskId;
                        const task = tasks.find(t => String(t.id) === String(taskId));
                        if (!task || !taskMatchesFilters(task)) {
                            card.classList.add('hidden');
                        } else {
                            card.classList.remove('hidden');
                            groupVisibleCount++;
                            const isDone = task.status === 'completed';
                            const toggle = card.querySelector('.toggle-status-btn');
                            ['bg-emerald-500', 'border-emerald-500', 'text-white'].forEach(name => toggle?.classList.toggle(name, isDone));
                            ['border-slate-300', 'dark:border-slate-700', 'text-transparent', 'hover:text-slate-400', 'hover:border-slate-400'].forEach(name => toggle?.classList.toggle(name, !isDone));
                            const title = card.querySelector('.task-title-btn');
                            ['line-through', 'text-slate-400', 'dark:text-slate-500'].forEach(name => title?.classList.toggle(name, isDone));
                            const checklist = card.querySelector('[data-agenda-checklist-progress]');
                            if (checklist) checklist.textContent = `${task.completed_subtasks_count}/${task.subtasks_count}`;
                        }
                    });

                    if (groupVisibleCount === 0) {
                        group.classList.add('hidden');
                    } else {
                        group.classList.remove('hidden');
                        totalVisible += groupVisibleCount;
                    }
                });

                const counter = document.getElementById('agenda-total-counter');
                if (counter) counter.textContent = `${totalVisible} Tasks`;
            }

            // -------------------------------------------------------------
            // =============================================================
            // 3. IPHONE / MOBILE INTERACTIVE ENGINE (AUTHENTIC APPLE HIG)
            // =============================================================
            // -------------------------------------------------------------
            function renderIosView() {
                renderIosWeekStrip();
                renderIosScheduleFeed();
            }

            function renderIosWeekStrip() {
                const stripContainer = document.getElementById('ios-week-strip-days');
                if (!stripContainer) return;

                const days = [];
                for (let i = 0; i < 7; i++) {
                    const d = new Date(currentWeekStartDate);
                    d.setDate(d.getDate() + i);
                    days.push(d);
                }

                stripContainer.innerHTML = '';
                days.forEach(dayDate => {
                    const dateStr = formatDateISO(dayDate);
                    const isToday = dateStr === todayStr;
                    const isSelected = dateStr === selectedDateStr;
                    const dayTasks = tasks.filter(t => t.due_date === dateStr);

                    const cell = document.createElement('button');
                    cell.type = 'button';
                    cell.className = 'flex flex-col items-center py-1 transition group';
                    cell.onclick = () => {
                        selectCalendarDate(dateStr);
                    };

                    // Number circle
                    let numClass = 'h-9 w-9 rounded-full flex items-center justify-center text-xs font-bold transition ';
                    if (isToday) {
                        numClass += 'bg-blue-600 text-white font-extrabold shadow-sm';
                    } else if (isSelected) {
                        numClass += 'bg-slate-900 text-white dark:bg-white dark:text-slate-900 font-extrabold shadow-xs';
                    } else {
                        numClass += 'text-slate-800 dark:text-slate-200 hover:bg-slate-100 dark:hover:bg-slate-800';
                    }

                    // Dots row
                    let dotsHtml = '';
                    if (dayTasks.length > 0) {
                        const topTasks = dayTasks.slice(0, 3);
                        dotsHtml = `<div class="h-2 flex items-center gap-0.5 justify-center mt-1">
                            ${topTasks.map(t => {
                                const dotColor = t.priority === 'high' ? 'bg-rose-500' : (t.priority === 'medium' ? 'bg-amber-500' : 'bg-emerald-500');
                                return `<span class="h-1 w-1 rounded-full ${dotColor}"></span>`;
                            }).join('')}
                        </div>`;
                    } else {
                        dotsHtml = '<div class="h-2 mt-1"></div>';
                    }

                    cell.innerHTML = `
                        <div class="${numClass}">${dayDate.getDate()}</div>
                        ${dotsHtml}
                    `;
                    stripContainer.appendChild(cell);
                });
            }

            function renderIosScheduleFeed() {
                const list = document.getElementById('ios-feed-cards-list');
                const title = document.getElementById('ios-feed-date-title');
                const countBadge = document.getElementById('ios-feed-task-count');
                const sublabel = document.getElementById('ios-feed-sublabel');
                if (!list) return;

                let feedTasks = [];
                if (iosView === 'day') {
                    feedTasks = tasks.filter(t => t.due_date === selectedDateStr && taskMatchesFilters(t));
                    const isToday = selectedDateStr === todayStr;
                    if (title) title.textContent = isToday ? 'Today' : formatHumanDate(selectedDateStr);
                    if (sublabel) sublabel.textContent = isToday ? 'SCHEDULE · TODAY' : 'SCHEDULE';
                } else if (iosView === 'agenda' || iosView === 'month') {
                    feedTasks = tasks.filter(t => taskMatchesFilters(t)).sort((a,b) => (a.due_date || '').localeCompare(b.due_date || ''));
                    if (title) title.textContent = 'Upcoming Timeline';
                    if (sublabel) sublabel.textContent = 'ALL SCHEDULED';
                }

                if (countBadge) countBadge.textContent = `${feedTasks.length} ${feedTasks.length === 1 ? 'Task' : 'Tasks'}`;

                list.innerHTML = '';
                if (feedTasks.length === 0) {
                    list.innerHTML = `
                        <div class="py-12 text-center rounded-3xl bg-white dark:bg-slate-900 border border-slate-200/60 dark:border-slate-800/60 p-6">
                            <div class="h-12 w-12 rounded-full bg-blue-50 dark:bg-blue-950 flex items-center justify-center mx-auto text-blue-600 dark:text-blue-400">
                                <svg class="h-6 w-6" fill="none" viewBox="0 0 24 24" stroke="currentColor"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 6v6m0 0v6m0-6h6m-6 0H6"/></svg>
                            </div>
                            <h4 class="mt-3 text-sm font-bold text-slate-900 dark:text-white">No tasks scheduled</h4>
                            <p class="mt-1 text-xs text-slate-400">Nothing on your schedule for this day.</p>
                            <button type="button" data-add-task-date="${selectedDateStr}" class="mt-4 inline-flex items-center gap-1.5 rounded-full bg-blue-600 px-4 py-2 text-xs font-bold text-white shadow-md shadow-blue-500/20 active:scale-95 transition">
                                <span>+ Add Task</span>
                            </button>
                        </div>
                    `;
                    return;
                }

                feedTasks.forEach(task => {
                    const card = document.createElement('div');
                    const isDone = task.status === 'completed';

                    // iOS Left border color accent
                    let borderAccent = 'border-l-4 border-l-blue-500';
                    if (task.category === 'Work') borderAccent = 'border-l-4 border-l-indigo-500';
                    else if (task.category === 'Personal') borderAccent = 'border-l-4 border-l-purple-500';
                    else if (task.category === 'Urgent') borderAccent = 'border-l-4 border-l-rose-500';
                    else if (task.category === 'Dev') borderAccent = 'border-l-4 border-l-sky-500';

                    card.className = `rounded-2xl bg-white dark:bg-slate-900 border border-slate-200/60 dark:border-slate-800/60 p-3.5 shadow-2xs transition active:scale-[0.98] ${borderAccent}`;

                    card.innerHTML = `
                        <div class="flex items-start gap-3">
                            <button type="button" data-toggle-task-id="${task.id}"
                                class="mt-0.5 flex h-5 w-5 shrink-0 items-center justify-center rounded-full border transition ${isDone ? 'bg-emerald-500 border-emerald-500 text-white' : 'border-slate-300 dark:border-slate-700 text-transparent'}">
                                <svg class="h-3 w-3" fill="none" viewBox="0 0 24 24" stroke="currentColor" stroke-width="3"><path stroke-linecap="round" stroke-linejoin="round" d="M5 13l4 4L19 7"/></svg>
                            </button>

                            <div class="min-w-0 flex-1">
                                <div class="flex items-center justify-between gap-1">
                                    <button type="button" data-preview-task-id="${task.id}" class="text-left font-bold text-sm text-slate-900 dark:text-white truncate ${isDone ? 'line-through text-slate-400 dark:text-slate-500' : ''}">
                                        ${escapeHtml(task.title)}
                                    </button>
                                    <span class="h-2 w-2 rounded-full shrink-0 ${task.priority === 'high' ? 'bg-rose-500' : (task.priority === 'medium' ? 'bg-amber-500' : 'bg-emerald-500')}"></span>
                                </div>

                                <div class="mt-2 flex flex-wrap items-center gap-2">
                                    <span class="rounded-md bg-slate-100 dark:bg-slate-800 px-2 py-0.5 text-[10px] font-semibold text-slate-600 dark:text-slate-300">
                                        ${escapeHtml(task.category || 'General')}
                                    </span>
                                    ${task.due_date ? `
                                        <span class="text-[10px] text-slate-400 flex items-center gap-1">
                                            <svg class="h-3 w-3" fill="none" viewBox="0 0 24 24" stroke="currentColor"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 8v4l3 3m6-3a9 9 0 11-18 0 9 9 0 0118 0z"/></svg>
                                            ${formatHumanDate(task.due_date)}
                                        </span>
                                    ` : ''}
                                    ${task.subtasks_count > 0 ? `
                                        <span class="text-[10px] text-slate-400 ml-auto font-medium">
                                            ✓ ${task.completed_subtasks_count}/${task.subtasks_count}
                                        </span>
                                    ` : ''}
                                </div>
                            </div>
                        </div>
                    `;
                    list.appendChild(card);
                });
            }

            // iOS Tab Switcher
            document.querySelectorAll('[data-ios-view]').forEach(btn => {
                btn.addEventListener('click', () => {
                    iosView = btn.dataset.iosView;
                    document.querySelectorAll('[data-ios-view]').forEach(b => {
                        const isA = b.dataset.iosView === iosView;
                        b.classList.toggle('bg-white', isA);
                        b.classList.toggle('text-slate-900', isA);
                        b.classList.toggle('shadow-xs', isA);
                        b.classList.toggle('dark:bg-slate-700', isA);
                        b.classList.toggle('dark:text-white', isA);
                        b.classList.toggle('text-slate-500', !isA);
                    });
                    renderIosView();
                });
            });

            // iOS Today Jump
            document.getElementById('ios-today-btn')?.addEventListener('click', () => {
                currentWeekStartDate = getMondayOfWeek(parseCalendarDate(todayStr));
                selectCalendarDate(todayStr);
            });

            // iOS Search Bar Toggle
            document.getElementById('ios-search-toggle')?.addEventListener('click', () => {
                const s = document.getElementById('ios-search-container');
                s?.classList.toggle('hidden');
                if (!s?.classList.contains('hidden')) {
                    document.getElementById('ios-search-input')?.focus();
                }
            });

            document.getElementById('ios-search-input')?.addEventListener('input', (e) => {
                searchQuery = e.target.value.trim();
                renderIosScheduleFeed();
            });

            // iOS Expand / Collapse Month Grid Toggle
            const toggleMonthBtn = document.getElementById('ios-toggle-month-expand-btn');
            const expandedMonthGrid = document.getElementById('ios-expanded-month-grid');
            const expandChevron = document.getElementById('ios-expand-chevron');

            toggleMonthBtn?.addEventListener('click', () => {
                isIosMonthExpanded = !isIosMonthExpanded;
                expandedMonthGrid?.classList.toggle('hidden', !isIosMonthExpanded);
                if (expandChevron) {
                    expandChevron.style.transform = isIosMonthExpanded ? 'rotate(180deg)' : 'rotate(0deg)';
                }
                if (isIosMonthExpanded) {
                    renderIosFullMonthGrid();
                }
            });

            function renderIosFullMonthGrid() {
                const container = document.getElementById('ios-full-month-cells');
                if (!container) return;

                const [year, month] = currentMonthStr.split('-').map(Number);
                const firstDay = new Date(year, month - 1, 1);
                const daysInM = new Date(year, month, 0).getDate();
                const startDay = (firstDay.getDay() + 6) % 7; // Mon=0, Sun=6

                container.innerHTML = '';
                // Blanks
                for (let i = 0; i < startDay; i++) {
                    const empty = document.createElement('div');
                    empty.className = 'h-8 opacity-20 text-xs flex items-center justify-center';
                    container.appendChild(empty);
                }

                // Days
                for (let day = 1; day <= daysInM; day++) {
                    const d = new Date(year, month - 1, day);
                    const dStr = formatDateISO(d);
                    const isT = dStr === todayStr;
                    const isS = dStr === selectedDateStr;

                    const btn = document.createElement('button');
                    btn.type = 'button';
                    btn.className = `h-8 w-8 rounded-full text-xs font-bold mx-auto flex items-center justify-center transition ${
                        isT ? 'bg-blue-600 text-white font-extrabold' : (isS ? 'bg-slate-900 text-white dark:bg-white dark:text-slate-900 font-extrabold' : 'text-slate-700 dark:text-slate-300 hover:bg-slate-100 dark:hover:bg-slate-800')
                    }`;
                    btn.textContent = day;
                    btn.onclick = () => {
                        selectCalendarDate(dStr);
                        // Update week start date to the selected day's week
                        currentWeekStartDate = getMondayOfWeek(d);
                        renderIosWeekStrip();
                    };
                    container.appendChild(btn);
                }
            }

            // Desktop Device Switcher Buttons (iPhone Mode vs Desktop Mode)
            const switchDesktopBtn = document.getElementById('switch-desktop-view-btn');
            const switchIphoneBtn = document.getElementById('switch-iphone-view-btn');
            const desktopWrapper = document.getElementById('desktop-experience-wrapper');
            const iphoneWrapper = document.getElementById('iphone-experience-wrapper');

            switchDesktopBtn?.addEventListener('click', () => {
                desktopWrapper?.classList.remove('hidden');
                iphoneWrapper?.classList.add('md:hidden');
                switchDesktopBtn.classList.add('bg-blue-50', 'text-blue-600', 'dark:bg-blue-950', 'dark:text-blue-400');
                switchDesktopBtn.classList.remove('text-slate-500');
                switchIphoneBtn?.classList.remove('bg-blue-50', 'text-blue-600', 'dark:bg-blue-950', 'dark:text-blue-400');
                switchIphoneBtn?.classList.add('text-slate-500');
            });

            switchIphoneBtn?.addEventListener('click', () => {
                desktopWrapper?.classList.add('hidden');
                iphoneWrapper?.classList.remove('md:hidden');
                switchIphoneBtn.classList.add('bg-blue-50', 'text-blue-600', 'dark:bg-blue-950', 'dark:text-blue-400');
                switchIphoneBtn.classList.remove('text-slate-500');
                switchDesktopBtn?.classList.remove('bg-blue-50', 'text-blue-600', 'dark:bg-blue-950', 'dark:text-blue-400');
                switchDesktopBtn?.classList.add('text-slate-500');
                renderIosView();
            });

            // -------------------------------------------------------------
            // TASK QUICK-PREVIEW DRAWER
            // -------------------------------------------------------------
            let activeDrawerTask = null;

            function openTaskPreview(taskId) {
                const task = tasks.find(t => String(t.id) === String(taskId));
                if (!task) return;

                activeDrawerTask = task;
                const drawer = document.getElementById('task-preview-drawer');
                if (!drawer) return;

                // Bind content
                document.getElementById('drawer-title').textContent = task.title;
                document.getElementById('drawer-category-badge').textContent = task.category || 'General';

                const pBadge = document.getElementById('drawer-priority-badge');
                if (pBadge) {
                    pBadge.textContent = (task.priority || 'medium').toUpperCase();
                    pBadge.className = `rounded-full px-2 py-0.5 text-[10px] font-bold ${
                        task.priority === 'high' ? 'bg-rose-50 text-rose-700 ring-1 ring-rose-500/20' : (task.priority === 'medium' ? 'bg-amber-50 text-amber-700 ring-1 ring-amber-500/20' : 'bg-emerald-50 text-emerald-700 ring-1 ring-emerald-500/20')
                    }`;
                }

                // Status buttons styling
                document.querySelectorAll('#drawer-status-group .status-btn').forEach(btn => {
                    const s = btn.dataset.setStatus;
                    const isActive = s === task.status;
                    btn.classList.toggle('bg-blue-600', isActive);
                    btn.classList.toggle('text-white', isActive);
                    btn.classList.toggle('border-blue-600', isActive);
                });

                // Due date
                const dueText = document.getElementById('drawer-due-date');
                const datePicker = document.getElementById('drawer-quick-date-picker');
                if (dueText) dueText.textContent = task.due_date ? formatHumanDate(task.due_date) : 'No deadline set';
                if (datePicker) datePicker.value = task.due_date || '';

                // Description
                const desc = document.getElementById('drawer-description');
                if (desc) desc.textContent = task.description || 'No description provided for this task.';

                // Subtasks
                renderDrawerSubtasks(task);

                // Links
                const fullLink = document.getElementById('drawer-full-details-link');
                if (fullLink) fullLink.href = task.show_url;

                const editBtn = document.getElementById('drawer-edit-btn');
                if (editBtn) {
                    editBtn.onclick = () => {
                        closeTaskPreview();
                        const editTrigger = document.querySelector(`[data-edit-task-id="${task.id}"]`);
                        if (editTrigger) {
                            editTrigger.click();
                        } else if (window.openEditById) {
                            window.openEditById(task.id);
                        }
                    };
                }

                drawer.classList.remove('hidden');
            }

            function closeTaskPreview() {
                const drawer = document.getElementById('task-preview-drawer');
                if (drawer) drawer.classList.add('hidden');
                activeDrawerTask = null;
            }

            function renderDrawerSubtasks(task) {
                const list = document.getElementById('drawer-subtasks-list');
                const countBadge = document.getElementById('drawer-subtasks-count');
                if (!list) return;

                const subtasks = Array.isArray(task.subtasks) ? task.subtasks : [];
                const completedCount = subtasks.filter(st => st.completed).length;
                if (countBadge) countBadge.textContent = `${completedCount}/${subtasks.length}`;

                list.innerHTML = '';
                if (subtasks.length === 0) {
                    list.innerHTML = '<p class="text-xs text-slate-400 italic">No checklist subtasks on this task.</p>';
                    return;
                }

                subtasks.forEach((st, idx) => {
                    const item = document.createElement('label');
                    item.className = 'flex items-center gap-2.5 rounded-xl border border-slate-100 bg-slate-50/50 p-2.5 text-xs text-slate-700 dark:border-slate-800 dark:bg-slate-850 dark:text-slate-300 cursor-pointer hover:bg-slate-100/60 transition';
                    item.innerHTML = `
                        <input type="checkbox" data-drawer-subtask-idx="${idx}" ${st.completed ? 'checked' : ''} class="h-4 w-4 rounded border-slate-300 text-blue-600 focus:ring-blue-500">
                        <span class="${st.completed ? 'line-through text-slate-400' : ''}">${escapeHtml(st.title || '')}</span>
                    `;
                    item.querySelector('input').addEventListener('change', async (e) => {
                        e.target.disabled = true;
                        const subId = st.id ?? idx;
                        try {
                            const response = await fetch(`${task.show_url}/subtasks/${encodeURIComponent(subId)}/toggle`, {
                                method: 'PATCH',
                                headers: { 'Accept': 'application/json', 'X-CSRF-TOKEN': csrfToken },
                            });
                            if (!response.ok) throw new Error('Checklist update failed');
                            const result = await response.json();
                            if (!result.success) throw new Error('Checklist item missing');
                            task.subtasks = result.subtasks;
                            task.subtasks_progress = result.progress;
                            task.completed_subtasks_count = result.completed_count;
                            task.subtasks_count = result.total_count;
                            refreshCalendarTask(task);
                        } catch {
                            e.target.checked = st.completed;
                            e.target.disabled = false;
                            window.showToast?.('error', 'Could not update the checklist. Try again.');
                        }
                    });
                    list.appendChild(item);
                });
            }

            // -------------------------------------------------------------
            // Quick Status Toggle Handler
            // -------------------------------------------------------------
            const updatingStatuses = new Set();

            function refreshCalendarTask(task) {
                updateMonthGridChips();
                renderWeekView();
                renderDayInspector(selectedDateStr);
                filterAgendaView();
                renderIosView();
                if (activeDrawerTask === task) openTaskPreview(task.id);
            }

            async function toggleTaskStatus(taskId, requestedStatus = null) {
                const task = tasks.find(t => String(t.id) === String(taskId));
                if (!task || updatingStatuses.has(task.id)) return;

                const newStatus = requestedStatus ?? (task.status === 'completed' ? 'pending' : 'completed');
                if (newStatus === task.status) return;
                updatingStatuses.add(task.id);

                try {
                    const response = await fetch(task.toggle_url, {
                        method: 'PATCH',
                        headers: {
                            'Content-Type': 'application/json',
                            'Accept': 'application/json',
                            'X-CSRF-TOKEN': csrfToken,
                        },
                        body: JSON.stringify({ status: newStatus }),
                    });

                    if (!response.ok) throw new Error('Status update failed');
                    const result = await response.json();
                    task.status = result.status;
                    task.is_overdue = task.status !== 'completed' && !!task.due_date && task.due_date < todayStr;
                    refreshCalendarTask(task);
                    window.showToast?.('success', result.message);
                } catch {
                    window.showToast?.('error', 'Could not update the task status. Try again.');
                } finally {
                    updatingStatuses.delete(task.id);
                }
            }

            // -------------------------------------------------------------
            // Event Listeners: Switch View Mode (Desktop)
            // -------------------------------------------------------------
            function setViewMode(view) {
                currentView = view;
                document.querySelectorAll('.cal-view-btn').forEach(btn => {
                    const isActive = btn.dataset.calendarView === view;
                    btn.classList.toggle('bg-white', isActive);
                    btn.classList.toggle('text-blue-600', isActive);
                    btn.classList.toggle('shadow-xs', isActive);
                    btn.classList.toggle('dark:bg-slate-900', isActive);
                    btn.classList.toggle('dark:text-blue-400', isActive);
                    btn.classList.toggle('text-slate-500', !isActive);
                });

                document.getElementById('month-view-container')?.classList.toggle('hidden', view !== 'month');
                document.getElementById('week-view-container')?.classList.toggle('hidden', view !== 'week');
                document.getElementById('agenda-view-container')?.classList.toggle('hidden', view !== 'agenda');

                if (view === 'week') renderWeekView();
                if (view === 'agenda') filterAgendaView();
                if (view === 'month') updateMonthGridChips();
            }

            document.querySelectorAll('[data-calendar-view]').forEach(btn => {
                btn.addEventListener('click', () => setViewMode(btn.dataset.calendarView));
            });

            // Month / Year Quick Jump Popover
            const monthPickerToggle = document.getElementById('month-picker-toggle');
            const monthPickerPopover = document.getElementById('month-picker-popover');
            let pickerYear = parseInt('{{ $calendarMonth->format("Y") }}', 10);

            monthPickerToggle?.addEventListener('click', (e) => {
                e.stopPropagation();
                monthPickerPopover?.classList.toggle('hidden');
            });

            document.getElementById('picker-prev-year')?.addEventListener('click', (e) => {
                e.stopPropagation();
                pickerYear--;
                document.getElementById('picker-year-label').textContent = pickerYear;
            });

            document.getElementById('picker-next-year')?.addEventListener('click', (e) => {
                e.stopPropagation();
                pickerYear++;
                document.getElementById('picker-year-label').textContent = pickerYear;
            });

            document.querySelectorAll('[data-picker-month]').forEach(btn => {
                btn.addEventListener('click', () => {
                    const m = btn.dataset.pickerMonth;
                    window.location.href = `{{ route('calendar') }}?month=${pickerYear}-${m}`;
                });
            });

            document.addEventListener('click', (e) => {
                if (!monthPickerPopover?.contains(e.target) && e.target !== monthPickerToggle) {
                    monthPickerPopover?.classList.add('hidden');
                }
            });

            // Week Navigation
            document.getElementById('week-prev-btn')?.addEventListener('click', () => {
                currentWeekStartDate.setDate(currentWeekStartDate.getDate() - 7);
                renderWeekView();
            });
            document.getElementById('week-next-btn')?.addEventListener('click', () => {
                currentWeekStartDate.setDate(currentWeekStartDate.getDate() + 7);
                renderWeekView();
            });
            document.getElementById('week-today-btn')?.addEventListener('click', () => {
                currentWeekStartDate = getMondayOfWeek(parseCalendarDate(todayStr));
                renderWeekView();
            });

            // Jump to Today
            document.getElementById('jump-today-btn')?.addEventListener('click', () => {
                if (currentMonthStr !== todayStr.substring(0, 7)) {
                    window.location.href = '{{ route("calendar") }}';
                } else {
                    selectCalendarDate(todayStr);
                    const todayCell = document.querySelector(`[data-calendar-date="${todayStr}"]`);
                    todayCell?.scrollIntoView({ behavior: 'smooth', block: 'center' });
                }
            });

            // Side Panel Tabs (Inspector vs Backlog)
            const tabInspector = document.getElementById('tab-btn-inspector');
            const tabBacklog = document.getElementById('tab-btn-backlog');
            const panelInspector = document.getElementById('inspector-panel');
            const panelBacklog = document.getElementById('backlog-panel');

            function switchSideTab(tab) {
                const isInspector = tab === 'inspector';
                tabInspector?.classList.toggle('bg-white', isInspector);
                tabInspector?.classList.toggle('text-blue-600', isInspector);
                tabInspector?.classList.toggle('shadow-xs', isInspector);
                tabInspector?.classList.toggle('dark:bg-slate-900', isInspector);
                tabInspector?.classList.toggle('dark:text-blue-400', isInspector);
                tabInspector?.classList.toggle('text-slate-500', !isInspector);

                tabBacklog?.classList.toggle('bg-white', !isInspector);
                tabBacklog?.classList.toggle('text-blue-600', !isInspector);
                tabBacklog?.classList.toggle('shadow-xs', !isInspector);
                tabBacklog?.classList.toggle('dark:bg-slate-900', !isInspector);
                tabBacklog?.classList.toggle('dark:text-blue-400', !isInspector);
                tabBacklog?.classList.toggle('text-slate-500', isInspector);

                panelInspector?.classList.toggle('hidden', !isInspector);
                panelBacklog?.classList.toggle('hidden', isInspector);
            }

            tabInspector?.addEventListener('click', () => switchSideTab('inspector'));
            tabBacklog?.addEventListener('click', () => switchSideTab('backlog'));

            document.getElementById('stat-backlog-btn')?.addEventListener('click', () => {
                switchSideTab('backlog');
            });
            document.getElementById('stat-due-today-btn')?.addEventListener('click', () => {
                selectCalendarDate(todayStr);
                switchSideTab('inspector');
            });
            document.getElementById('stat-overdue-btn')?.addEventListener('click', () => {
                setViewMode('agenda');
                const firstOverdue = document.querySelector('.agenda-date-group .bg-rose-500');
                firstOverdue?.scrollIntoView({ behavior: 'smooth', block: 'center' });
            });

            // Filters Input Listeners
            const searchInput = document.getElementById('calendar-search-input');
            const prioritySelect = document.getElementById('filter-priority-select');
            const statusSelect = document.getElementById('filter-status-select');
            const categorySelect = document.getElementById('filter-category-select');
            const clearFiltersBtn = document.getElementById('clear-filters-btn');

            function onFilterChange() {
                searchQuery = searchInput?.value.trim() || '';
                filterPriority = prioritySelect?.value || '';
                filterStatus = statusSelect?.value || '';
                filterCategory = categorySelect?.value || '';

                const hasActive = Boolean(searchQuery || filterPriority || filterStatus || filterCategory);
                clearFiltersBtn?.classList.toggle('hidden', !hasActive);
                clearFiltersBtn?.classList.toggle('inline-flex', hasActive);

                updateMonthGridChips();
                if (currentView === 'week') renderWeekView();
                if (currentView === 'agenda') filterAgendaView();
                renderIosView();
            }

            searchInput?.addEventListener('input', onFilterChange);
            prioritySelect?.addEventListener('change', onFilterChange);
            statusSelect?.addEventListener('change', onFilterChange);
            categorySelect?.addEventListener('change', onFilterChange);

            clearFiltersBtn?.addEventListener('click', () => {
                if (searchInput) searchInput.value = '';
                if (prioritySelect) prioritySelect.value = '';
                if (statusSelect) statusSelect.value = '';
                if (categorySelect) categorySelect.value = '';
                onFilterChange();
            });

            // Global Click Delegations
            document.addEventListener('click', (e) => {
                // 1. Add Task for specific date
                const addDateBtn = e.target.closest('[data-add-task-date]');
                if (addDateBtn) {
                    e.preventDefault();
                    e.stopPropagation();
                    const d = addDateBtn.dataset.addTaskDate;
                    if (window.openTaskModal) {
                        window.openTaskModal();
                        const dueInput = document.getElementById('create_due_date');
                        const endInput = document.getElementById('create_end_date');
                        if (dueInput) dueInput.value = d;
                        if (endInput) endInput.value = d;
                    }
                    return;
                }

                // 2. Click Day Cell in Month Grid
                const moreBtn = e.target.closest('[data-select-calendar-date]');
                if (moreBtn) {
                    selectCalendarDate(moreBtn.dataset.selectCalendarDate);
                    return;
                }

                const monthCell = e.target.closest('.month-cell');
                if (monthCell && !e.target.closest('.task-chip') && !e.target.closest('button')) {
                    const d = monthCell.dataset.calendarDate;
                    if (d) selectCalendarDate(d);
                    return;
                }

                // 3. Open Preview Drawer
                const previewBtn = e.target.closest('[data-preview-task-id]');
                if (previewBtn) {
                    e.preventDefault();
                    e.stopPropagation();
                    openTaskPreview(previewBtn.dataset.previewTaskId);
                    return;
                }

                // 4. Toggle Status button (Agenda or Inspector)
                const toggleBtn = e.target.closest('[data-toggle-task-id], [data-inspector-toggle]');
                if (toggleBtn) {
                    e.preventDefault();
                    e.stopPropagation();
                    const taskId = toggleBtn.dataset.toggleTaskId || toggleBtn.dataset.inspectorToggle;
                    toggleTaskStatus(taskId);
                    return;
                }

                // 5. Schedule Today from Backlog
                const schedTodayBtn = e.target.closest('[data-schedule-today]');
                if (schedTodayBtn) {
                    e.preventDefault();
                    e.stopPropagation();
                    rescheduleTask(schedTodayBtn.dataset.scheduleToday, todayStr);
                    return;
                }

                // 6. Close Drawer
                if (e.target.closest('#close-drawer-btn') || e.target === document.getElementById('drawer-backdrop')) {
                    closeTaskPreview();
                    return;
                }

                // 7. Drawer quick status switcher
                const drawerStatusBtn = e.target.closest('#drawer-status-group [data-set-status]');
                if (drawerStatusBtn && activeDrawerTask) {
                    toggleTaskStatus(activeDrawerTask.id, drawerStatusBtn.dataset.setStatus);
                    return;
                }

                // 8. Inspector Quick Add Task for currently selected day
                if (e.target.closest('#inspector-add-btn')) {
                    if (window.openTaskModal) {
                        window.openTaskModal();
                        const dueInput = document.getElementById('create_due_date');
                        const endInput = document.getElementById('create_end_date');
                        if (dueInput) dueInput.value = selectedDateStr;
                        if (endInput) endInput.value = selectedDateStr;
                    }
                    return;
                }
            });

            // Drawer Quick Date picker change
            document.getElementById('drawer-quick-date-picker')?.addEventListener('change', (e) => {
                if (activeDrawerTask && e.target.value) {
                    rescheduleTask(activeDrawerTask.id, e.target.value);
                }
            });

            // Keyboard Shortcuts
            document.addEventListener('keydown', (e) => {
                if (e.target.tagName === 'INPUT' || e.target.tagName === 'TEXTAREA' || e.target.tagName === 'SELECT') {
                    if (e.key === 'Escape') {
                        closeTaskPreview();
                    }
                    return;
                }

                const key = e.key.toLowerCase();
                if (key === 't') {
                    e.preventDefault();
                    document.getElementById('jump-today-btn')?.click();
                } else if (key === 'm') {
                    e.preventDefault();
                    setViewMode('month');
                } else if (key === 'w') {
                    e.preventDefault();
                    setViewMode('week');
                } else if (key === 'a') {
                    e.preventDefault();
                    setViewMode('agenda');
                } else if (key === 'n') {
                    e.preventDefault();
                    window.openTaskModal?.();
                } else if (e.key === 'Escape') {
                    closeTaskPreview();
                    monthPickerPopover?.classList.add('hidden');
                }
            });

            function escapeHtml(str) {
                if (!str) return '';
                return String(str)
                    .replace(/&/g, '&amp;')
                    .replace(/</g, '&lt;')
                    .replace(/>/g, '&gt;')
                    .replace(/"/g, '&quot;')
                    .replace(/'/g, '&#039;');
            }

            // Initial render
            selectCalendarDate(selectedDateStr);
        });
    </script>
