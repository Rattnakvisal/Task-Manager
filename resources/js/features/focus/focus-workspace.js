import { escapeHtml } from '../../shared/html';
import { i18n } from '../../localization';

export function initFocusWorkspace({ getLanguage, showSuccessAlert, showToast }) {
    const root = document.getElementById('focus-workspace');
    const dataEl = document.getElementById('focus-workspace-data');
    if (!root || !dataEl) return;

    let payload = {};
    try {
        payload = JSON.parse(dataEl.textContent || '{}');
    } catch (_) {
        return;
    }

    const endpoints = payload.endpoints || {};
    let tasks = Array.isArray(payload.tasks) ? payload.tasks : [];
    let summary = payload.summary || {};

    const timerDisplay = document.getElementById('focus-timer-display');
    const timerHint = document.getElementById('focus-timer-hint');
    const modeLabel = document.getElementById('focus-mode-label');
    const ring = document.getElementById('focus-progress-ring');
    const presetsRow = document.getElementById('focus-presets-row');
    const toggleBtn = document.getElementById('focus-toggle-btn');
    const toggleLabel = document.getElementById('focus-toggle-label');
    const resetBtn = document.getElementById('focus-reset-btn');
    const finishBtn = document.getElementById('focus-finish-btn');
    const taskSelect = document.getElementById('focus-task-select');
    const taskDetailLink = document.getElementById('focus-task-detail-link');
    const completeTaskBtn = document.getElementById('focus-complete-task-btn');
    const noteForm = document.getElementById('focus-note-form');
    const noteInput = document.getElementById('focus-note-input');
    const notesList = document.getElementById('focus-notes-list');
    const recentList = document.getElementById('focus-recent-list');
    const zenOverlay = document.getElementById('focus-zen-overlay');
    const zenOpenBtn = document.getElementById('focus-zen-open-btn');
    const zenCloseBtn = document.getElementById('focus-zen-close-btn');
    const zenTimer = document.getElementById('focus-zen-timer');
    const zenModePill = document.getElementById('focus-zen-mode-pill');
    const zenTaskLabel = document.getElementById('focus-zen-task-label');
    const zenToggleBtn = document.getElementById('focus-zen-toggle-btn');

    const circumference = 666.02;
    const notesStorageKey = 'workmind-focus-notes';
    let notes = [];
    try {
        const rawNotes = window.localStorage.getItem(notesStorageKey);
        if (rawNotes) notes = JSON.parse(rawNotes) || [];
    } catch (_) {
        notes = [];
    }

    let mode = 'work';
    let workMinutes = 25;
    let totalSeconds = 25 * 60;
    let remainingSeconds = 25 * 60;
    let flowSeconds = 0;
    let running = false;
    let intervalId = null;
    let lastTickAt = null;
    const originalTitle = document.title;

    function formatClock(sec) {
        const s = Math.max(0, Math.floor(sec));
        const mins = Math.floor(s / 60);
        const rem = s % 60;
        return `${String(mins).padStart(2, '0')}:${String(rem).padStart(2, '0')}`;
    }

    function modeDisplayName(m) {
        if (getLanguage() === 'km') {
            return {
                work: 'ផ្ដោតស៊ីជម្រៅ',
                flow: 'Flow មិនកំណត់ម៉ោង',
                short_break: 'សម្រាកខ្លី',
                long_break: 'សម្រាកវែង',
            }[m] || 'ផ្ដោតស៊ីជម្រៅ';
        }
        return {
            work: 'Deep Work',
            flow: 'Flow State',
            short_break: 'Short Break',
            long_break: 'Long Break',
        }[m] || 'Deep Work';
    }

    function defaultSecondsForMode(m) {
        if (m === 'short_break') return 5 * 60;
        if (m === 'long_break') return 15 * 60;
        return workMinutes * 60;
    }

    function renderTimer() {
        const clock = mode === 'flow' ? formatClock(flowSeconds) : formatClock(remainingSeconds);
        if (timerDisplay) timerDisplay.textContent = clock;
        if (zenTimer) zenTimer.textContent = clock;

        const label = modeDisplayName(mode);
        if (modeLabel) modeLabel.textContent = label;
        if (zenModePill) zenModePill.textContent = label;

        if (ring) {
            let ratio = 1;
            if (mode === 'flow') {
                ratio = (flowSeconds % 3600) / 3600;
            } else if (totalSeconds > 0) {
                ratio = remainingSeconds / totalSeconds;
            }
            ring.style.strokeDashoffset = String(circumference * (1 - Math.max(0, Math.min(1, ratio))));
        }

        const dict = i18n[getLanguage()] || i18n.en;
        const toggleText = running ? (dict.focus_pause || 'Pause') : (dict.focus_start || 'Start Focus');
        if (toggleLabel) toggleLabel.textContent = toggleText;
        if (zenToggleBtn) zenToggleBtn.textContent = toggleText;

        const elapsed = mode === 'flow' ? flowSeconds : Math.max(0, totalSeconds - remainingSeconds);
        finishBtn?.classList.toggle('hidden', elapsed < 60 && mode !== 'flow');
        if (mode === 'flow') {
            finishBtn?.classList.toggle('hidden', flowSeconds < 10);
        }

        if (timerHint) {
            if (running) {
                timerHint.textContent = getLanguage() === 'km' ? 'កំពុងផ្ដោតអារម្មណ៍...' : 'Stay focused...';
            } else if (elapsed > 0) {
                timerHint.textContent = getLanguage() === 'km' ? 'បានផ្អាក' : 'Paused';
            } else {
                timerHint.textContent = getLanguage() === 'km' ? 'ត្រៀមខ្លួនរួចរាល់' : 'Ready to focus';
            }
        }

        document.title = running ? `${clock} · ${label} - WorkMind` : originalTitle;
    }

    function stopInterval() {
        if (intervalId) {
            window.clearInterval(intervalId);
            intervalId = null;
        }
        running = false;
        lastTickAt = null;
    }

    function playChime() {
        try {
            const Ctx = window.AudioContext || window.webkitAudioContext;
            if (!Ctx) return;
            const ctx = new Ctx();
            [523.25, 659.25, 783.99].forEach((freq, idx) => {
                const osc = ctx.createOscillator();
                const gain = ctx.createGain();
                osc.type = 'sine';
                osc.frequency.value = freq;
                gain.gain.setValueAtTime(0.08, ctx.currentTime + idx * 0.12);
                gain.gain.exponentialRampToValueAtTime(0.001, ctx.currentTime + idx * 0.12 + 0.45);
                osc.connect(gain);
                gain.connect(ctx.destination);
                osc.start(ctx.currentTime + idx * 0.12);
                osc.stop(ctx.currentTime + idx * 0.12 + 0.5);
            });
        } catch (_) {}
    }

    function applySummaryToDom(nextSummary) {
        if (!nextSummary) return;
        summary = nextSummary;
        const streak = nextSummary.streak || {};
        const focus = nextSummary.focus || {};

        document.querySelectorAll('[data-focus-streak-count]').forEach((el) => {
            el.textContent = String(streak.current_streak ?? 0);
        });
        document.querySelectorAll('[data-focus-longest-streak]').forEach((el) => {
            el.textContent = String(streak.longest_streak ?? 0);
        });
        document.querySelectorAll('[data-focus-active-days]').forEach((el) => {
            el.textContent = String(streak.total_active_days ?? 0);
        });
        document.querySelectorAll('[data-focus-today-sessions]').forEach((el) => {
            el.textContent = String(focus.today_sessions ?? 0);
        });
        document.querySelectorAll('[data-focus-daily-target]').forEach((el) => {
            el.textContent = String(focus.daily_target ?? 4);
        });
        document.querySelectorAll('[data-focus-today-minutes]').forEach((el) => {
            el.textContent = String(focus.today_minutes ?? 0);
        });
        document.querySelectorAll('[data-focus-total-minutes]').forEach((el) => {
            el.textContent = String(focus.total_minutes ?? 0);
        });

        const targetBar = document.getElementById('focus-target-bar');
        if (targetBar) {
            const target = Math.max(1, Number(focus.daily_target || 4));
            const pct = Math.min(100, Math.round((Number(focus.today_sessions || 0) / target) * 100));
            targetBar.style.width = `${pct}%`;
        }

        const dotsEl = document.querySelector('[data-focus-weekly-dots]');
        if (dotsEl && Array.isArray(streak.weekly_status)) {
            dotsEl.innerHTML = streak.weekly_status.map((day) => `
                <div class="flex flex-col items-center gap-1.5">
                    <span class="text-[10px] font-bold ${day.is_today ? 'text-amber-300' : 'text-slate-400'}">${escapeHtml(day.day_label)}</span>
                    <span class="flex h-8 w-8 items-center justify-center rounded-xl text-xs font-extrabold ${day.is_completed ? 'bg-emerald-500 text-white shadow-md shadow-emerald-500/30' : (day.is_today ? 'border border-amber-400/60 bg-white/10 text-white' : 'bg-white/5 text-slate-400')}">
                        ${day.is_completed ? '✓' : escapeHtml(day.day_number)}
                    </span>
                </div>
            `).join('');
        }

        if (recentList && Array.isArray(focus.recent_sessions)) {
            if (focus.recent_sessions.length === 0) {
                recentList.innerHTML = `<p class="py-3 text-center text-xs text-slate-400">${escapeHtml((i18n[getLanguage()] || i18n.en).focus_no_sessions)}</p>`;
            } else {
                recentList.innerHTML = focus.recent_sessions.map((s) => `
                    <div class="flex items-center justify-between rounded-2xl border border-slate-100 bg-slate-50/70 px-3.5 py-2.5 text-xs dark:border-slate-800 dark:bg-slate-800/40">
                        <div class="min-w-0 pr-3">
                            <p class="truncate font-bold text-slate-800 dark:text-slate-100">${escapeHtml(s.task_title || String(s.mode || 'work').replace(/_/g, ' '))}</p>
                            <p class="text-[11px] text-slate-400">${escapeHtml(s.duration_minutes)}m · ${escapeHtml(String(s.source || 'web').toUpperCase())}</p>
                        </div>
                        <span class="shrink-0 rounded-full bg-indigo-50 px-2.5 py-1 text-[10px] font-bold text-indigo-700 dark:bg-indigo-950/60 dark:text-indigo-300">
                            ${getLanguage() === 'km' ? 'បានរក្សាទុក' : 'Synced'}
                        </span>
                    </div>
                `).join('');
            }
        }
    }

    async function persistFocusSession(elapsedSeconds) {
        if (!endpoints.sessions || elapsedSeconds < 10) return;
        const csrfToken = document.querySelector('meta[name="csrf-token"]')?.getAttribute('content');
        const selectedTaskId = taskSelect?.value ? Number(taskSelect.value) : null;
        const clientId = (window.crypto?.randomUUID?.() || `web-${Date.now()}-${Math.random().toString(36).slice(2, 8)}`);

        try {
            const res = await fetch(endpoints.sessions, {
                method: 'POST',
                headers: {
                    'Content-Type': 'application/json',
                    'Accept': 'application/json',
                    'X-CSRF-TOKEN': csrfToken || '',
                },
                body: JSON.stringify({
                    task_id: selectedTaskId,
                    mode,
                    duration_seconds: Math.max(10, Math.round(elapsedSeconds)),
                    source: 'web',
                    client_session_id: clientId,
                    notes: notes.slice(0, 10),
                }),
            });
            if (res.ok) {
                const json = await res.json();
                if (json.summary) {
                    applySummaryToDom(json.summary);
                }
            }
        } catch (_) {}
    }

    async function completeSession(manual = false) {
        const completedMode = mode;
        const duration = completedMode === 'flow'
            ? flowSeconds
            : (manual ? Math.max(60, totalSeconds - remainingSeconds) : totalSeconds);

        stopInterval();
        playChime();

        if (completedMode === 'flow') {
            flowSeconds = 0;
        } else {
            remainingSeconds = totalSeconds;
        }
        renderTimer();

        if (duration >= 10) {
            await persistFocusSession(duration);
            const isWork = completedMode === 'work' || completedMode === 'flow';
            showSuccessAlert(
                getLanguage() === 'km' ? '🎉 វគ្គផ្ដោតបានបញ្ចប់!' : '🎉 Focus Session Complete!',
                isWork
                    ? (getLanguage() === 'km'
                        ? 'ទិន្នន័យ Focus និង Streak របស់អ្នកត្រូវបានរក្សាទុក និង Sync រួចរាល់!'
                        : 'Your focus session and daily streak have been synced across Web & Mobile.')
                    : (getLanguage() === 'km' ? 'ពេលសម្រាកបានបញ្ចប់។ តោះត្រឡប់មកផ្ដោតវិញ!' : 'Break finished. Ready for your next focus block!')
            );
        }
    }

    function toggleRun() {
        if (running) {
            stopInterval();
            renderTimer();
            return;
        }
        running = true;
        lastTickAt = Date.now();
        intervalId = window.setInterval(() => {
            const now = Date.now();
            const delta = Math.max(1, Math.floor((now - lastTickAt) / 1000));
            lastTickAt += delta * 1000;
            if (mode === 'flow') {
                flowSeconds += delta;
                renderTimer();
            } else {
                remainingSeconds = Math.max(0, remainingSeconds - delta);
                renderTimer();
                if (remainingSeconds <= 0) {
                    completeSession(false);
                }
            }
        }, 500);
        renderTimer();
    }

    function setFocusMode(nextMode) {
        stopInterval();
        mode = nextMode;
        totalSeconds = defaultSecondsForMode(nextMode);
        remainingSeconds = totalSeconds;
        flowSeconds = 0;

        document.querySelectorAll('.focus-mode-btn').forEach((btn) => {
            const active = btn.dataset.focusMode === nextMode;
            btn.classList.toggle('bg-white', active);
            btn.classList.toggle('text-indigo-600', active);
            btn.classList.toggle('shadow-sm', active);
            btn.classList.toggle('dark:bg-slate-900', active);
            btn.classList.toggle('dark:text-indigo-400', active);
            btn.classList.toggle('text-slate-600', !active);
            btn.classList.toggle('dark:text-slate-300', !active);
        });

        presetsRow?.classList.toggle('hidden', nextMode !== 'work');
        renderTimer();
    }

    document.querySelectorAll('.focus-mode-btn').forEach((btn) => {
        btn.addEventListener('click', () => setFocusMode(btn.dataset.focusMode || 'work'));
    });

    document.querySelectorAll('.focus-preset-btn').forEach((btn) => {
        btn.addEventListener('click', () => {
            const mins = Number(btn.dataset.focusPreset || 25);
            workMinutes = mins;
            document.querySelectorAll('.focus-preset-btn').forEach((other) => {
                const active = Number(other.dataset.focusPreset) === mins;
                other.classList.toggle('border-indigo-500', active);
                other.classList.toggle('bg-indigo-50', active);
                other.classList.toggle('text-indigo-700', active);
                other.classList.toggle('dark:bg-indigo-950/60', active);
                other.classList.toggle('dark:text-indigo-300', active);
            });
            setFocusMode('work');
        });
    });

    toggleBtn?.addEventListener('click', toggleRun);
    zenToggleBtn?.addEventListener('click', toggleRun);
    resetBtn?.addEventListener('click', () => {
        stopInterval();
        totalSeconds = defaultSecondsForMode(mode);
        remainingSeconds = totalSeconds;
        flowSeconds = 0;
        renderTimer();
    });
    finishBtn?.addEventListener('click', () => completeSession(true));

    function syncSelectedTaskUi() {
        const id = taskSelect?.value ? Number(taskSelect.value) : null;
        const selected = tasks.find((t) => t.id === id) || null;
        if (completeTaskBtn) completeTaskBtn.disabled = !selected;
        if (taskDetailLink) {
            if (selected) {
                taskDetailLink.href = selected.show_url;
                taskDetailLink.classList.remove('hidden');
            } else {
                taskDetailLink.classList.add('hidden');
            }
        }
        if (zenTaskLabel) {
            zenTaskLabel.textContent = selected ? selected.title : (getLanguage() === 'km' ? 'ផ្ដោតអារម្មណ៍សេរី' : 'Free Focus Session');
        }
    }

    taskSelect?.addEventListener('change', syncSelectedTaskUi);

    completeTaskBtn?.addEventListener('click', async () => {
        const id = taskSelect?.value ? Number(taskSelect.value) : null;
        const selected = tasks.find((t) => t.id === id);
        if (!selected) return;
        const csrfToken = document.querySelector('meta[name="csrf-token"]')?.getAttribute('content');
        completeTaskBtn.disabled = true;
        try {
            const res = await fetch(selected.toggle_url, {
                method: 'PATCH',
                headers: {
                    'Content-Type': 'application/json',
                    'Accept': 'application/json',
                    'X-CSRF-TOKEN': csrfToken || '',
                },
                body: JSON.stringify({ status: 'completed' }),
            });
            if (res.ok) {
                tasks = tasks.filter((t) => t.id !== selected.id);
                const opt = taskSelect.querySelector(`option[value="${selected.id}"]`);
                opt?.remove();
                taskSelect.value = '';
                syncSelectedTaskUi();
                showSuccessAlert(
                    getLanguage() === 'km' ? '🎉 កិច្ចការបានបញ្ចប់!' : '🎉 Task Completed!',
                    selected.title
                );
                if (endpoints.summary) {
                    const sumRes = await fetch(endpoints.summary, { headers: { 'Accept': 'application/json' } });
                    if (sumRes.ok) applySummaryToDom(await sumRes.json());
                }
            }
        } catch (_) {
            completeTaskBtn.disabled = false;
        }
    });

    function saveNotes() {
        try {
            window.localStorage.setItem(notesStorageKey, JSON.stringify(notes));
        } catch (_) {}
    }

    function renderNotes() {
        if (!notesList) return;
        const dict = i18n[getLanguage()] || i18n.en;
        if (notes.length === 0) {
            notesList.innerHTML = `<p class="py-3 text-center text-xs text-slate-400">${escapeHtml(dict.focus_no_notes || 'No parked thoughts yet.')}</p>`;
            return;
        }
        notesList.innerHTML = notes.map((note, index) => `
            <div class="flex items-center justify-between gap-2 rounded-xl border border-slate-100 bg-slate-50/70 px-3 py-2 text-xs dark:border-slate-800 dark:bg-slate-800/50">
                <span class="min-w-0 flex-1 truncate font-medium text-slate-700 dark:text-slate-200">${escapeHtml(note)}</span>
                <button type="button" data-convert-focus-note="${index}" class="rounded-lg bg-indigo-50 px-2.5 py-1 text-[11px] font-bold text-indigo-700 hover:bg-indigo-100 dark:bg-indigo-950/60 dark:text-indigo-300">
                    ${getLanguage() === 'km' ? 'បង្កើត Task' : 'To Task'}
                </button>
                <button type="button" data-remove-focus-note="${index}" class="rounded-lg px-2 py-1 text-[11px] font-bold text-slate-400 hover:text-rose-500" aria-label="Remove note">
                    ✕
                </button>
            </div>
        `).join('');
    }

    noteForm?.addEventListener('submit', (e) => {
        e.preventDefault();
        const text = noteInput?.value?.trim();
        if (!text) return;
        if (!notes.includes(text)) {
            notes.unshift(text);
            saveNotes();
            renderNotes();
        }
        if (noteInput) noteInput.value = '';
    });

    notesList?.addEventListener('click', async (e) => {
        const removeBtn = e.target.closest('[data-remove-focus-note]');
        if (removeBtn) {
            const idx = Number(removeBtn.dataset.removeFocusNote);
            notes.splice(idx, 1);
            saveNotes();
            renderNotes();
            return;
        }

        const convertBtn = e.target.closest('[data-convert-focus-note]');
        if (convertBtn && endpoints.quick_task) {
            const idx = Number(convertBtn.dataset.convertFocusNote);
            const title = notes[idx];
            if (!title) return;
            convertBtn.disabled = true;
            const csrfToken = document.querySelector('meta[name="csrf-token"]')?.getAttribute('content');
            try {
                const res = await fetch(endpoints.quick_task, {
                    method: 'POST',
                    headers: {
                        'Content-Type': 'application/json',
                        'Accept': 'application/json',
                        'X-CSRF-TOKEN': csrfToken || '',
                    },
                    body: JSON.stringify({
                        title,
                        priority: 'medium',
                        status: 'pending',
                        category: 'Personal',
                    }),
                });
                if (res.ok) {
                    notes.splice(idx, 1);
                    saveNotes();
                    renderNotes();
                    showToast('success', getLanguage() === 'km' ? 'បានបង្កើត Task ថ្មី!' : `Created task: "${title}"`);
                }
            } catch (_) {
                convertBtn.disabled = false;
            }
        }
    });

    document.querySelectorAll('[data-focus-target-step]').forEach((btn) => {
        btn.addEventListener('click', async () => {
            const delta = Number(btn.dataset.focusTargetStep || 0);
            const currentTarget = Number(summary?.focus?.daily_target || 4);
            const nextTarget = Math.max(1, Math.min(24, currentTarget + delta));
            if (nextTarget === currentTarget || !endpoints.preferences) return;
            const csrfToken = document.querySelector('meta[name="csrf-token"]')?.getAttribute('content');
            try {
                const res = await fetch(endpoints.preferences, {
                    method: 'PATCH',
                    headers: {
                        'Content-Type': 'application/json',
                        'Accept': 'application/json',
                        'X-CSRF-TOKEN': csrfToken || '',
                    },
                    body: JSON.stringify({ daily_focus_target: nextTarget }),
                });
                if (res.ok) {
                    const data = await res.json();
                    if (data.summary) applySummaryToDom(data.summary);
                }
            } catch (_) {}
        });
    });

    zenOpenBtn?.addEventListener('click', () => {
        zenOverlay?.classList.remove('hidden');
        zenOverlay?.classList.add('flex');
    });
    zenCloseBtn?.addEventListener('click', () => {
        zenOverlay?.classList.add('hidden');
        zenOverlay?.classList.remove('flex');
    });
    document.addEventListener('keydown', (e) => {
        if (e.key === 'Escape' && zenOverlay && !zenOverlay.classList.contains('hidden')) {
            zenOverlay.classList.add('hidden');
            zenOverlay.classList.remove('flex');
        }
    });

    window.addEventListener('workmind:lang-changed', () => {
        renderTimer();
        renderNotes();
        syncSelectedTaskUi();
    });

    renderTimer();
    renderNotes();
    syncSelectedTaskUi();
}
