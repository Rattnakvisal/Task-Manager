<?php

namespace App\Services;

use App\Exceptions\OtpCooldownException;
use App\Exceptions\OtpDeliveryException;
use App\Mail\OtpVerificationMail;
use App\Models\OtpCode;
use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;
use Throwable;

class OtpService
{
    public const PURPOSE_PASSWORD_RESET = 'password_reset';

    public const PURPOSE_PROFILE_UPDATE = 'profile_update';

    public const PURPOSE_EMAIL_CHANGE = 'email_change';

    public const PURPOSE_PASSWORD_CHANGE = 'password_change';

    public const OTP_LENGTH = 6;

    public const OTP_TTL_MINUTES = 10;

    public const VERIFIED_TOKEN_TTL_MINUTES = 15;

    public const RESEND_COOLDOWN_SECONDS = 60;

    public const MAX_ATTEMPTS = 5;

    public const ALLOWED_PROFILE_PURPOSES = [
        self::PURPOSE_PROFILE_UPDATE,
        self::PURPOSE_EMAIL_CHANGE,
        self::PURPOSE_PASSWORD_CHANGE,
    ];

    /**
     * Generate, persist, and deliver a 6-digit OTP email.
     *
     * @param  array<string, mixed>  $payload
     * @return array{otp: OtpCode, expires_in: int, cooldown: int, masked_email: string}
     */
    public function sendOtp(
        string $email,
        string $purpose,
        ?User $user = null,
        array $payload = [],
        ?string $ipAddress = null,
    ): array {
        $normalizedEmail = $this->normalizeEmail($email);

        $recent = OtpCode::query()
            ->where('purpose', $purpose)
            ->when(
                $user !== null,
                fn ($query) => $query->where('user_id', $user->id),
                fn ($query) => $query->where('email', $normalizedEmail),
            )
            ->whereNull('used_at')
            ->whereNull('verified_at')
            ->latest('id')
            ->first();

        if ($recent && $recent->created_at !== null) {
            $cooldownUntil = $recent->created_at->copy()->addSeconds(self::RESEND_COOLDOWN_SECONDS);
            if ($cooldownUntil->isFuture()) {
                $retryAfter = max(1, (int) now()->diffInSeconds($cooldownUntil));
                throw new OtpCooldownException($retryAfter);
            }
        }

        $plainCode = $this->generateCode();

        $otp = DB::transaction(function () use ($normalizedEmail, $purpose, $user, $payload, $ipAddress, $plainCode) {
            OtpCode::query()
                ->where('purpose', $purpose)
                ->whereNull('used_at')
                ->when(
                    $user !== null,
                    fn ($query) => $query->where('user_id', $user->id),
                    fn ($query) => $query->where('email', $normalizedEmail),
                )
                ->update(['used_at' => now()]);

            return OtpCode::create([
                'user_id' => $user?->id,
                'email' => $normalizedEmail,
                'purpose' => $purpose,
                'code_hash' => $this->hashCode($normalizedEmail, $purpose, $plainCode),
                'attempts' => 0,
                'payload' => $payload !== [] ? $payload : null,
                'expires_at' => now()->addMinutes(self::OTP_TTL_MINUTES),
                'ip_address' => $ipAddress,
            ]);
        });

        try {
            Mail::to($normalizedEmail)->send(new OtpVerificationMail(
                otpCode: $plainCode,
                purpose: $purpose,
                expiresInMinutes: self::OTP_TTL_MINUTES,
                recipientName: $user?->name,
            ));
        } catch (Throwable $exception) {
            $otp->delete();

            Log::warning('Failed to send OTP verification email.', [
                'purpose' => $purpose,
                'message' => $exception->getMessage(),
            ]);

            $missingConfig = str_contains($exception->getMessage(), 'RESEND_API_KEY')
                || str_contains($exception->getMessage(), 'Resend API key is not configured');

            $message = $missingConfig
                ? 'Email delivery is not configured yet. Set RESEND_API_KEY in your .env file to send verification codes.'
                : 'Unable to send the verification code right now. Please try again later.';

            throw new OtpDeliveryException($message, $missingConfig);
        }

        return [
            'otp' => $otp,
            'expires_in' => self::OTP_TTL_MINUTES * 60,
            'cooldown' => self::RESEND_COOLDOWN_SECONDS,
            'masked_email' => $this->maskEmail($normalizedEmail),
        ];
    }

    /**
     * Verify a 6-digit OTP and issue a short-lived verification token.
     *
     * @return array{verification_token: string, expires_in: int, otp: OtpCode}
     */
    public function verifyOtp(
        string $email,
        string $purpose,
        string $code,
        ?User $user = null,
    ): array {
        $normalizedEmail = $this->normalizeEmail($email);
        $cleanCode = preg_replace('/\D+/', '', trim($code)) ?? '';

        if (strlen($cleanCode) !== self::OTP_LENGTH) {
            throw ValidationException::withMessages([
                'otp' => 'Please enter the 6-digit verification code.',
            ]);
        }

        $otp = OtpCode::query()
            ->where('email', $normalizedEmail)
            ->where('purpose', $purpose)
            ->when($user !== null, fn ($query) => $query->where('user_id', $user->id))
            ->whereNull('used_at')
            ->whereNull('verified_at')
            ->latest('id')
            ->first();

        if (! $otp) {
            throw ValidationException::withMessages([
                'otp' => 'Invalid or expired verification code.',
            ]);
        }

        if ($otp->expires_at->isPast()) {
            $otp->forceFill(['used_at' => now()])->save();

            throw ValidationException::withMessages([
                'otp' => 'This verification code has expired. Please request a new code.',
            ]);
        }

        if ($otp->attempts >= self::MAX_ATTEMPTS) {
            $otp->forceFill(['used_at' => now()])->save();

            throw ValidationException::withMessages([
                'otp' => 'Too many incorrect attempts. Please request a new verification code.',
            ]);
        }

        $expectedHash = $this->hashCode($normalizedEmail, $purpose, $cleanCode);
        if (! hash_equals($otp->code_hash, $expectedHash)) {
            $nextAttempts = $otp->attempts + 1;
            $updates = ['attempts' => $nextAttempts];
            if ($nextAttempts >= self::MAX_ATTEMPTS) {
                $updates['used_at'] = now();
            }
            $otp->forceFill($updates)->save();

            $remaining = self::MAX_ATTEMPTS - $nextAttempts;
            $message = $remaining > 0
                ? "Invalid verification code. {$remaining} attempt".($remaining === 1 ? '' : 's').' remaining.'
                : 'Too many incorrect attempts. Please request a new verification code.';

            throw ValidationException::withMessages([
                'otp' => $message,
            ]);
        }

        $verificationToken = Str::random(64);
        $otp->forceFill([
            'verified_at' => now(),
            'verification_token_hash' => hash('sha256', $verificationToken),
            'expires_at' => now()->addMinutes(self::VERIFIED_TOKEN_TTL_MINUTES),
        ])->save();

        return [
            'verification_token' => $verificationToken,
            'expires_in' => self::VERIFIED_TOKEN_TTL_MINUTES * 60,
            'otp' => $otp,
        ];
    }

    /**
     * Validate a verification token without consuming it yet.
     *
     * @param  array<string, mixed>  $requiredPayload
     */
    public function assertValidVerificationToken(
        string $token,
        string $purpose,
        ?User $user = null,
        ?string $email = null,
        array $requiredPayload = [],
    ): OtpCode {
        $cleanToken = trim($token);
        if ($cleanToken === '') {
            throw ValidationException::withMessages([
                'otp_verification_token' => 'Please verify the OTP sent to your email before saving changes.',
            ]);
        }

        $tokenHash = hash('sha256', $cleanToken);
        $otp = OtpCode::query()
            ->where('verification_token_hash', $tokenHash)
            ->where('purpose', $purpose)
            ->when($user !== null, fn ($query) => $query->where('user_id', $user->id))
            ->when($email !== null, fn ($query) => $query->where('email', $this->normalizeEmail($email)))
            ->whereNotNull('verified_at')
            ->whereNull('used_at')
            ->first();

        if (! $otp || $otp->expires_at->isPast()) {
            throw ValidationException::withMessages([
                'otp_verification_token' => 'Your OTP verification has expired or is invalid. Please request a new code.',
            ]);
        }

        foreach ($requiredPayload as $key => $expectedValue) {
            if (($otp->payload[$key] ?? null) !== $expectedValue) {
                throw ValidationException::withMessages([
                    'otp_verification_token' => 'Your OTP verification does not match the requested change. Please request a new code.',
                ]);
            }
        }

        return $otp;
    }

    /**
     * Atomically consume a previously verified token (call inside DB::transaction).
     *
     * @param  array<string, mixed>  $requiredPayload
     */
    public function consumeVerificationToken(
        string $token,
        string $purpose,
        ?User $user = null,
        ?string $email = null,
        array $requiredPayload = [],
    ): OtpCode {
        $otp = $this->assertValidVerificationToken($token, $purpose, $user, $email, $requiredPayload);

        $affected = OtpCode::query()
            ->whereKey($otp->id)
            ->whereNull('used_at')
            ->update(['used_at' => now()]);

        if ($affected !== 1) {
            throw ValidationException::withMessages([
                'otp_verification_token' => 'This verification code has already been used. Please request a new code.',
            ]);
        }

        return $otp->refresh();
    }

    public function normalizeEmail(string $email): string
    {
        return Str::lower(trim($email));
    }

    public function maskEmail(string $email): string
    {
        $normalized = $this->normalizeEmail($email);
        $parts = explode('@', $normalized, 2);
        if (count($parts) !== 2) {
            return $normalized;
        }

        [$local, $domain] = $parts;
        $visible = mb_substr($local, 0, min(2, mb_strlen($local)));
        $stars = str_repeat('*', max(2, mb_strlen($local) - mb_strlen($visible)));

        return $visible.$stars.'@'.$domain;
    }

    private function generateCode(): string
    {
        return str_pad((string) random_int(0, (10 ** self::OTP_LENGTH) - 1), self::OTP_LENGTH, '0', STR_PAD_LEFT);
    }

    private function hashCode(string $normalizedEmail, string $purpose, string $plainCode): string
    {
        $key = (string) config('app.key');

        return hash_hmac('sha256', "{$normalizedEmail}|{$purpose}|{$plainCode}", $key);
    }
}
