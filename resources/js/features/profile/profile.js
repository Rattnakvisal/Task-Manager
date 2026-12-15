import { openOtpVerificationModal, postJson } from '../auth/otp';

export function initProfile({ getLanguage }) {
    const profileTabButtons = document.querySelectorAll('[data-profile-tab]');
    const profileTabPanels = document.querySelectorAll('[data-profile-panel]');
    const profileForm = document.querySelector('[data-profile-form]');
    const securityPanel = document.getElementById('profile-panel-security');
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

        const isSecurityTab = tabName === 'security';
        profileForm?.classList.toggle('hidden', isSecurityTab);
        securityPanel?.classList.toggle('hidden', !isSecurityTab);
        securityPanel?.setAttribute('aria-hidden', isSecurityTab ? 'false' : 'true');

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

        if (!isSecurityTab) {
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
        const activeTab = [...profileTabButtons].find((button) => button.getAttribute('aria-selected') === 'true');
        const tabName = activeTab?.dataset.profileTab || profileSectionInput?.value || 'personal';
        activateProfileTab(tabName);
    });

    profileTabButtons.forEach((button) => {
        button.addEventListener('click', () => activateProfileTab(button.dataset.profileTab));
    });

    document.querySelectorAll('[data-open-security-tab]').forEach((button) => {
        button.addEventListener('click', () => activateProfileTab('security'));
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

    function attachOtpGuard(form, { purpose, buildPayload, beforeOpen }) {
        if (!form) return;

        form.addEventListener('submit', async (event) => {
            if (form.dataset.otpVerifiedSubmit === 'true') {
                delete form.dataset.otpVerifiedSubmit;
                return;
            }

            event.preventDefault();
            event.stopPropagation();

            if (!form.reportValidity()) {
                return;
            }

            if (beforeOpen && !beforeOpen(form)) {
                return;
            }

            const sendUrl = form.dataset.otpSendUrl;
            const verifyUrl = form.dataset.otpVerifyUrl;
            const tokenInput = form.querySelector('[data-profile-otp-token], [data-security-otp-token]');
            if (!sendUrl || !verifyUrl || !tokenInput) {
                return;
            }

            const lang = getLanguage();
            window.showLoadingAlert?.(
                lang === 'km' ? 'កំពុងផ្ញើលេខកូដ OTP...' : 'Sending verification code...',
                lang === 'km' ? 'សូមរង់ចាំបន្តិច...' : 'Checking your email via Resend...',
            );

            let sendData;
            try {
                sendData = await postJson(sendUrl, { purpose, ...buildPayload(form) });
            } catch (err) {
                if (err.status === 429 && err.data?.retry_after) {
                    sendData = {
                        masked_email: buildPayload(form).new_email || 'your email',
                        cooldown: Number(err.data.retry_after),
                    };
                } else {
                    window.showErrorAlert?.(
                        lang === 'km' ? 'មិនអាចផ្ញើ OTP បានទេ' : 'Verification failed',
                        err.message || 'Unable to send verification code.',
                    );
                    return;
                }
            }

            const verifiedToken = await openOtpVerificationModal({
                maskedEmail: sendData.masked_email || 'your email',
                initialCooldown: sendData.cooldown ?? 60,
                getLanguage,
                onResend: () => postJson(sendUrl, { purpose, ...buildPayload(form) }),
                onVerify: (otp) => postJson(verifyUrl, { purpose, otp, ...buildPayload(form) }),
            });

            if (!verifiedToken) {
                return;
            }

            tokenInput.value = verifiedToken;
            form.dataset.otpVerifiedSubmit = 'true';
            window.showLoadingAlert?.(
                lang === 'km' ? 'កំពុងរក្សាទុកព័ត៌មាន...' : 'Saving changes...',
                lang === 'km' ? 'សូមរង់ចាំបន្តិច...' : 'Please wait a moment...',
            );
            form.requestSubmit ? form.requestSubmit() : form.submit();
        });
    }

    attachOtpGuard(profileForm, {
        purpose: 'profile_update',
        buildPayload: () => ({}),
    });

    const securityEmailForm = document.querySelector('[data-security-email-form]');
    attachOtpGuard(securityEmailForm, {
        purpose: 'email_change',
        buildPayload: (form) => ({
            new_email: form.querySelector('[name="new_email"]')?.value?.trim() || '',
            current_password: form.querySelector('[name="current_password"]')?.value || '',
        }),
    });

    const securityPasswordForm = document.querySelector('[data-security-password-form]');
    attachOtpGuard(securityPasswordForm, {
        purpose: 'password_change',
        beforeOpen: (form) => {
            const password = form.querySelector('[name="password"]')?.value || '';
            const confirmation = form.querySelector('[name="password_confirmation"]')?.value || '';
            if (password !== confirmation) {
                window.showFormValidationError?.(
                    getLanguage() === 'km' ? 'សូមពិនិត្យមើលពាក្យសម្ងាត់' : 'Passwords do not match',
                    getLanguage() === 'km'
                        ? 'ពាក្យសម្ងាត់ថ្មី និងការបញ្ជាក់ពាក្យសម្ងាត់មិនដូចគ្នាទេ។'
                        : 'New password and confirmation must match.',
                    form.querySelector('[name="password_confirmation"]'),
                );
                return false;
            }
            return true;
        },
        buildPayload: (form) => ({
            current_password: form.querySelector('[name="current_password"]')?.value || '',
        }),
    });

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
