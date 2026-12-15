import Swal from 'sweetalert2';
import { escapeHtml } from '../../shared/html';
import { i18n } from '../../localization';

function getCsrfToken() {
    return document.querySelector('meta[name="csrf-token"]')?.getAttribute('content') || '';
}

function isDarkMode() {
    return document.documentElement.classList.contains('dark');
}

function sanitizeOtpInput(input) {
    if (!input) return;
    input.addEventListener('input', () => {
        input.value = input.value.replace(/\D+/g, '').slice(0, 6);
    });
}

function startCooldownTimer(button, initialSeconds, getLang) {
    if (!button) return () => {};
    let remaining = Math.max(0, Number(initialSeconds) || 0);
    let timer = null;

    const render = () => {
        const lang = getLang();
        const baseLabel = lang === 'km' ? 'ផ្ញើកូដម្តងទៀត' : 'Resend code';
        if (remaining > 0) {
            button.disabled = true;
            button.textContent = `${baseLabel} (${remaining}s)`;
        } else {
            button.disabled = false;
            button.textContent = baseLabel;
        }
    };

    render();
    if (remaining > 0) {
        timer = window.setInterval(() => {
            remaining -= 1;
            render();
            if (remaining <= 0 && timer) {
                window.clearInterval(timer);
                timer = null;
            }
        }, 1000);
    }

    return () => {
        if (timer) window.clearInterval(timer);
    };
}

export function initForgotPasswordOtp(getLang = () => 'en') {
    const codeInput = document.querySelector('[data-otp-code-input]');
    sanitizeOtpInput(codeInput);

    const resendBtn = document.querySelector('[data-otp-resend-btn]');
    if (resendBtn) {
        const cooldown = Number(resendBtn.dataset.cooldown || 0);
        if (cooldown > 0) {
            startCooldownTimer(resendBtn, cooldown, getLang);
        }
    }
}

export async function postJson(url, payload) {
    const response = await fetch(url, {
        method: 'POST',
        headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'X-CSRF-TOKEN': getCsrfToken(),
        },
        body: JSON.stringify(payload),
    });

    let data = {};
    try {
        data = await response.json();
    } catch (_) {
        data = {};
    }

    if (!response.ok) {
        const firstFieldError = data.errors && typeof data.errors === 'object'
            ? Object.values(data.errors).flat().find((item) => typeof item === 'string')
            : null;
        const message = firstFieldError || data.message || 'Request failed. Please try again.';
        const error = new Error(message);
        error.status = response.status;
        error.data = data;
        throw error;
    }

    return data;
}

/**
 * Open a WorkMind-styled OTP verification modal for profile/security updates.
 * Returns the short-lived verification_token string or null if cancelled.
 */
export async function openOtpVerificationModal({
    maskedEmail,
    initialCooldown = 60,
    onResend,
    onVerify,
    getLanguage = () => 'en',
    title,
    subtitle,
}) {
    const lang = getLanguage();
    const dict = i18n[lang] || i18n.en;
    const isDark = isDarkMode();

    const modalTitle = title || dict.otp_modal_title || 'Verify OTP Code';
    const modalSubtitle = subtitle || (
        lang === 'km'
            ? `បញ្ចូលកូដ ៦ ខ្ទង់ ដែលបានផ្ញើទៅ ${maskedEmail}`
            : `Enter the 6-digit code sent to ${maskedEmail}`
    );

    let stopTimer = () => {};
    let verificationToken = null;

    const result = await Swal.fire({
        title: escapeHtml(modalTitle),
        html: `
            <div class="space-y-4 text-left">
                <p class="text-center text-xs leading-5 text-slate-500 dark:text-slate-400">
                    ${escapeHtml(modalSubtitle)}
                </p>
                <div>
                    <label for="wm-otp-modal-input" class="mb-1.5 block text-[11px] font-bold uppercase tracking-wider text-slate-500 dark:text-slate-400">
                        ${escapeHtml(dict.otp_code_label || '6-Digit OTP Code')}
                    </label>
                    <input
                        id="wm-otp-modal-input"
                        type="text"
                        inputmode="numeric"
                        autocomplete="one-time-code"
                        maxlength="6"
                        placeholder="000000"
                        class="w-full rounded-xl border border-slate-200 bg-slate-50 px-4 py-3 text-center font-mono text-2xl font-extrabold tracking-[0.38em] text-slate-900 outline-none transition focus:border-blue-500 focus:bg-white focus:ring-4 focus:ring-blue-500/15 dark:border-slate-700 dark:bg-slate-800 dark:text-white dark:focus:bg-slate-900"
                    >
                </div>
                <p id="wm-otp-modal-error" class="hidden rounded-xl border border-rose-200 bg-rose-50 px-3 py-2 text-xs font-semibold text-rose-600 dark:border-rose-900/60 dark:bg-rose-950/40 dark:text-rose-300" role="alert"></p>
                <div class="flex items-center justify-between pt-1">
                    <span class="text-[11px] text-slate-400">${escapeHtml(dict.otp_expires_note || 'Expires in 10 minutes')}</span>
                    <button
                        type="button"
                        id="wm-otp-resend-btn"
                        class="rounded-full border border-slate-200 bg-slate-50 px-3 py-1.5 text-[11px] font-bold text-slate-700 transition hover:border-blue-400 hover:text-blue-600 disabled:cursor-not-allowed disabled:opacity-50 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-200"
                    ></button>
                </div>
            </div>
        `,
        showCancelButton: true,
        confirmButtonText: escapeHtml(dict.otp_verify_save_btn || 'Verify & Save'),
        cancelButtonText: escapeHtml(dict.swal_cancel_btn || 'Cancel'),
        confirmButtonColor: '#2563eb',
        cancelButtonColor: isDark ? '#1e293b' : '#f1f5f9',
        background: isDark ? '#0f172a' : '#ffffff',
        color: isDark ? '#f8fafc' : '#0f172a',
        reverseButtons: true,
        focusConfirm: false,
        showLoaderOnConfirm: true,
        allowOutsideClick: () => !Swal.isLoading(),
        didOpen: () => {
            const input = document.getElementById('wm-otp-modal-input');
            const errorBox = document.getElementById('wm-otp-modal-error');
            const resendBtn = document.getElementById('wm-otp-resend-btn');

            sanitizeOtpInput(input);
            input?.focus();

            input?.addEventListener('keydown', (event) => {
                if (event.key === 'Enter') {
                    event.preventDefault();
                    Swal.clickConfirm();
                }
            });

            stopTimer = startCooldownTimer(resendBtn, initialCooldown, getLanguage);

            resendBtn?.addEventListener('click', async () => {
                if (resendBtn.disabled) return;
                errorBox?.classList.add('hidden');
                resendBtn.disabled = true;
                try {
                    const resendData = await onResend();
                    stopTimer();
                    stopTimer = startCooldownTimer(resendBtn, resendData?.cooldown ?? 60, getLanguage);
                } catch (err) {
                    if (errorBox) {
                        errorBox.textContent = err.message || 'Could not resend code.';
                        errorBox.classList.remove('hidden');
                    }
                    const retryAfter = Number(err?.data?.retry_after || 0);
                    stopTimer();
                    stopTimer = startCooldownTimer(resendBtn, retryAfter, getLanguage);
                }
            });
        },
        willClose: () => {
            stopTimer();
        },
        preConfirm: async () => {
            const input = document.getElementById('wm-otp-modal-input');
            const errorBox = document.getElementById('wm-otp-modal-error');
            const code = (input?.value || '').replace(/\D+/g, '');

            if (code.length !== 6) {
                if (errorBox) {
                    errorBox.textContent = lang === 'km'
                        ? 'សូមបញ្ចូលលេខកូដ OTP ៦ ខ្ទង់។'
                        : 'Please enter the 6-digit verification code.';
                    errorBox.classList.remove('hidden');
                }
                input?.focus();
                return false;
            }

            errorBox?.classList.add('hidden');

            try {
                const verifyData = await onVerify(code);
                verificationToken = verifyData?.verification_token || null;
                if (!verificationToken) {
                    throw new Error('Verification did not return a token.');
                }
                return verificationToken;
            } catch (err) {
                if (errorBox) {
                    errorBox.textContent = err.message || 'Invalid verification code.';
                    errorBox.classList.remove('hidden');
                }
                input?.focus();
                return false;
            }
        },
    });

    if (result.isConfirmed && verificationToken) {
        return verificationToken;
    }

    return null;
}
