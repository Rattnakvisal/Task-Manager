export function parseClientNlp(text) {
    let t = text.trim();
    let priority = null;
    let category = null;
    let dueDate = null;
    let dateLabel = null;

    // 1. Hashtags -> Category
    const hashMatch = t.match(/#([a-zA-Z0-9_\-]+)/i);
    if (hashMatch) {
        const catMap = {
            work: 'Work', personal: 'Personal', urgent: 'Urgent',
            design: 'Design', dev: 'Dev', study: 'Study', finance: 'Finance'
        };
        const lowerCat = hashMatch[1].toLowerCase();
        if (catMap[lowerCat]) {
            category = catMap[lowerCat];
            t = t.replace(hashMatch[0], '');
        }
    }

    // 2. Priority expressions
    if (/\b(p1|priority\s*:\s*high|priority\s+high|!high|urgent|critical|asap)\b/i.test(t)) {
        priority = 'high';
        t = t.replace(/\b(p1|priority\s*:\s*high|priority\s+high|!high|urgent|critical|asap)\b/i, '');
    } else if (/\b(p2|priority\s*:\s*medium|priority\s+medium|!medium|normal)\b/i.test(t)) {
        priority = 'medium';
        t = t.replace(/\b(p2|priority\s*:\s*medium|priority\s+medium|!medium|normal)\b/i, '');
    } else if (/\b(p3|priority\s*:\s*low|priority\s+low|!low)\b/i.test(t)) {
        priority = 'low';
        t = t.replace(/\b(p3|priority\s*:\s*low|priority\s+low|!low)\b/i, '');
    }

    // 3. Due Date expressions
    const now = new Date();
    const formatDate = (d) => {
        const y = d.getFullYear();
        const m = String(d.getMonth() + 1).padStart(2, '0');
        const day = String(d.getDate()).padStart(2, '0');
        return `${y}-${m}-${day}`;
    };

    if (/\b(today|tonight)\b/i.test(t)) {
        dueDate = formatDate(now);
        dateLabel = 'Today';
        t = t.replace(/\b(today|tonight)\b/i, '');
    } else if (/\btomorrow\b/i.test(t)) {
        const d = new Date(now);
        d.setDate(d.getDate() + 1);
        dueDate = formatDate(d);
        dateLabel = 'Tomorrow';
        t = t.replace(/\btomorrow\b/i, '');
    } else {
        const inDaysMatch = t.match(/\bin\s+(\d+)\s+days?\b/i);
        if (inDaysMatch) {
            const count = parseInt(inDaysMatch[1], 10);
            const d = new Date(now);
            d.setDate(d.getDate() + count);
            dueDate = formatDate(d);
            dateLabel = `In ${count}d`;
            t = t.replace(inDaysMatch[0], '');
        } else {
            const daysOfWeek = ['sunday', 'monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday'];
            const dayMatch = t.match(/\b(?:this\s+|by\s+|next\s+)?(monday|tuesday|wednesday|thursday|friday|saturday|sunday)\b/i);
            if (dayMatch) {
                const targetDayIndex = daysOfWeek.indexOf(dayMatch[1].toLowerCase());
                if (targetDayIndex !== -1) {
                    const currentDayIndex = now.getDay();
                    let diff = targetDayIndex - currentDayIndex;
                    if (diff <= 0) diff += 7;
                    const d = new Date(now);
                    d.setDate(d.getDate() + diff);
                    dueDate = formatDate(d);
                    dateLabel = dayMatch[1].charAt(0).toUpperCase() + dayMatch[1].slice(1).toLowerCase();
                    t = t.replace(dayMatch[0], '');
                }
            }
        }
    }

    const cleanTitle = t.replace(/\s+/g, ' ').replace(/\b(by|due|at|on|for)\s*$/i, '').trim();

    return {
        cleanTitle: cleanTitle || text.trim(),
        priority,
        category,
        dueDate,
        dateLabel,
    };
}
