import { escapeHtml } from './html';

/**
 * WorkMind Universal Custom Select & Popover Dropdown Enhancer
 * Progressively transforms native <select> elements into accessible, animated,
 * icon-aware custom dropdowns while keeping native form/JS value reactivity intact.
 */

const ICONS = {
    briefcase: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="7" width="18" height="13" rx="2.5"/><path d="M8.5 7V5.2A1.7 1.7 0 0 1 10.2 3.5h3.6a1.7 1.7 0 0 1 1.7 1.7V7"/><path d="M3 12h18"/></svg>',
    home: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 10.5 12 4l8 6.5V19a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2Z"/><path d="M9.5 21v-6.5h5V21"/></svg>',
    zap: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M13 2.5 4 13.5h7.2L10.3 21.5 20 10.5h-7.2Z"/></svg>',
    palette: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 3a9 9 0 0 0 0 18 2 2 0 0 0 2-2 1.8 1.8 0 0 1 1.8-1.8h1.7A3.5 3.5 0 0 0 21 13.7C21 7.8 17 3 12 3Z"/><circle cx="8" cy="11" r="1" fill="currentColor"/><circle cx="11" cy="7.5" r="1" fill="currentColor"/><circle cx="15.5" cy="8.5" r="1" fill="currentColor"/></svg>',
    code: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="16 18 22 12 16 6"/><polyline points="8 6 2 12 8 18"/></svg>',
    book: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 19.5v-15A2.5 2.5 0 0 1 6.5 2H20v20H6.5a2.5 2.5 0 0 1-2.5-2.5Z"/><path d="M8 7h8"/><path d="M8 11h5"/></svg>',
    wallet: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="2.5" y="5" width="19" height="14" rx="3"/><path d="M2.5 9.5h19"/><path d="M6.5 14.5h4"/></svg>',
    folder: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M3 7a2.5 2.5 0 0 1 2.5-2.5h4l2 2h7A2.5 2.5 0 0 1 21 9v9a2.5 2.5 0 0 1-2.5 2.5h-13A2.5 2.5 0 0 1 3 18Z"/></svg>',
    sparkles: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="m12 3-1.8 5.2a2 2 0 0 1-1.25 1.25L3.75 11.25l5.2 1.8a2 2 0 0 1 1.25 1.25L12 19.5l1.8-5.2a2 2 0 0 1 1.25-1.25l5.2-1.8-5.2-1.8a2 2 0 0 1-1.25-1.25Z"/></svg>',
    check: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round"><path d="m5 12.5 4.5 4.5L19 7.5"/></svg>',
    flag: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M5 21V4"/><path d="M5 4.5h12.5a1 1 0 0 1 .84 1.54L16.4 9l1.94 2.96a1 1 0 0 1-.84 1.54H5Z"/></svg>',
    filter: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M3.5 5h17l-6.5 7.5V19l-4 1.5v-8Z"/></svg>',
    sort: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="m3 16 4 4 4-4"/><path d="M7 20V4"/><path d="M11 4h10"/><path d="M11 8h7"/><path d="M11 12h4"/></svg>',
    bell: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M18 9a6 6 0 1 0-12 0c0 5.5-2.5 7-2.5 8.5h17C20.5 16 18 14.5 18 9Z"/><path d="M9.8 20.5a2.4 2.4 0 0 0 4.4 0"/></svg>',
    target: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="8.5"/><circle cx="12" cy="12" r="3"/></svg>',
};

const LEADING_SYMBOL_RE = /^(?:🔴|🟡|🟢|●|⚑|⏳|🔄|✅|📁|💼|🏠|⚡|🎨|💻|📚|💵|✨|🚀|🌱|📊|📄)\s*/u;

function cleanOptionLabel(rawText) {
    return String(rawText || '').replace(LEADING_SYMBOL_RE, '').trim();
}

function resolveOptionVisual(selectEl, optionEl) {
    const val = String(optionEl.value || '').trim();
    const valLower = val.toLowerCase();
    const nameLower = String(selectEl.name || selectEl.id || '').toLowerCase();
    const explicitTone = optionEl.dataset.tone;
    const explicitIcon = optionEl.dataset.icon;

    if (explicitIcon && ICONS[explicitIcon]) {
        const tone = explicitTone || 'indigo';
        return { tone, html: `<span class="wm-opt-badge wm-opt-badge--${tone}">${ICONS[explicitIcon]}</span>` };
    }

    // Priority values
    if (valLower === 'high' && (nameLower.includes('priority') || optionEl.textContent.toLowerCase().includes('high') || optionEl.textContent.includes('ខ្ពស់'))) {
        return { tone: 'rose', html: '<span class="wm-opt-dot wm-opt-dot--rose"></span>' };
    }
    if (valLower === 'medium' && (nameLower.includes('priority') || optionEl.textContent.toLowerCase().includes('medium') || optionEl.textContent.includes('មធ្យម'))) {
        return { tone: 'amber', html: '<span class="wm-opt-dot wm-opt-dot--amber"></span>' };
    }
    if (valLower === 'low' && (nameLower.includes('priority') || optionEl.textContent.toLowerCase().includes('low') || optionEl.textContent.includes('ទាប'))) {
        return { tone: 'emerald', html: '<span class="wm-opt-dot wm-opt-dot--emerald"></span>' };
    }

    // Status values
    if (valLower === 'pending') {
        return { tone: 'amber', html: '<span class="wm-opt-dot wm-opt-dot--amber"></span>' };
    }
    if (valLower === 'in_progress') {
        return { tone: 'blue', html: '<span class="wm-opt-dot wm-opt-dot--blue"></span>' };
    }
    if (valLower === 'completed' || valLower === 'task_completed') {
        return { tone: 'emerald', html: '<span class="wm-opt-dot wm-opt-dot--emerald"></span>' };
    }
    if (valLower === 'unread') {
        return { tone: 'blue', html: '<span class="wm-opt-dot wm-opt-dot--blue"></span>' };
    }
    if (valLower === 'read') {
        return { tone: 'slate', html: '<span class="wm-opt-dot wm-opt-dot--slate"></span>' };
    }

    // Category values
    const categoryVisuals = {
        work: { tone: 'indigo', icon: 'briefcase' },
        personal: { tone: 'purple', icon: 'home' },
        urgent: { tone: 'rose', icon: 'zap' },
        design: { tone: 'pink', icon: 'palette' },
        dev: { tone: 'sky', icon: 'code' },
        study: { tone: 'teal', icon: 'book' },
        finance: { tone: 'emerald', icon: 'wallet' },
    };

    if (categoryVisuals[valLower] && (nameLower.includes('category') || val[0] === val[0]?.toUpperCase())) {
        const cfg = categoryVisuals[valLower];
        return { tone: cfg.tone, html: `<span class="wm-opt-badge wm-opt-badge--${cfg.tone}">${ICONS[cfg.icon]}</span>` };
    }

    // AI Plan Types
    if (nameLower.includes('breakdown_type')) {
        const planMap = {
            auto: { tone: 'purple', icon: 'sparkles' },
            task: { tone: 'emerald', icon: 'check' },
            learning: { tone: 'sky', icon: 'book' },
            project: { tone: 'indigo', icon: 'briefcase' },
            personal: { tone: 'teal', icon: 'home' },
        };
        if (planMap[valLower]) {
            const cfg = planMap[valLower];
            return { tone: cfg.tone, html: `<span class="wm-opt-badge wm-opt-badge--${cfg.tone}">${ICONS[cfg.icon]}</span>` };
        }
    }

    // Sort options
    if (nameLower.includes('sort')) {
        return { tone: 'indigo', html: `<span class="wm-opt-badge wm-opt-badge--indigo">${ICONS.sort}</span>` };
    }

    // Empty / All placeholder options
    if (val === '' || valLower === 'all') {
        if (nameLower.includes('priority')) {
            return { tone: 'slate', html: `<span class="wm-opt-badge wm-opt-badge--amber">${ICONS.flag}</span>` };
        }
        if (nameLower.includes('category')) {
            return { tone: 'slate', html: `<span class="wm-opt-badge wm-opt-badge--indigo">${ICONS.folder}</span>` };
        }
        if (nameLower.includes('status')) {
            return { tone: 'slate', html: '<span class="wm-opt-dot wm-opt-dot--slate"></span>' };
        }
        if (nameLower.includes('focus-task')) {
            return { tone: 'indigo', html: `<span class="wm-opt-badge wm-opt-badge--indigo">${ICONS.target}</span>` };
        }
        if (nameLower.includes('event') || nameLower.includes('source')) {
            return { tone: 'indigo', html: `<span class="wm-opt-badge wm-opt-badge--indigo">${ICONS.bell}</span>` };
        }
    }

    if (nameLower.includes('category') && val) {
        return { tone: 'indigo', html: `<span class="wm-opt-badge wm-opt-badge--indigo">${ICONS.folder}</span>` };
    }

    if (nameLower.includes('focus-task') && val) {
        return { tone: 'indigo', html: '<span class="wm-opt-dot wm-opt-dot--indigo"></span>' };
    }

    if (explicitTone) {
        return { tone: explicitTone, html: `<span class="wm-opt-dot wm-opt-dot--${explicitTone}"></span>` };
    }

    return { tone: 'slate', html: '' };
}

function detectSizeClass(selectEl) {
    const cls = selectEl.className || '';
    if (cls.includes('h-12')) return 'wm-select-trigger--xl';
    if (cls.includes('h-11') || cls.includes('py-3')) return 'wm-select-trigger--lg';
    if (cls.includes('h-9') || cls.includes('h-8')) return 'wm-select-trigger--sm';
    return 'wm-select-trigger--md';
}

function shouldBeFullWidth(selectEl) {
    const cls = selectEl.className || '';
    return cls.includes('w-full') || cls.includes('flex-1') || cls.includes('block');
}

let activeSelectInstance = null;
let selectCounter = 0;

function closeActiveSelect(restoreFocus = false) {
    if (!activeSelectInstance) return;
    const inst = activeSelectInstance;
    activeSelectInstance = null;
    inst.close(restoreFocus);
}

export function enhanceSelect(selectEl) {
    if (!selectEl || selectEl.dataset.wmEnhanced === 'true' || selectEl.dataset.nativeSelect === 'true' || selectEl.multiple) {
        return null;
    }

    selectEl.dataset.wmEnhanced = 'true';
    selectCounter += 1;
    const listboxId = `wm-select-listbox-${selectCounter}`;
    const isPill = selectEl.dataset.selectVariant === 'pill';
    const isFull = !isPill && shouldBeFullWidth(selectEl);
    const sizeClass = isPill ? 'wm-select-trigger--pill' : detectSizeClass(selectEl);

    // Clean up parent decorative overlay icons if present
    const parent = selectEl.parentElement;
    if (parent && parent.classList.contains('relative') && parent.querySelectorAll('select').length === 1) {
        parent.dataset.wmSelectHost = 'true';
    }

    const wrapper = document.createElement('div');
    wrapper.className = `wm-select ${isFull ? 'wm-select--full' : ''} ${selectEl.classList.contains('flex-1') ? 'flex-1' : ''}`.trim();

    const trigger = document.createElement('button');
    trigger.type = 'button';
    trigger.className = `wm-select-trigger ${sizeClass}`;
    trigger.setAttribute('aria-haspopup', 'listbox');
    trigger.setAttribute('aria-expanded', 'false');
    trigger.setAttribute('aria-controls', listboxId);
    if (selectEl.getAttribute('aria-label')) {
        trigger.setAttribute('aria-label', selectEl.getAttribute('aria-label'));
    }
    if (selectEl.disabled) {
        trigger.disabled = true;
    }

    // Associate <label for="..."> clicks with the custom trigger
    if (selectEl.id) {
        const associatedLabel = document.querySelector(`label[for="${CSS.escape(selectEl.id)}"]`);
        associatedLabel?.addEventListener('click', (e) => {
            e.preventDefault();
            if (!trigger.disabled) {
                trigger.focus();
                openPopover();
            }
        });
    }

    selectEl.parentNode.insertBefore(wrapper, selectEl);
    selectEl.classList.add('wm-select-native');
    selectEl.tabIndex = -1;
    wrapper.appendChild(selectEl);
    wrapper.appendChild(trigger);

    let popover = null;
    let highlightedIndex = -1;
    let visibleOptions = [];

    function syncTriggerUI() {
        trigger.disabled = selectEl.disabled;
        const selectedOpt = selectEl.options[selectEl.selectedIndex] || selectEl.options[0];
        if (!selectedOpt) {
            trigger.innerHTML = `
                <span class="wm-select-value"><span class="wm-select-label">—</span></span>
                <svg class="wm-select-chevron" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m6 9 6 6 6-6"/></svg>
            `;
            return;
        }

        const visual = resolveOptionVisual(selectEl, selectedOpt);
        const label = cleanOptionLabel(selectedOpt.textContent);

        if (isPill) {
            trigger.dataset.tone = visual.tone || 'slate';
        }

        trigger.innerHTML = `
            <span class="wm-select-value">
                ${visual.html}
                <span class="wm-select-label">${escapeHtml(label)}</span>
            </span>
            <svg class="wm-select-chevron" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="m6 9 6 6 6-6"/></svg>
        `;
    }

    function positionPopover() {
        if (!popover) return;
        const rect = trigger.getBoundingClientRect();
        const viewportH = window.innerHeight;
        const viewportW = window.innerWidth;

        const minWidth = Math.max(rect.width, isPill ? 185 : 176);
        const maxWidth = Math.min(360, viewportW - 24);
        const targetWidth = Math.min(Math.max(minWidth, rect.width), Math.max(rect.width, maxWidth));

        popover.style.width = `${targetWidth}px`;

        const popHeight = popover.offsetHeight || 230;
        const spaceBelow = viewportH - rect.bottom - 12;
        const spaceAbove = rect.top - 12;
        const placeTop = spaceBelow < Math.min(popHeight, 220) && spaceAbove > spaceBelow;

        popover.dataset.placement = placeTop ? 'top' : 'bottom';

        if (placeTop) {
            popover.style.top = 'auto';
            popover.style.bottom = `${Math.max(8, viewportH - rect.top + 6)}px`;
        } else {
            popover.style.bottom = 'auto';
            popover.style.top = `${Math.min(viewportH - 40, rect.bottom + 6)}px`;
        }

        let left = isPill ? rect.right - targetWidth : rect.left;
        if (left + targetWidth > viewportW - 12) {
            left = viewportW - targetWidth - 12;
        }
        if (left < 12) left = 12;
        popover.style.left = `${left}px`;
    }

    function setHighlight(idx) {
        if (!popover) return;
        const btns = popover.querySelectorAll('.wm-select-option');
        if (!btns.length) {
            highlightedIndex = -1;
            return;
        }
        highlightedIndex = Math.max(0, Math.min(idx, btns.length - 1));
        btns.forEach((b, i) => {
            const active = i === highlightedIndex;
            b.classList.toggle('is-highlighted', active);
            if (active) {
                b.scrollIntoView({ block: 'nearest' });
            }
        });
    }

    function chooseOption(optIndex) {
        const opt = selectEl.options[optIndex];
        if (!opt || opt.disabled) return;

        const changed = selectEl.selectedIndex !== optIndex;
        selectEl.selectedIndex = optIndex;
        syncTriggerUI();
        closeActiveSelect(true);

        if (changed) {
            selectEl.dispatchEvent(new Event('input', { bubbles: true }));
            selectEl.dispatchEvent(new Event('change', { bubbles: true }));
        }
    }

    function renderOptionList(listContainer, query = '') {
        const normalizedQuery = query.trim().toLowerCase();
        const allOptions = Array.from(selectEl.options);
        visibleOptions = allOptions
            .map((opt, idx) => ({ opt, idx, clean: cleanOptionLabel(opt.textContent) }))
            .filter(({ clean }) => !normalizedQuery || clean.toLowerCase().includes(normalizedQuery));

        if (visibleOptions.length === 0) {
            listContainer.innerHTML = '<div class="wm-select-empty">No matching options</div>';
            highlightedIndex = -1;
            return;
        }

        listContainer.innerHTML = visibleOptions.map(({ opt, idx, clean }) => {
            const isSelected = idx === selectEl.selectedIndex;
            const visual = resolveOptionVisual(selectEl, opt);
            return `
                <button
                    type="button"
                    role="option"
                    aria-selected="${isSelected ? 'true' : 'false'}"
                    data-opt-index="${idx}"
                    ${opt.disabled ? 'disabled' : ''}
                    class="wm-select-option ${isSelected ? 'is-selected' : ''}"
                >
                    <span class="wm-select-option-main">
                        ${visual.html}
                        <span class="wm-select-option-text">${escapeHtml(clean)}</span>
                    </span>
                    <svg class="wm-select-check" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
                        <polyline points="20 6 9 17 4 12"/>
                    </svg>
                </button>
            `;
        }).join('');

        const selectedVisibleIdx = visibleOptions.findIndex(({ idx }) => idx === selectEl.selectedIndex);
        setHighlight(selectedVisibleIdx >= 0 ? selectedVisibleIdx : 0);
    }

    function openPopover() {
        if (selectEl.disabled) return;
        if (activeSelectInstance && activeSelectInstance.trigger === trigger) {
            closeActiveSelect(true);
            return;
        }

        closeActiveSelect(false);
        // Close any open [data-dropdown] menus too
        document.querySelectorAll('[data-dropdown]').forEach((dd) => {
            dd.querySelector('[data-dropdown-menu]')?.classList.add('hidden');
            dd.querySelector('[data-dropdown-toggle]')?.setAttribute('aria-expanded', 'false');
            dd.querySelector('[data-dropdown-chevron]')?.classList.remove('rotate-180');
        });

        popover = document.createElement('div');
        popover.className = 'wm-select-popover';
        popover.id = listboxId;
        popover.setAttribute('role', 'listbox');

        const needsSearch = selectEl.options.length >= 8;
        let searchInput = null;
        if (needsSearch) {
            const searchWrap = document.createElement('div');
            searchWrap.className = 'wm-select-search-wrap';
            searchInput = document.createElement('input');
            searchInput.type = 'search';
            searchInput.className = 'wm-select-search';
            searchInput.placeholder = 'Filter options...';
            searchInput.autocomplete = 'off';
            searchWrap.appendChild(searchInput);
            popover.appendChild(searchWrap);
        }

        const list = document.createElement('div');
        list.className = 'wm-select-list';
        popover.appendChild(list);

        renderOptionList(list, '');
        document.body.appendChild(popover);

        trigger.setAttribute('aria-expanded', 'true');
        positionPopover();

        list.addEventListener('click', (e) => {
            const optBtn = e.target.closest('[data-opt-index]');
            if (!optBtn || optBtn.disabled) return;
            e.preventDefault();
            e.stopPropagation();
            chooseOption(Number.parseInt(optBtn.dataset.optIndex, 10));
        });

        list.addEventListener('mousemove', (e) => {
            const optBtn = e.target.closest('[data-opt-index]');
            if (!optBtn) return;
            const btns = Array.from(list.querySelectorAll('.wm-select-option'));
            const idx = btns.indexOf(optBtn);
            if (idx >= 0 && idx !== highlightedIndex) {
                highlightedIndex = idx;
                btns.forEach((b, i) => b.classList.toggle('is-highlighted', i === idx));
            }
        });

        searchInput?.addEventListener('input', () => {
            renderOptionList(list, searchInput.value);
            positionPopover();
        });

        activeSelectInstance = {
            trigger,
            popover,
            positionPopover,
            handleKeyDown(e) {
                if (e.key === 'Escape') {
                    e.preventDefault();
                    e.stopPropagation();
                    closeActiveSelect(true);
                    return;
                }
                if (e.key === 'ArrowDown') {
                    e.preventDefault();
                    setHighlight(highlightedIndex + 1);
                    return;
                }
                if (e.key === 'ArrowUp') {
                    e.preventDefault();
                    setHighlight(highlightedIndex - 1);
                    return;
                }
                if (e.key === 'Home' && document.activeElement !== searchInput) {
                    e.preventDefault();
                    setHighlight(0);
                    return;
                }
                if (e.key === 'End' && document.activeElement !== searchInput) {
                    e.preventDefault();
                    setHighlight(visibleOptions.length - 1);
                    return;
                }
                if (e.key === 'Enter' || (e.key === ' ' && document.activeElement !== searchInput)) {
                    e.preventDefault();
                    e.stopPropagation();
                    const chosen = visibleOptions[highlightedIndex];
                    if (chosen) {
                        chooseOption(chosen.idx);
                    }
                    return;
                }
                if (e.key === 'Tab') {
                    closeActiveSelect(false);
                }
            },
            close(restoreFocus) {
                trigger.setAttribute('aria-expanded', 'false');
                popover?.remove();
                popover = null;
                if (restoreFocus) {
                    trigger.focus({ preventScroll: true });
                }
            },
        };

        if (searchInput) {
            searchInput.focus({ preventScroll: true });
        }
    }

    trigger.addEventListener('click', (e) => {
        e.preventDefault();
        e.stopPropagation();
        openPopover();
    });

    trigger.addEventListener('keydown', (e) => {
        if (activeSelectInstance && activeSelectInstance.trigger === trigger) {
            return;
        }
        if (['ArrowDown', 'ArrowUp', 'Enter', ' '].includes(e.key)) {
            e.preventDefault();
            openPopover();
        }
    });

    // Hook programmatic `.value = ...` assignments so UI always stays in sync
    const nativeValDesc = Object.getOwnPropertyDescriptor(HTMLSelectElement.prototype, 'value');
    const nativeIdxDesc = Object.getOwnPropertyDescriptor(HTMLSelectElement.prototype, 'selectedIndex');
    if (nativeValDesc?.get && nativeValDesc?.set) {
        Object.defineProperty(selectEl, 'value', {
            configurable: true,
            enumerable: true,
            get() {
                return nativeValDesc.get.call(this);
            },
            set(val) {
                nativeValDesc.set.call(this, val);
                syncTriggerUI();
            },
        });
    }
    if (nativeIdxDesc?.get && nativeIdxDesc?.set) {
        Object.defineProperty(selectEl, 'selectedIndex', {
            configurable: true,
            enumerable: true,
            get() {
                return nativeIdxDesc.get.call(this);
            },
            set(idx) {
                nativeIdxDesc.set.call(this, idx);
                syncTriggerUI();
            },
        });
    }

    selectEl.addEventListener('change', syncTriggerUI);
    selectEl.form?.addEventListener('reset', () => {
        window.requestAnimationFrame(syncTriggerUI);
    });

    // Observe dynamic option changes or i18n text translations
    const observer = new MutationObserver(() => {
        syncTriggerUI();
    });
    observer.observe(selectEl, {
        childList: true,
        subtree: true,
        characterData: true,
        attributes: true,
        attributeFilter: ['disabled', 'selected'],
    });

    selectEl._wmSync = syncTriggerUI;
    syncTriggerUI();

    return { wrapper, trigger, sync: syncTriggerUI };
}

export function initCustomDropdowns(root = document) {
    if (!root) return;
    root.querySelectorAll('select:not([data-native-select="true"])').forEach((sel) => {
        enhanceSelect(sel);
    });
}

let globalsBound = false;

export function bindCustomDropdownGlobals() {
    if (globalsBound) return;
    globalsBound = true;

    document.addEventListener('click', (e) => {
        if (!activeSelectInstance) return;
        const { trigger, popover } = activeSelectInstance;
        if (!trigger.contains(e.target) && !popover?.contains(e.target)) {
            closeActiveSelect(false);
        }
    });

    // Capture-phase keydown so Escape closes open dropdown before page/modal Escape listeners
    document.addEventListener('keydown', (e) => {
        if (activeSelectInstance) {
            activeSelectInstance.handleKeyDown(e);
            return;
        }

        // Keyboard arrow navigation inside open [data-dropdown] action menus
        const openMenuToggle = document.querySelector('[data-dropdown-toggle][aria-expanded="true"]');
        if (openMenuToggle && ['ArrowDown', 'ArrowUp'].includes(e.key)) {
            const menu = openMenuToggle.closest('[data-dropdown]')?.querySelector('[data-dropdown-menu]');
            const items = Array.from(menu?.querySelectorAll('[role="menuitem"]:not([disabled])') || []);
            if (!items.length) return;
            e.preventDefault();
            const currentIdx = items.indexOf(document.activeElement);
            const nextIdx = e.key === 'ArrowDown'
                ? (currentIdx + 1) % items.length
                : (currentIdx - 1 + items.length) % items.length;
            items[nextIdx]?.focus({ preventScroll: true });
        }
    }, true);

    window.addEventListener('resize', () => {
        activeSelectInstance?.positionPopover();
    }, { passive: true });

    window.addEventListener('scroll', (e) => {
        if (!activeSelectInstance) return;
        if (activeSelectInstance.popover?.contains(e.target)) return;
        activeSelectInstance.positionPopover();
    }, true);

    window.addEventListener('workmind:lang-changed', () => {
        document.querySelectorAll('select[data-wm-enhanced="true"]').forEach((sel) => {
            sel._wmSync?.();
        });
    });

    // Auto-enhance any dynamically inserted <select> elements
    const bodyObserver = new MutationObserver((mutations) => {
        for (const m of mutations) {
            for (const node of m.addedNodes) {
                if (node.nodeType !== Node.ELEMENT_NODE) continue;
                if (node.tagName === 'SELECT') {
                    enhanceSelect(node);
                } else if (node.querySelectorAll) {
                    node.querySelectorAll('select:not([data-native-select="true"])').forEach(enhanceSelect);
                }
            }
        }
    });
    if (document.body) {
        bodyObserver.observe(document.body, { childList: true, subtree: true });
    }
}
