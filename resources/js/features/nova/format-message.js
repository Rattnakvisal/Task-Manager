import { escapeHtml } from '../../shared/html';

function inlineFormat(text) {
    if (!text) return '';
    let s = escapeHtml(text);
    s = s.replace(/\*\*(.*?)\*\*/g, '<strong class="font-bold text-slate-900 dark:text-white">$1</strong>');
    s = s.replace(/\*(.*?)\*/g, '<em class="italic text-slate-700 dark:text-slate-300">$1</em>');
    s = s.replace(/`([^`]+)`/g, '<code class="rounded bg-slate-100 px-1.5 py-0.5 font-mono text-[10.5px] text-indigo-600 dark:bg-slate-800 dark:text-indigo-400">$1</code>');
    return s;
}

export function formatMarkdownText(rawText) {
    if (!rawText) return '';

    const lines = rawText.split(/\r?\n/);
    const output = [];
    let inList = false;
    let listItems = [];

    for (let i = 0; i < lines.length; i++) {
        let line = lines[i].trim();
        if (!line) {
            if (inList) {
                output.push(`<ul class="my-2 space-y-1.5">${listItems.join('')}</ul>`);
                inList = false;
                listItems = [];
            }
            continue;
        }

        // Check if line is a metric bullet (e.g. • ហួសកាលកំណត់: 0 or • Overdue: 0)
        // Group consecutive metric bullets into a 3-column visual card
        if (/^[•\-\*]\s*(?:ហួសកាលកំណត់|Overdue|អាទិភាពខ្ពស់|High Priority|ដល់កំណត់ថ្ងៃនេះ|Due Today)[៖:]*/i.test(line)) {
            const metricLines = [line];
            while (i + 1 < lines.length && /^[•\-\*]\s*(?:ហួសកាលកំណត់|Overdue|អាទិភាពខ្ពស់|High Priority|ដល់កំណត់ថ្ងៃនេះ|Due Today)[៖:]*/i.test(lines[i + 1].trim())) {
                i++;
                metricLines.push(lines[i].trim());
            }

            let overdueVal = '0';
            let urgentVal = '0';
            let todayVal = '0';
            let isKm = false;

            metricLines.forEach((mLine) => {
                const numMatch = mLine.match(/\b(\d+)\b/);
                const val = numMatch ? numMatch[1] : '0';
                if (/ហួសកាលកំណត់|Overdue/i.test(mLine)) {
                    overdueVal = val;
                    if (/ហួសកាលកំណត់/.test(mLine)) isKm = true;
                } else if (/អាទិភាពខ្ពស់|High Priority/i.test(mLine)) {
                    urgentVal = val;
                    if (/អាទិភាពខ្ពស់/.test(mLine)) isKm = true;
                } else if (/ដល់កំណត់ថ្ងៃនេះ|Due Today/i.test(mLine)) {
                    todayVal = val;
                    if (/ដល់កំណត់ថ្ងៃនេះ/.test(mLine)) isKm = true;
                }
            });

            const overdueBadgeClass = parseInt(overdueVal, 10) > 0
                ? 'bg-rose-50 text-rose-700 border-rose-200 dark:bg-rose-950/40 dark:text-rose-300 dark:border-rose-900/50'
                : 'bg-emerald-50 text-emerald-700 border-emerald-200 dark:bg-emerald-950/40 dark:text-emerald-300 dark:border-emerald-900/50';

            output.push(`
                <div class="my-3 grid grid-cols-3 gap-2">
                    <div class="flex flex-col items-center justify-center rounded-xl border p-2 text-center transition hover:shadow-2xs ${overdueBadgeClass}">
                        <span class="text-[9.5px] font-semibold opacity-85">${isKm ? 'ហួសកំណត់' : 'Overdue'}</span>
                        <span class="text-base font-extrabold mt-0.5">${overdueVal}</span>
                    </div>
                    <div class="flex flex-col items-center justify-center rounded-xl border border-amber-200 bg-amber-50 p-2 text-center text-amber-700 transition hover:shadow-2xs dark:border-amber-900/50 dark:bg-amber-950/40 dark:text-amber-300">
                        <span class="text-[9.5px] font-semibold opacity-85">${isKm ? 'អាទិភាពខ្ពស់' : 'High Priority'}</span>
                        <span class="text-base font-extrabold mt-0.5">${urgentVal}</span>
                    </div>
                    <div class="flex flex-col items-center justify-center rounded-xl border border-blue-200 bg-blue-50 p-2 text-center text-blue-700 transition hover:shadow-2xs dark:border-blue-900/50 dark:bg-blue-950/40 dark:text-blue-300">
                        <span class="text-[9.5px] font-semibold opacity-85">${isKm ? 'ថ្ងៃនេះ' : 'Due Today'}</span>
                        <span class="text-base font-extrabold mt-0.5">${todayVal}</span>
                    </div>
                </div>
            `);
            continue;
        }

        // Recommendation Callout (🎯 ...)
        if (/^🎯\s*/.test(line)) {
            const cleanContent = inlineFormat(line.replace(/^🎯\s*/, ''));
            output.push(`
                <div class="my-2.5 flex items-start gap-2.5 rounded-xl border border-indigo-200/80 bg-gradient-to-r from-indigo-50/80 to-purple-50/60 p-3 text-[11.5px] leading-relaxed text-indigo-950 shadow-2xs dark:border-indigo-900/50 dark:from-indigo-950/40 dark:to-purple-950/30 dark:text-indigo-200">
                    <span class="text-base shrink-0 mt-0.5">🎯</span>
                    <div class="flex-1">${cleanContent}</div>
                </div>
            `);
            continue;
        }

        // Celebratory Callout (🎉 ...)
        if (/^🎉\s*/.test(line)) {
            const cleanContent = inlineFormat(line.replace(/^🎉\s*/, ''));
            output.push(`
                <div class="my-2.5 flex items-start gap-2.5 rounded-xl border border-emerald-200/80 bg-gradient-to-r from-emerald-50/80 to-teal-50/60 p-3 text-[11.5px] leading-relaxed text-emerald-950 shadow-2xs dark:border-emerald-900/50 dark:from-emerald-950/40 dark:to-teal-950/30 dark:text-emerald-200">
                    <span class="text-base shrink-0 mt-0.5">🎉</span>
                    <div class="flex-1">${cleanContent}</div>
                </div>
            `);
            continue;
        }

        // Warning Callout (⚠️ ...)
        if (/^⚠️\s*/.test(line)) {
            const cleanContent = inlineFormat(line.replace(/^⚠️\s*/, ''));
            output.push(`
                <div class="my-2.5 flex items-start gap-2.5 rounded-xl border border-rose-200/80 bg-rose-50/70 p-3 text-[11.5px] leading-relaxed text-rose-950 shadow-2xs dark:border-rose-900/50 dark:bg-rose-950/40 dark:text-rose-200">
                    <span class="text-base shrink-0 mt-0.5">⚠️</span>
                    <div class="flex-1">${cleanContent}</div>
                </div>
            `);
            continue;
        }

        // Success Callout (✅ ...)
        if (/^✅\s*/.test(line)) {
            const cleanContent = inlineFormat(line.replace(/^✅\s*/, ''));
            output.push(`
                <div class="my-2.5 flex items-start gap-2.5 rounded-xl border border-emerald-200/80 bg-emerald-50/70 p-3 text-[11.5px] leading-relaxed text-emerald-950 shadow-2xs dark:border-emerald-900/50 dark:bg-emerald-950/40 dark:text-emerald-200">
                    <span class="text-base shrink-0 mt-0.5">✅</span>
                    <div class="flex-1">${cleanContent}</div>
                </div>
            `);
            continue;
        }

        // Bullet points
        if (/^[•\-\*]\s+(.+)$/.test(line)) {
            const content = line.replace(/^[•\-\*]\s+/, '');
            inList = true;
            listItems.push(`
                <li class="flex items-start gap-2 text-[11.5px] leading-relaxed text-slate-700 dark:text-slate-300">
                    <span class="h-1.5 w-1.5 rounded-full bg-indigo-500 shrink-0 mt-1.5"></span>
                    <span class="flex-1">${inlineFormat(content)}</span>
                </li>
            `);
            continue;
        }

        // Numbered list items
        const numMatch = line.match(/^(\d+)\.\s+(.+)$/);
        if (numMatch) {
            inList = true;
            listItems.push(`
                <li class="flex items-start gap-2 text-[11.5px] leading-relaxed text-slate-700 dark:text-slate-300">
                    <span class="font-bold text-indigo-600 dark:text-indigo-400 shrink-0 text-[11px]">${numMatch[1]}.</span>
                    <span class="flex-1">${inlineFormat(numMatch[2])}</span>
                </li>
            `);
            continue;
        }

        // Close list if non-list line encountered
        if (inList) {
            output.push(`<ul class="my-2 space-y-1.5">${listItems.join('')}</ul>`);
            inList = false;
            listItems = [];
        }

        // Headings
        if (line.startsWith('### ')) {
            output.push(`<h5 class="mt-2.5 mb-1 font-bold text-xs text-slate-900 dark:text-white">${inlineFormat(line.slice(4))}</h5>`);
            continue;
        }
        if (line.startsWith('## ')) {
            output.push(`<h4 class="mt-3 mb-1.5 font-bold text-sm text-slate-900 dark:text-white">${inlineFormat(line.slice(3))}</h4>`);
            continue;
        }
        if (line.startsWith('# ')) {
            output.push(`<h3 class="mt-3.5 mb-2 font-extrabold text-sm text-slate-900 dark:text-white">${inlineFormat(line.slice(2))}</h3>`);
            continue;
        }

        // Regular paragraph
        output.push(`<p class="leading-relaxed text-[12px] text-slate-800 dark:text-slate-200">${inlineFormat(line)}</p>`);
    }

    if (inList) {
        output.push(`<ul class="my-2 space-y-1.5">${listItems.join('')}</ul>`);
    }

    return output.join('');
}
