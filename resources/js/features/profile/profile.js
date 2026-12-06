export function initProfile({ getLanguage }) {
    const profileTabButtons = document.querySelectorAll('[data-profile-tab]');
    const profileTabPanels = document.querySelectorAll('[data-profile-panel]');
    const profileForm = document.querySelector('[data-profile-form]');
    const profileSectionInput = profileForm?.querySelector('[data-profile-section]');
    const profileSaveText = profileForm?.querySelector('[data-profile-save-text]');
    const profileSectionChoices = profileForm?.querySelectorAll('[data-profile-section-choice]') ?? [];

    function syncProfileSectionTabs() {
        const selectedSections = new Set(
            [...profileSectionChoices]
                .filter((choice) => choice.checked)
                .map((choice) => choice.value),
        );

        profileTabButtons.forEach((button) => {
            if (!button.hasAttribute('data-profile-optional-tab')) return;

            const isVisible = selectedSections.has(button.dataset.profileTab);
            button.classList.toggle('hidden', !isVisible);
            button.classList.toggle('inline-flex', isVisible);
        });

        const activeTab = [...profileTabButtons].find((button) => button.getAttribute('aria-selected') === 'true');
        if (activeTab?.classList.contains('hidden')) activateProfileTab('personal');
    }

    function activateProfileTab(tabName) {
        profileTabButtons.forEach((button) => {
            const isActive = button.dataset.profileTab === tabName;
            button.setAttribute('aria-selected', isActive ? 'true' : 'false');
            button.classList.toggle('border-blue-600', isActive);
            button.classList.toggle('text-blue-600', isActive);
            button.classList.toggle('dark:text-blue-400', isActive);
            button.classList.toggle('border-transparent', !isActive);
            button.classList.toggle('text-slate-400', !isActive);
        });

        profileTabPanels.forEach((panel) => {
            const isActive = panel.dataset.profilePanel === tabName;
            panel.classList.toggle('hidden', !isActive);
            panel.setAttribute('aria-hidden', isActive ? 'false' : 'true');

            panel.querySelectorAll('input, select, textarea').forEach((control) => {
                if (!Object.hasOwn(control.dataset, 'profileOriginallyDisabled')) {
                    control.dataset.profileOriginallyDisabled = control.disabled ? 'true' : 'false';
                }

                control.disabled = !isActive || control.dataset.profileOriginallyDisabled === 'true';
            });
        });

        if (profileSectionInput) profileSectionInput.value = tabName;
        if (profileSaveText) {
            const kmSectionNames = {
                personal: 'ព័ត៌មានផ្ទាល់ខ្លួន',
                work: 'ព័ត៌មានការងារ',
                study: 'ព័ត៌មានការសិក្សា',
                other: 'ព័ត៌មានជំនាញ និងផ្សេងៗ',
            };
            profileSaveText.textContent = getLanguage() === 'km'
                ? `រក្សាទុក${kmSectionNames[tabName] || ''}`
                : `Save ${tabName} information`;
        }

        window.history.replaceState(null, '', tabName === 'personal' ? window.location.pathname : `#${tabName}`);
    }

    const syncProfileChips = () => {
        if (!profileForm) return;
        profileForm.querySelectorAll('[data-profile-chip]').forEach((chip) => {
            const fieldName = chip.dataset.profileChip;
            const value = chip.dataset.chipValue || '';
            const target = profileForm.querySelector(`[name="${fieldName}"]`);
            const items = String(target?.value || '').split(/[,\n]+/).map((s) => s.trim()).filter(Boolean);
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

    profileForm?.querySelectorAll('[data-profile-chip]').forEach((chip) => {
        chip.addEventListener('click', () => {
            const fieldName = chip.dataset.profileChip;
            const value = chip.dataset.chipValue || '';
            const target = profileForm.querySelector(`[name="${fieldName}"]`);
            if (!target || target.disabled) return;
            const items = String(target.value || '').split(/[,\n]+/).map((s) => s.trim()).filter(Boolean);
            const exists = items.some((item) => item.toLowerCase() === value.toLowerCase());
            target.value = (exists ? items.filter((item) => item.toLowerCase() !== value.toLowerCase()) : [...items, value]).join(', ');
            syncProfileChips();
        });
    });

    profileForm?.addEventListener('input', syncProfileChips);
    window.addEventListener('workmind:lang-changed', () => {
        if (profileSectionInput && profileSaveText) {
            activateProfileTab(profileSectionInput.value || 'personal');
        }
    });

    profileTabButtons.forEach((button) => {
        button.addEventListener('click', () => activateProfileTab(button.dataset.profileTab));
    });

    if (profileTabButtons.length) {
        syncProfileSectionTabs();
        const requestedTab = window.location.hash.replace('#', '');
        const validTab = [...profileTabButtons].some((button) => (
            button.dataset.profileTab === requestedTab && !button.classList.contains('hidden')
        ));
        activateProfileTab(validTab ? requestedTab : 'personal');
        syncProfileChips();
    }

    const profileAvatarForm = document.querySelector('[data-profile-avatar-form]');
    const profileAvatarInput = profileAvatarForm?.querySelector('[data-profile-avatar-input]');
    const profileAvatarData = profileAvatarForm?.querySelector('[data-profile-avatar-data]');
    const profileAvatarPreview = document.querySelector('[data-profile-avatar-preview]');
    const profileAvatarInitials = document.querySelector('[data-profile-avatar-initials]');

    profileAvatarInput?.addEventListener('change', () => {
        const file = profileAvatarInput.files?.[0];
        if (!file) return;

        const reader = new FileReader();
        reader.onload = () => {
            const rawResult = typeof reader.result === 'string' ? reader.result : '';
            if (!rawResult) {
                profileAvatarForm.submit();
                return;
            }

            const img = new Image();
            img.onload = () => {
                const size = 320;
                const canvas = document.createElement('canvas');
                canvas.width = size;
                canvas.height = size;
                const ctx = canvas.getContext('2d');
                if (!ctx) {
                    profileAvatarForm.submit();
                    return;
                }
                const crop = Math.min(img.width, img.height);
                const sx = Math.floor((img.width - crop) / 2);
                const sy = Math.floor((img.height - crop) / 2);
                ctx.drawImage(img, sx, sy, crop, crop, 0, 0, size, size);

                const compressed = canvas.toDataURL('image/jpeg', 0.84);
                if (profileAvatarPreview) {
                    profileAvatarPreview.src = compressed;
                    profileAvatarPreview.classList.remove('hidden');
                }
                profileAvatarInitials?.classList.add('hidden');
                if (profileAvatarData) {
                    profileAvatarData.value = compressed;
                    profileAvatarInput.value = '';
                }
                profileAvatarForm.submit();
            };
            img.onerror = () => profileAvatarForm.submit();
            img.src = rawResult;
        };
        reader.onerror = () => profileAvatarForm.submit();
        reader.readAsDataURL(file);
    });


}
