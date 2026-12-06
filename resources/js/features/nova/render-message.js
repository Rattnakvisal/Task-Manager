import { escapeHtml } from '../../shared/html';
import { formatMarkdownText } from './format-message';

export function renderNovaMessage(msg, autoScroll = true, {
    aiChatThread, aiChatWelcome, getLanguage,
    getAiTaskUrl, renderNiuLottie, scrollChatToBottom,
}) {
    if (!aiChatThread) return;

    if (aiChatWelcome) {
        aiChatWelcome.classList.add('hidden');
    }

    const isUser = (msg.role === 'user');
    const msgDiv = document.createElement('div');
    msgDiv.className = `flex flex-col ${isUser ? 'items-end' : 'items-start'} space-y-1 w-full`;

    const time = msg.time || msg.created_at || '';

    if (isUser) {
        msgDiv.innerHTML = `
            <div class="flex flex-col items-end space-y-1 max-w-[85%] self-end">
                <div class="ai-chat-bubble-user rounded-2xl rounded-tr-xs px-4 py-2.5 text-[12px] text-white shadow-sm leading-relaxed font-medium">
                    ${escapeHtml(msg.message)}
                </div>
                ${time ? `<span class="text-[9px] text-slate-400 px-1 font-mono">${escapeHtml(time)}</span>` : ''}
            </div>
        `;
    } else {
        let actionCardHtml = '';

        // 1. Reviewable Task Draft Card
        if (msg.action_type === 'task_draft' && msg.action_data) {
            const d = msg.action_data;
            const draftSubtasks = Array.isArray(d.subtasks) ? d.subtasks.slice(0, 5) : [];
            actionCardHtml = `
                <div data-ai-draft-card class="mt-2.5 w-full rounded-2xl border border-purple-200/90 bg-gradient-to-br from-purple-50/90 via-white to-indigo-50/70 p-3.5 text-slate-800 shadow-sm dark:border-purple-900/60 dark:from-slate-850 dark:to-purple-950/40 dark:text-slate-100">
                    <div class="flex items-center justify-between gap-2 border-b border-purple-100 pb-2 dark:border-purple-900/50">
                        <span class="inline-flex items-center gap-1.5 text-[10px] font-extrabold uppercase tracking-wide text-purple-700 dark:text-purple-300"><span>✨</span>${getLanguage() === 'km' ? 'Draft សម្រាប់ពិនិត្យ' : 'Draft ready for review'}</span>
                        <span class="rounded-full bg-purple-100 px-2 py-0.5 text-[9px] font-bold uppercase text-purple-700 dark:bg-purple-900 dark:text-purple-200">${escapeHtml(d.priority ?? 'medium')}</span>
                    </div>
                    <p class="mt-2 font-bold text-xs text-slate-900 dark:text-white">${escapeHtml(d.title || '')}</p>
                    <div class="mt-1.5 flex flex-wrap items-center gap-3 text-[10.5px] text-slate-500 dark:text-slate-400">
                        <span>📁 ${escapeHtml(d.category ?? 'Work')}</span>
                        ${d.due_date ? `<span>📅 ${escapeHtml(d.due_date)}</span>` : ''}
                        <span>🧩 ${d.subtasks_count || draftSubtasks.length} ${getLanguage() === 'km' ? 'ជំហាន' : 'steps'}</span>
                    </div>
                    ${draftSubtasks.length ? `<div class="mt-2.5 space-y-1 rounded-xl border border-purple-100 bg-white/70 p-2.5 dark:border-purple-900/50 dark:bg-slate-800/70">${draftSubtasks.map((subtask, index) => `<div class="flex items-start gap-2 text-[10.5px] leading-4"><span class="font-extrabold text-purple-600">${index + 1}.</span><span class="flex-1">${escapeHtml(subtask.title || '')}</span><span class="text-[9px] text-slate-400">${Number.parseInt(subtask.estimated_minutes, 10) || 20}m</span></div>`).join('')}</div>` : ''}
                    <p class="mt-2 text-[9.5px] font-semibold text-slate-400">${d.breakdown?.source === 'gemini' ? 'Gemini AI' : 'Nova smart fallback'} · ${getLanguage() === 'km' ? 'មិនទាន់បានរក្សាទុកទេ' : 'Not saved yet'}</p>
                    <div class="mt-3 flex gap-2 border-t border-purple-100 pt-2.5 dark:border-purple-900/50">
                        <button type="button" data-cancel-ai-draft class="flex-1 rounded-xl border border-slate-200 bg-white px-3 py-2 text-[10.5px] font-bold text-slate-600 hover:bg-slate-50 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300">${getLanguage() === 'km' ? 'បោះបង់' : 'Cancel'}</button>
                        <button type="button" data-confirm-ai-draft="${escapeHtml(d.draft_id || '')}" class="flex-[1.5] rounded-xl bg-purple-600 px-3 py-2 text-[10.5px] font-bold text-white shadow-sm transition hover:bg-purple-700 disabled:cursor-wait disabled:opacity-60">${getLanguage() === 'km' ? '✓ បញ្ជាក់ និងបង្កើត' : '✓ Confirm & create'}</button>
                    </div>
                </div>
            `;
        }

        // 2. Task Created Card
        if (msg.action_type === 'task_created' && msg.action_data) {
            const d = msg.action_data;
            const autoSubtasks = Array.isArray(d.subtasks) ? d.subtasks.slice(0, 5) : [];
            const remainingSubtasks = Math.max(0, (d.subtasks?.length || 0) - autoSubtasks.length);
            const taskUrl = getAiTaskUrl(d);
            actionCardHtml = `
                <div class="mt-2.5 w-full rounded-2xl border border-emerald-200/80 bg-gradient-to-br from-emerald-50/80 via-white to-teal-50/50 p-3.5 text-slate-800 shadow-xs dark:border-emerald-900/60 dark:from-slate-850 dark:to-emerald-950/40 dark:text-slate-100">
                    <div class="flex items-center justify-between pb-2 border-b border-emerald-100 dark:border-emerald-900/50">
                        <span class="inline-flex items-center gap-1.5 text-[10px] font-extrabold uppercase tracking-wide text-emerald-700 dark:text-emerald-400">
                            <span class="h-2 w-2 rounded-full bg-emerald-500"></span>
                            Task Created Successfully
                        </span>
                        <span class="rounded-full bg-emerald-100 px-2 py-0.5 text-[9px] font-bold text-emerald-800 uppercase dark:bg-emerald-900 dark:text-emerald-200">
                            ${escapeHtml(d.priority ?? 'medium')}
                        </span>
                    </div>
                    <p class="mt-2 font-bold text-xs text-slate-900 dark:text-white">${escapeHtml(d.title)}</p>
                    <div class="mt-1.5 flex flex-wrap items-center gap-3 text-[10.5px] text-slate-500 dark:text-slate-400">
                        <span>📁 ${escapeHtml(d.category ?? 'Work')}</span>
                        ${d.due_date ? `<span>📅 ${escapeHtml(d.due_date)}</span>` : ''}
                    </div>
                    ${autoSubtasks.length ? `
                        <div class="mt-2.5 rounded-xl border border-emerald-100 bg-white/75 p-2.5 dark:border-emerald-900/50 dark:bg-slate-800/70">
                            <div class="mb-2 flex items-center justify-between gap-2">
                                <span class="text-[9.5px] font-extrabold uppercase tracking-wide text-emerald-700 dark:text-emerald-400">✨ Magic Breakdown</span>
                                <span class="text-[9px] font-bold text-slate-400">${d.subtasks.length} ${getLanguage() === 'km' ? 'ជំហាន' : 'steps'}</span>
                            </div>
                            <div class="space-y-1.5">
                                ${autoSubtasks.map((subtask, index) => {
                                    const minutes = Math.max(5, Math.min(240, Number.parseInt(subtask.estimated_minutes, 10) || 20));
                                    return `
                                        <div class="flex items-start gap-2 text-[10.5px] leading-4 text-slate-700 dark:text-slate-300">
                                            <span class="font-extrabold text-emerald-600 dark:text-emerald-400">${index + 1}.</span>
                                            <span class="min-w-0 flex-1">${escapeHtml(subtask.title || '')}</span>
                                            <span class="shrink-0 text-[9px] font-semibold text-slate-400">${minutes}m</span>
                                        </div>
                                    `;
                                }).join('')}
                                ${remainingSubtasks > 0 ? `<p class="pl-4 text-[9.5px] font-semibold text-slate-400">+${remainingSubtasks} ${getLanguage() === 'km' ? 'ជំហានទៀត' : 'more steps'}</p>` : ''}
                            </div>
                        </div>
                    ` : ''}
                    <div class="mt-2.5 pt-2 border-t border-emerald-100 dark:border-emerald-900/50 flex items-center justify-between gap-2">
                        ${d.undo_url ? `<button type="button" data-undo-ai-task="${escapeHtml(d.undo_url)}" class="rounded-lg px-2 py-1 text-[10px] font-bold text-rose-600 hover:bg-rose-50 dark:text-rose-400 dark:hover:bg-rose-950/40">↶ ${getLanguage() === 'km' ? 'ត្រឡប់ក្រោយ' : 'Undo'}</button>` : '<span></span>'}
                        <a href="${escapeHtml(taskUrl)}" class="inline-flex items-center gap-1 text-[11px] font-bold text-emerald-700 hover:text-emerald-900 dark:text-emerald-400 transition hover:underline">
                            ${getLanguage() === 'km' ? 'បើកកិច្ចការ →' : 'Open task →'}
                        </a>
                    </div>
                </div>
            `;
        }

        // 2. Task Breakdown Card
        if (msg.action_type === 'task_breakdown' && msg.action_data?.subtasks?.length) {
            actionCardHtml = `
                <div class="mt-2.5 w-full rounded-2xl border border-indigo-200/80 bg-gradient-to-br from-indigo-50/70 via-white to-purple-50/50 p-3.5 text-slate-800 shadow-xs dark:border-indigo-900/60 dark:from-slate-850 dark:to-indigo-950/40 dark:text-slate-100">
                    <div class="flex items-center justify-between pb-2 border-b border-indigo-100 dark:border-indigo-900/50">
                        <span class="text-[10.5px] font-extrabold uppercase tracking-wide text-indigo-700 dark:text-indigo-400 flex items-center gap-1.5">
                            <span>📋</span> Action Checklist (${msg.action_data.subtasks.length} steps)
                        </span>
                    </div>
                    <div class="mt-2.5 space-y-1.5">
                        ${msg.action_data.subtasks.map((st, i) => `
                            <div class="flex items-start gap-2 text-[11px] p-1.5 rounded-lg bg-white/80 border border-indigo-100/60 dark:bg-slate-800/80 dark:border-slate-700/60">
                                <span class="font-extrabold text-indigo-600 dark:text-indigo-400 shrink-0 w-4">${i + 1}.</span>
                                <span class="flex-1 font-medium text-slate-800 dark:text-slate-200">${escapeHtml(st.title)}</span>
                                <span class="text-[9.5px] font-semibold text-slate-400 shrink-0 bg-slate-100 dark:bg-slate-700 px-1.5 py-0.5 rounded">${st.estimated_minutes ?? 20}m</span>
                            </div>
                        `).join('')}
                    </div>
                </div>
            `;
        }

        // 3. Standup Summary Card
        if (msg.action_type === 'standup_summary' && msg.action_data?.brief) {
            const brief = msg.action_data.brief;
            const isKm = (getLanguage() === 'km');
            actionCardHtml = `
                <div class="mt-2.5 w-full rounded-2xl border border-indigo-150 bg-gradient-to-br from-indigo-50/70 via-white to-blue-50/50 p-3.5 text-slate-800 shadow-xs dark:border-indigo-900/60 dark:from-slate-850 dark:to-indigo-950/40 dark:text-slate-100">
                    <div class="flex items-center justify-between pb-2 border-b border-indigo-100/70 dark:border-slate-700/60">
                        <span class="inline-flex items-center gap-1.5 text-[10.5px] font-extrabold uppercase tracking-wide text-indigo-700 dark:text-indigo-400">
                            <span>☀️</span> ${isKm ? 'របាយការណ៍សង្ខេបប្រចាំថ្ងៃ' : 'Daily Standup Dashboard'}
                        </span>
                        <span class="rounded-full bg-indigo-100/80 px-2 py-0.5 text-[9px] font-bold text-indigo-700 dark:bg-indigo-950 dark:text-indigo-300">
                            ${brief.completion_rate ? `${brief.completion_rate}% Done` : (isKm ? 'ថ្ងៃនេះ' : 'Today')}
                        </span>
                    </div>
                    <div class="mt-2.5 grid grid-cols-3 gap-2">
                        <div class="flex flex-col items-center justify-center rounded-xl border p-2 text-center ${parseInt(brief.overdue_count, 10) > 0 ? 'bg-rose-50 border-rose-200 text-rose-700 dark:bg-rose-950/40 dark:border-rose-900/50 dark:text-rose-300' : 'bg-emerald-50 border-emerald-200 text-emerald-700 dark:bg-emerald-950/40 dark:border-emerald-900/50 dark:text-emerald-300'}">
                            <span class="text-[9.5px] font-semibold opacity-85">${isKm ? 'ហួសកំណត់' : 'Overdue'}</span>
                            <span class="text-base font-extrabold mt-0.5">${brief.overdue_count ?? 0}</span>
                        </div>
                        <div class="flex flex-col items-center justify-center rounded-xl border border-amber-200 bg-amber-50 p-2 text-center text-amber-700 dark:border-amber-900/50 dark:bg-amber-950/40 dark:text-amber-300">
                            <span class="text-[9.5px] font-semibold opacity-85">${isKm ? 'អាទិភាពខ្ពស់' : 'High Priority'}</span>
                            <span class="text-base font-extrabold mt-0.5">${brief.urgent_count ?? 0}</span>
                        </div>
                        <div class="flex flex-col items-center justify-center rounded-xl border border-blue-200 bg-blue-50 p-2 text-center text-blue-700 dark:border-blue-900/50 dark:bg-blue-950/40 dark:text-blue-300">
                            <span class="text-[9.5px] font-semibold opacity-85">${isKm ? 'ថ្ងៃនេះ' : 'Due Today'}</span>
                            <span class="text-base font-extrabold mt-0.5">${brief.due_today_count ?? 0}</span>
                        </div>
                    </div>
                </div>
            `;
        }

        // 4. Overdue Summary Card
        if (msg.action_type === 'overdue_summary') {
            const count = msg.action_data?.count ?? 0;
            const isKm = (getLanguage() === 'km');
            if (count === 0) {
                actionCardHtml = `
                    <div class="mt-2.5 w-full rounded-2xl border border-emerald-200/80 bg-gradient-to-r from-emerald-50/90 to-teal-50/70 p-3 text-emerald-950 dark:border-emerald-900/60 dark:from-emerald-950/40 dark:to-teal-950/30 dark:text-emerald-200">
                        <div class="flex items-center gap-2.5">
                            <span class="flex h-8 w-8 items-center justify-center rounded-xl bg-emerald-100 text-emerald-700 dark:bg-emerald-900 dark:text-emerald-200 text-sm">🎉</span>
                            <div>
                                <h5 class="font-extrabold text-xs text-emerald-900 dark:text-emerald-200">${isKm ? 'គ្មានកិច្ចការហួសកំណត់ទេ!' : 'All Caught Up!'}</h5>
                                <p class="text-[10.5px] text-emerald-800/80 dark:text-emerald-300 mt-0.5">${isKm ? 'កិច្ចការរបស់អ្នកទាំងអស់ស្ថិតក្នុងលំហូរយ៉ាងល្អ។' : 'You have 0 overdue tasks right now. Great job!'}</p>
                            </div>
                        </div>
                    </div>
                `;
            }
        }

        // 5. Task Completed Card
        if (msg.action_type === 'task_completed' && msg.action_data) {
            const d = msg.action_data;
            const isKm = (getLanguage() === 'km');
            actionCardHtml = `
                <div class="mt-2.5 w-full rounded-2xl border border-emerald-200/90 bg-gradient-to-br from-emerald-50/90 via-white to-teal-50/60 p-3.5 text-slate-800 shadow-xs dark:border-emerald-900/60 dark:from-slate-850 dark:to-emerald-950/40 dark:text-slate-100">
                    <div class="flex items-center justify-between pb-2 border-b border-emerald-100 dark:border-emerald-900/50">
                        <span class="inline-flex items-center gap-1.5 text-[10px] font-extrabold uppercase tracking-wide text-emerald-700 dark:text-emerald-400">
                            <span>✅</span> ${isKm ? 'បានបញ្ចប់កិច្ចការជោគជ័យ' : 'Task Completed'}
                        </span>
                        <span class="rounded-full bg-emerald-100 px-2 py-0.5 text-[9px] font-bold text-emerald-800 uppercase dark:bg-emerald-900 dark:text-emerald-200">
                            ${isKm ? 'រួចរាល់' : 'Done'}
                        </span>
                    </div>
                    <p class="mt-2 font-bold text-xs text-slate-900 dark:text-white line-through opacity-85">${escapeHtml(d.title)}</p>
                    <div class="mt-1.5 flex flex-wrap items-center gap-3 text-[10.5px] text-slate-500 dark:text-slate-400">
                        <span>📁 ${escapeHtml(d.category ?? 'Task')}</span>
                        <span class="text-emerald-600 dark:text-emerald-400 font-semibold">${isKm ? 'ស្ថានភាព៖ បានបញ្ចប់' : 'Status: Completed'}</span>
                    </div>
                    ${d.task_url ? `
                    <div class="mt-2.5 pt-2 border-t border-emerald-100 dark:border-emerald-900/50 flex items-center justify-end">
                        <a href="${escapeHtml(d.task_url)}" class="inline-flex items-center gap-1 text-[11px] font-bold text-emerald-700 hover:text-emerald-900 dark:text-emerald-400 transition hover:underline">
                            ${isKm ? 'មើលព័ត៌មានលម្អិត →' : 'View Task Details →'}
                        </a>
                    </div>
                    ` : ''}
                </div>
            `;
        }

        msgDiv.innerHTML = `
            <div class="flex items-start gap-2.5 max-w-[94%]">
                <div class="relative flex h-8 w-8 shrink-0 items-center justify-center rounded-2xl overflow-hidden bg-indigo-50 dark:bg-indigo-950/60 border border-indigo-100 dark:border-indigo-900/50 mt-0.5 shadow-2xs p-0.5 pointer-events-none" data-lottie="niu"></div>
                <div class="flex-1 min-w-0">
                    <div class="flex items-center gap-1.5 mb-1 px-0.5">
                        <span class="text-[11px] font-bold text-slate-800 dark:text-slate-200">Nova</span>
                        ${time ? `<span class="text-[9.5px] text-slate-400 font-mono ml-auto">${escapeHtml(time)}</span>` : ''}
                    </div>
                    <div class="ai-chat-bubble-bot rounded-2xl rounded-tl-xs p-3.5 text-xs text-slate-800 dark:text-slate-200 leading-relaxed shadow-xs">
                        ${formatMarkdownText(msg.message)}
                        ${actionCardHtml}
                    </div>
                </div>
            </div>
        `;
    }

    aiChatThread.appendChild(msgDiv);
    const botLottie = msgDiv.querySelector('[data-lottie="niu"]');
    if (botLottie) {
        renderNiuLottie(botLottie);
    }
    if (autoScroll) {
        scrollChatToBottom();
    }
}
