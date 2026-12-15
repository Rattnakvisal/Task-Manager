<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="csrf-token" content="{{ csrf_token() }}">
    <title>Forgot password · WorkMind</title>
    <link rel="icon" type="image/png" href="{{ asset('images/Logo/Glossy Blue Checklist App Icon.png') }}">
    @vite(['resources/css/app.css', 'resources/js/app.js'])
</head>
<body class="auth-page relative" data-auth-mode="forgot">
    <div class="fixed top-5 right-5 z-50">
        <button type="button" data-theme-toggle
            class="relative flex h-10 w-10 items-center justify-center rounded-xl border border-slate-200/80 bg-white text-slate-600 shadow-sm transition hover:border-slate-300 hover:bg-slate-50 hover:text-slate-900 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300 dark:hover:border-slate-600 dark:hover:bg-slate-700"
            aria-label="Toggle theme" title="Toggle Theme">
            <svg data-theme-sun viewBox="0 0 24 24" class="h-4.5 w-4.5 text-amber-500 transition" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="4"/><path d="M12 2v2M12 20v2M4.93 4.93l1.42 1.42M17.66 17.66l1.41 1.41M2 12h2M20 12h2M4.93 19.07l1.42-1.42M17.66 6.34l1.41-1.41"/></svg>
            <svg data-theme-moon viewBox="0 0 24 24" class="hidden h-4.5 w-4.5 text-blue-400 transition" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M21 12.79A9 9 0 1 1 11.21 3 7 7 0 0 0 21 12.79Z"/></svg>
        </button>
    </div>

    @if (session('success'))
        <div id="flash-session-success" data-message="{{ session('success') }}" class="hidden"></div>
    @endif
    @if (session('error'))
        <div id="flash-session-error" data-message="{{ session('error') }}" class="hidden"></div>
    @endif
    @if ($errors->any())
        <div id="flash-session-errors" data-errors="{{ json_encode($errors->all()) }}" class="hidden"></div>
    @endif

    <main class="auth-otp-card" data-forgot-otp-page>
        <div class="auth-form-content">
            <a href="{{ route('login', [], false) }}" class="mb-4 inline-flex items-center gap-2.5 text-sm font-extrabold text-slate-900 dark:text-white">
                <img src="{{ asset('images/Logo/Glossy Blue Checklist App Icon.png') }}" alt="" class="h-8 w-8 rounded-lg object-contain">
                <span>WorkMind</span>
            </a>

            <p class="auth-eyebrow">Account recovery</p>
            <h1>
                @if ($step === 'verify')
                    Verify OTP code
                @elseif ($step === 'reset')
                    Create new password
                @else
                    Forgot password
                @endif
            </h1>
            <p class="auth-subtitle">
                @if ($step === 'verify')
                    Enter the 6-digit code sent to <strong>{{ $maskedEmail ?: $email }}</strong>.
                @elseif ($step === 'reset')
                    Choose a strong new password for <strong>{{ $maskedEmail ?: $email }}</strong>.
                @else
                    Enter your account email and we will send a 6-digit OTP verification code.
                @endif
            </p>

            <div class="auth-otp-steps" aria-label="Password reset steps">
                <div class="auth-otp-step {{ $step === 'email' ? 'is-active' : 'is-done' }}">1. Email</div>
                <div class="auth-otp-step {{ $step === 'verify' ? 'is-active' : ($step === 'reset' ? 'is-done' : '') }}">2. Verify OTP</div>
                <div class="auth-otp-step {{ $step === 'reset' ? 'is-active' : '' }}">3. Password</div>
            </div>

            @if (session('otp_notice'))
                <div class="mb-4 rounded-xl border border-blue-200 bg-blue-50 px-3.5 py-2.5 text-xs font-semibold text-blue-700 dark:border-blue-900/60 dark:bg-blue-950/40 dark:text-blue-300">
                    {{ session('otp_notice') }}
                </div>
            @endif

            @if ($step === 'email')
                <form method="POST" action="{{ route('password.otp.send', [], false) }}" data-animated-form>
                    @csrf
                    <div class="auth-field">
                        <label for="forgot-email">Email address</label>
                        <input id="forgot-email" name="email" type="email" value="{{ old('email', $email) }}" autocomplete="email" inputmode="email" placeholder="you@example.com" required>
                        @error('email') <p class="auth-error" role="alert">{{ $message }}</p> @enderror
                    </div>
                    <button type="submit" class="auth-submit">Send OTP code</button>
                </form>
            @elseif ($step === 'verify')
                <form method="POST" action="{{ route('password.otp.verify', [], false) }}" data-animated-form>
                    @csrf
                    <input type="hidden" name="email" value="{{ $email }}">
                    <div class="auth-field">
                        <label for="forgot-otp-code">6-digit verification code</label>
                        <input id="forgot-otp-code" name="otp" type="text" inputmode="numeric" autocomplete="one-time-code" maxlength="6" pattern="[0-9]{6}" placeholder="000000" class="auth-otp-input" data-otp-code-input required>
                        @error('otp') <p class="auth-error" role="alert">{{ $message }}</p> @enderror
                    </div>
                    <button type="submit" class="auth-submit">Verify OTP</button>
                </form>

                <div class="auth-otp-actions">
                    <a href="{{ route('password.request', ['step' => 'email'], false) }}" class="text-xs font-semibold text-slate-500 hover:text-blue-600 dark:text-slate-400">Change email</a>
                    <form method="POST" action="{{ route('password.otp.send', [], false) }}" class="m-0">
                        @csrf
                        <input type="hidden" name="email" value="{{ $email }}">
                        <button type="submit" class="auth-secondary-btn" data-otp-resend-btn data-cooldown="{{ $cooldown }}">
                            Resend code
                        </button>
                    </form>
                </div>
            @else
                <form method="POST" action="{{ route('password.otp.reset', [], false) }}" data-animated-form>
                    @csrf
                    <input type="hidden" name="email" value="{{ $email }}">
                    <input type="hidden" name="otp_verification_token" value="{{ $verificationToken }}">

                    <div class="auth-field">
                        <label for="reset-password">New password</label>
                        <div class="auth-password-wrap">
                            <input id="reset-password" name="password" type="password" autocomplete="new-password"
                                minlength="8" pattern="(?=.*[a-z])(?=.*[A-Z])(?=.*[0-9])(?=.*[^A-Za-z0-9]).{8,}"
                                title="Use at least 8 characters with uppercase, lowercase, a number, and a symbol."
                                required>
                            <button type="button" class="auth-password-toggle" data-password-toggle="reset-password" aria-label="Show password" aria-pressed="false">
                                <svg class="eye-open" viewBox="0 0 24 24" aria-hidden="true"><path d="M2 12s3.5-6 10-6 10 6 10 6-3.5 6-10 6S2 12 2 12Z"/><circle cx="12" cy="12" r="3"/></svg>
                                <svg class="eye-closed" viewBox="0 0 24 24" aria-hidden="true"><path d="m3 3 18 18M10.6 10.7a2 2 0 0 0 2.7 2.7M9.9 4.2A10.8 10.8 0 0 1 12 4c6.5 0 10 8 10 8a17 17 0 0 1-2.1 3.1M6.6 6.6C3.5 8.5 2 12 2 12s3.5 8 10 8a10 10 0 0 0 4-.8"/></svg>
                            </button>
                        </div>
                        @error('password') <p class="auth-error" role="alert">{{ $message }}</p> @enderror
                    </div>

                    <div class="auth-field">
                        <label for="reset-password-confirmation">Confirm new password</label>
                        <div class="auth-password-wrap">
                            <input id="reset-password-confirmation" name="password_confirmation" type="password" autocomplete="new-password" minlength="8" required>
                            <button type="button" class="auth-password-toggle" data-password-toggle="reset-password-confirmation" aria-label="Show password" aria-pressed="false">
                                <svg class="eye-open" viewBox="0 0 24 24" aria-hidden="true"><path d="M2 12s3.5-6 10-6 10 6 10 6-3.5 6-10 6S2 12 2 12Z"/><circle cx="12" cy="12" r="3"/></svg>
                                <svg class="eye-closed" viewBox="0 0 24 24" aria-hidden="true"><path d="m3 3 18 18M10.6 10.7a2 2 0 0 0 2.7 2.7M9.9 4.2A10.8 10.8 0 0 1 12 4c6.5 0 10 8 10 8a17 17 0 0 1-2.1 3.1M6.6 6.6C3.5 8.5 2 12 2 12s3.5 8 10 8a10 10 0 0 0 4-.8"/></svg>
                            </button>
                        </div>
                    </div>

                    <p class="auth-hint">8+ characters with uppercase, lowercase, a number, and a symbol.</p>
                    <button type="submit" class="auth-submit">Reset password</button>
                </form>
            @endif

            <a href="{{ route('login', [], false) }}" class="auth-back-link">
                ← Back to sign in
            </a>
        </div>
    </main>
</body>
</html>
