import { escapeHtml } from '../../shared/html';

export function initOnboarding({ getLanguage, showToast }) {
    // Guided account setup: the WorkMind profile and Nova preferences are saved together.
    const onboardingRoot = document.querySelector('[data-onboarding-root]');
    if (onboardingRoot) {
        const form = onboardingRoot.querySelector('[data-onboarding-form]');
        const panels = [...onboardingRoot.querySelectorAll('[data-onboarding-step]')];
        const stepLinks = [...onboardingRoot.querySelectorAll('[data-onboarding-step-link]')];
        const nextButton = onboardingRoot.querySelector('[data-onboarding-next]');
        const backButton = onboardingRoot.querySelector('[data-onboarding-back]');
        const submitButton = onboardingRoot.querySelector('[data-onboarding-submit]');
        const progress = onboardingRoot.querySelector('[data-onboarding-progress]');
        const progressBar = onboardingRoot.querySelector('[data-onboarding-progress-bar]');
        const areaChoices = [...onboardingRoot.querySelectorAll('[data-onboarding-area]')];
        const previewInitials = onboardingRoot.querySelector('[data-onboarding-preview-initials]');
        const previewName = onboardingRoot.querySelector('[data-onboarding-preview-name]');
        const previewHeadline = onboardingRoot.querySelector('[data-onboarding-preview-headline]');
        const welcomeName = onboardingRoot.querySelector('[data-onboarding-welcome-name]');
        const completionPercent = onboardingRoot.querySelector('[data-onboarding-completion-percent]');
        const completionBar = onboardingRoot.querySelector('[data-onboarding-completion-bar]');
        const summaryContainer = onboardingRoot.querySelector('[data-onboarding-summary]');
        const reduceMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
        let activeStep = Math.min(3, Math.max(1, Number.parseInt(onboardingRoot.dataset.initialStep, 10) || 1));

        const computeInitials = (rawName) => {
            const parts = String(rawName || '').trim().split(/\s+/).filter(Boolean);
            if (parts.length === 0) return 'WM';
            if (parts.length === 1) return parts[0].slice(0, 1).toUpperCase();
            return `${parts[0].slice(0, 1)}${parts[1].slice(0, 1)}`.toUpperCase();
        };

        const parseCommaList = (raw) => String(raw || '')
            .split(/[,\n]+/)
            .map((item) => item.trim())
            .filter(Boolean);

        const syncChipStates = () => {
            onboardingRoot.querySelectorAll('[data-onboarding-chip]').forEach((chip) => {
                const fieldName = chip.dataset.onboardingChip;
                const value = chip.dataset.chipValue || '';
                const target = form?.querySelector(`[name="${fieldName}"]`);
                const items = parseCommaList(target?.value);
                const active = items.some((item) => item.toLowerCase() === value.toLowerCase());
                chip.classList.toggle('border-blue-500', active && fieldName === 'skills');
                chip.classList.toggle('bg-blue-50', active && fieldName === 'skills');
                chip.classList.toggle('text-blue-700', active && fieldName === 'skills');
                chip.classList.toggle('border-violet-500', active && fieldName === 'interests');
                chip.classList.toggle('bg-violet-50', active && fieldName === 'interests');
                chip.classList.toggle('text-violet-700', active && fieldName === 'interests');
                chip.textContent = `${active ? '✓' : '+'} ${value}`;
            });
        };

        const updateLivePreviewAndSummary = () => {
            if (!form) return;
            const val = (name) => form.querySelector(`[name="${name}"]`)?.value?.trim() || '';
            const selectedAreas = areaChoices.filter((c) => c.checked).map((c) => c.value);
            const nameVal = val('name') || 'WorkMind Member';
            const headlineVal = val('headline');

            if (previewInitials) previewInitials.textContent = computeInitials(nameVal);
            if (previewName) previewName.textContent = nameVal;
            if (welcomeName) welcomeName.textContent = nameVal;
            if (previewHeadline) {
                previewHeadline.textContent = headlineVal || (getLanguage() === 'km' ? 'សមាជិក WorkMind' : 'WorkMind Member');
            }

            const fields = [val('name'), headlineVal, val('bio'), val('city'), val('country')];
            if (selectedAreas.includes('work')) {
                fields.push(val('work_status'), val('job_title'), val('company'), val('industry'));
            }
            if (selectedAreas.includes('study')) {
                fields.push(val('study_status'), val('education_level'), val('institution'), val('field_of_study'));
            }
            if (selectedAreas.includes('other')) {
                fields.push(val('skills'), val('interests'), val('website'));
            }
            const filled = fields.filter(Boolean).length;
            const pct = Math.round((filled / Math.max(1, fields.length)) * 100);
            if (completionPercent) completionPercent.textContent = `${pct}%`;
            if (completionBar) completionBar.style.width = `${pct}%`;

            if (summaryContainer) {
                const isKm = getLanguage() === 'km';
                const rows = [];
                rows.push([isKm ? 'ឈ្មោះពេញ' : 'Full name', nameVal]);
                const emailVal = onboardingRoot.dataset.userEmail || '';
                if (emailVal) rows.push([isKm ? 'អ៊ីមែល' : 'Email', emailVal]);
                if (headlineVal) rows.push([isKm ? 'មុខតំណែង' : 'Headline', headlineVal]);
                const loc = [val('city'), val('country')].filter(Boolean).join(', ');
                if (loc) rows.push([isKm ? 'ទីតាំង' : 'Location', loc]);
                if (selectedAreas.includes('work') && (val('job_title') || val('company'))) {
                    rows.push([isKm ? 'ការងារ' : 'Work', [val('job_title'), val('company')].filter(Boolean).join(' @ ')]);
                }
                if (selectedAreas.includes('study') && (val('institution') || val('field_of_study'))) {
                    rows.push([isKm ? 'ការសិក្សា' : 'Study', [val('institution'), val('field_of_study')].filter(Boolean).join(' · ')]);
                }
                if (selectedAreas.includes('other') && val('skills')) {
                    rows.push([isKm ? 'ជំនាញ' : 'Skills', val('skills')]);
                }
                const occSelect = form.querySelector('select[name="occupation"]');
                const expSelect = form.querySelector('select[name="experience_level"]');
                if (occSelect?.value) {
                    const occLabel = occSelect.options[occSelect.selectedIndex]?.textContent || occSelect.value;
                    const expLabel = expSelect?.options[expSelect.selectedIndex]?.textContent || expSelect?.value || '';
                    rows.push([isKm ? 'តួនាទីសំខាន់' : 'Main role', [occLabel, expLabel].filter(Boolean).join(' · ')]);
                }
                summaryContainer.innerHTML = rows.map(([label, value]) => (
                    `<div class="flex items-start justify-between gap-4 border-b border-slate-200/70 pb-1.5 last:border-b-0 last:pb-0 dark:border-slate-700/60">`
                    + `<dt class="shrink-0 font-bold text-slate-500 dark:text-slate-400">${escapeHtml(label)}</dt>`
                    + `<dd class="text-right font-semibold text-slate-800 dark:text-slate-200 break-words">${escapeHtml(value)}</dd>`
                    + `</div>`
                )).join('');
            }
            syncChipStates();
        };

        const syncAreaPanels = () => {
            const selected = new Set(areaChoices.filter((choice) => choice.checked).map((choice) => choice.value));
            onboardingRoot.querySelectorAll('[data-onboarding-area-panel]').forEach((panel) => {
                const isSelected = selected.has(panel.dataset.onboardingAreaPanel);
                const isEntering = isSelected && panel.classList.contains('hidden');
                panel.classList.toggle('hidden', !isSelected);
                panel.querySelectorAll('input, select, textarea').forEach((field) => {
                    field.disabled = !isSelected;
                });
                if (isEntering && !reduceMotion) {
                    panel.animate([
                        { opacity: 0, transform: 'translateY(-10px)' },
                        { opacity: 1, transform: 'translateY(0)' },
                    ], { duration: 360, easing: 'cubic-bezier(0.16, 1, 0.3, 1)' });
                }
            });
            updateLivePreviewAndSummary();
        };

        const showStep = (step) => {
            const previousStep = activeStep;
            const nextStep = Math.min(3, Math.max(1, step));
            const direction = nextStep >= previousStep ? 1 : -1;
            activeStep = nextStep;
            let activePanel = null;
            panels.forEach((panel) => {
                const isActive = Number(panel.dataset.onboardingStep) === activeStep;
                panel.classList.toggle('hidden', !isActive);
                if (isActive) activePanel = panel;
            });
            if (activePanel && !reduceMotion) {
                activePanel.animate([
                    { opacity: 0, transform: `translateX(${direction * 30}px) scale(0.99)` },
                    { opacity: 1, transform: 'translateX(0) scale(1)' },
                ], { duration: 480, easing: 'cubic-bezier(0.16, 1, 0.3, 1)' });
            }
            stepLinks.forEach((link) => {
                const stepNumber = Number(link.dataset.onboardingStepLink);
                const isActive = stepNumber === activeStep;
                const isComplete = stepNumber < activeStep;
                link.classList.toggle('opacity-60', !isActive);
                link.classList.toggle('opacity-100', isActive);
                link.classList.toggle('is-complete', isComplete);
                link.setAttribute('aria-current', isActive ? 'step' : 'false');
                const indicator = link.querySelector('[data-onboarding-step-indicator]');
                if (indicator) indicator.textContent = isComplete ? '✓' : String(stepNumber);
            });
            backButton?.classList.toggle('invisible', activeStep === 1);
            nextButton?.classList.toggle('hidden', activeStep === 3);
            submitButton?.classList.toggle('hidden', activeStep !== 3);
            if (progress) progress.textContent = `${activeStep} / 3`;
            if (progressBar) progressBar.style.width = `${(activeStep / 3) * 100}%`;
            updateLivePreviewAndSummary();
            window.scrollTo({ top: 0, behavior: reduceMotion ? 'auto' : 'smooth' });
        };

        const validateCurrentStep = () => {
            const panel = panels.find((item) => Number(item.dataset.onboardingStep) === activeStep);
            const invalidField = [...(panel?.querySelectorAll('input, select, textarea') || [])]
                .find((field) => !field.disabled && !field.checkValidity());
            if (invalidField) {
                invalidField.reportValidity();
                return false;
            }
            if (activeStep === 2 && !areaChoices.some((choice) => choice.checked)) {
                showToast('error', getLanguage() === 'km' ? 'សូមជ្រើសរើសយ៉ាងហោចណាស់មួយ' : 'Choose at least one profile area.');
                return false;
            }
            if (activeStep === 3) {
                const hasLearning = form.querySelectorAll('input[name="learning_interests[]"]:checked').length > 0;
                const hasHelp = form.querySelectorAll('input[name="assistance_areas[]"]:checked').length > 0;
                if (!hasLearning || !hasHelp) {
                    showToast('error', getLanguage() === 'km' ? 'សូមជ្រើសរើសចំណាប់អារម្មណ៍ និងជំនួយសម្រាប់ Nova' : 'Choose at least one learning interest and one way Nova can help.');
                    return false;
                }
            }
            return true;
        };

        onboardingRoot.querySelectorAll('[data-onboarding-chip]').forEach((chip) => {
            chip.addEventListener('click', () => {
                const fieldName = chip.dataset.onboardingChip;
                const value = chip.dataset.chipValue || '';
                const target = form?.querySelector(`[name="${fieldName}"]`);
                if (!target || target.disabled) return;
                const items = parseCommaList(target.value);
                const exists = items.some((item) => item.toLowerCase() === value.toLowerCase());
                const nextItems = exists
                    ? items.filter((item) => item.toLowerCase() !== value.toLowerCase())
                    : [...items, value];
                target.value = nextItems.join(', ');
                updateLivePreviewAndSummary();
            });
        });

        form?.addEventListener('input', updateLivePreviewAndSummary);
        form?.addEventListener('change', updateLivePreviewAndSummary);
        form?.addEventListener('keydown', (event) => {
            if (event.key === 'Enter' && event.target.tagName === 'INPUT' && activeStep < 3) {
                event.preventDefault();
                if (validateCurrentStep()) showStep(activeStep + 1);
            }
        });
        window.addEventListener('workmind:lang-changed', updateLivePreviewAndSummary);

        areaChoices.forEach((choice) => choice.addEventListener('change', syncAreaPanels));
        nextButton?.addEventListener('click', () => {
            if (validateCurrentStep()) showStep(activeStep + 1);
        });
        backButton?.addEventListener('click', () => showStep(activeStep - 1));
        stepLinks.forEach((link) => link.addEventListener('click', () => {
            const requestedStep = Number(link.dataset.onboardingStepLink);
            if (requestedStep > activeStep + 1) return;
            if (requestedStep < activeStep || validateCurrentStep()) showStep(requestedStep);
        }));
        form?.addEventListener('submit', (event) => {
            if (!validateCurrentStep()) {
                event.preventDefault();
                return;
            }
            submitButton.disabled = true;
            submitButton.classList.add('is-loading');
            const label = submitButton.querySelector('span');
            if (label) label.textContent = getLanguage() === 'km' ? 'កំពុងរៀបចំ WorkMind...' : 'Setting up WorkMind...';
        });

        syncAreaPanels();
        showStep(activeStep);
    }

}
