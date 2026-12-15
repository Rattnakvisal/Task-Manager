<?php

namespace App\Services;

use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Str;
use Illuminate\Validation\Rules\Password;
use Illuminate\Validation\ValidationException;

class AccountSecurityService
{
    public function __construct(
        private readonly OtpService $otpService,
    ) {}

    /**
     * Send a password-reset OTP without leaking whether the email is registered.
     *
     * @return array{message: string, masked_email: string, expires_in: int, cooldown: int}
     */
    public function sendPasswordResetOtp(string $email, ?string $ipAddress = null): array
    {
        $normalizedEmail = $this->otpService->normalizeEmail($email);
        $user = User::where('email', $normalizedEmail)->first();

        if ($user) {
            $result = $this->otpService->sendOtp(
                email: $user->email,
                purpose: OtpService::PURPOSE_PASSWORD_RESET,
                user: $user,
                ipAddress: $ipAddress,
            );

            return [
                'message' => 'If an account exists for that email, we sent a 6-digit verification code.',
                'masked_email' => $result['masked_email'],
                'expires_in' => $result['expires_in'],
                'cooldown' => $result['cooldown'],
            ];
        }

        return [
            'message' => 'If an account exists for that email, we sent a 6-digit verification code.',
            'masked_email' => $this->otpService->maskEmail($normalizedEmail),
            'expires_in' => OtpService::OTP_TTL_MINUTES * 60,
            'cooldown' => OtpService::RESEND_COOLDOWN_SECONDS,
        ];
    }

    /**
     * Verify a password-reset OTP for an email address.
     *
     * @return array{message: string, verification_token: string, expires_in: int}
     */
    public function verifyPasswordResetOtp(string $email, string $otp): array
    {
        $normalizedEmail = $this->otpService->normalizeEmail($email);
        $user = User::where('email', $normalizedEmail)->first();

        if (! $user) {
            throw ValidationException::withMessages([
                'otp' => 'Invalid or expired verification code.',
            ]);
        }

        $verified = $this->otpService->verifyOtp(
            email: $user->email,
            purpose: OtpService::PURPOSE_PASSWORD_RESET,
            code: $otp,
            user: $user,
        );

        return [
            'message' => 'Verification code confirmed. You can now set a new password.',
            'verification_token' => $verified['verification_token'],
            'expires_in' => $verified['expires_in'],
        ];
    }

    /**
     * Complete a password reset after verifying the OTP token.
     */
    public function resetPasswordWithToken(string $email, string $token, string $newPassword): User
    {
        $normalizedEmail = $this->otpService->normalizeEmail($email);
        $user = User::where('email', $normalizedEmail)->first();

        if (! $user) {
            throw ValidationException::withMessages([
                'otp_verification_token' => 'Your verification has expired or is invalid. Please request a new code.',
            ]);
        }

        return DB::transaction(function () use ($user, $token, $newPassword) {
            $this->otpService->consumeVerificationToken(
                token: $token,
                purpose: OtpService::PURPOSE_PASSWORD_RESET,
                user: $user,
                email: $user->email,
            );

            $user->forceFill([
                'password' => $newPassword,
            ])->setRememberToken(Str::random(60));
            $user->save();

            // Invalidate existing mobile API tokens on password reset.
            $user->tokens()->delete();

            return $user->fresh();
        });
    }

    /**
     * Send an OTP for an authenticated account information change.
     *
     * @return array{message: string, masked_email: string, expires_in: int, cooldown: int}
     */
    public function sendAccountOtp(
        User $user,
        string $purpose,
        ?string $newEmail = null,
        ?string $currentPassword = null,
        ?string $ipAddress = null,
    ): array {
        if ($purpose === OtpService::PURPOSE_EMAIL_CHANGE) {
            $this->assertCurrentPassword($user, (string) $currentPassword);
            $normalizedNewEmail = $this->assertValidNewEmail($user, (string) $newEmail);

            $result = $this->otpService->sendOtp(
                email: $normalizedNewEmail,
                purpose: OtpService::PURPOSE_EMAIL_CHANGE,
                user: $user,
                payload: ['new_email' => $normalizedNewEmail],
                ipAddress: $ipAddress,
            );

            return [
                'message' => 'A 6-digit verification code was sent to your new email address.',
                ...collect($result)->only(['masked_email', 'expires_in', 'cooldown'])->all(),
            ];
        }

        if ($purpose === OtpService::PURPOSE_PASSWORD_CHANGE) {
            $this->assertCurrentPassword($user, (string) $currentPassword);
        }

        $result = $this->otpService->sendOtp(
            email: $user->email,
            purpose: $purpose,
            user: $user,
            ipAddress: $ipAddress,
        );

        return [
            'message' => 'A 6-digit verification code was sent to your email address.',
            ...collect($result)->only(['masked_email', 'expires_in', 'cooldown'])->all(),
        ];
    }

    /**
     * Verify an OTP for an authenticated account information change.
     *
     * @return array{message: string, verification_token: string, expires_in: int}
     */
    public function verifyAccountOtp(
        User $user,
        string $purpose,
        string $otp,
        ?string $newEmail = null,
    ): array {
        $targetEmail = $purpose === OtpService::PURPOSE_EMAIL_CHANGE
            ? $this->otpService->normalizeEmail((string) $newEmail)
            : $user->email;

        if ($targetEmail === '') {
            throw ValidationException::withMessages([
                'new_email' => 'Enter the new email address before verifying the code.',
            ]);
        }

        $verified = $this->otpService->verifyOtp(
            email: $targetEmail,
            purpose: $purpose,
            code: $otp,
            user: $user,
        );

        return [
            'message' => 'Verification code confirmed.',
            'verification_token' => $verified['verification_token'],
            'expires_in' => $verified['expires_in'],
        ];
    }

    /**
     * Update the user's sign-in email after verifying current password and OTP.
     */
    public function updateEmailWithOtp(
        User $user,
        string $newEmail,
        string $currentPassword,
        string $verificationToken,
    ): User {
        $this->assertCurrentPassword($user, $currentPassword);
        $normalizedNewEmail = $this->assertValidNewEmail($user, $newEmail);

        return DB::transaction(function () use ($user, $normalizedNewEmail, $verificationToken) {
            $this->otpService->consumeVerificationToken(
                token: $verificationToken,
                purpose: OtpService::PURPOSE_EMAIL_CHANGE,
                user: $user,
                email: $normalizedNewEmail,
                requiredPayload: ['new_email' => $normalizedNewEmail],
            );

            $user->forceFill([
                'email' => $normalizedNewEmail,
                'email_verified_at' => now(),
            ])->save();

            return $user->fresh(['profile', 'aiPreference']);
        });
    }

    /**
     * Update the user's password after verifying current password and OTP.
     */
    public function updatePasswordWithOtp(
        User $user,
        string $currentPassword,
        string $newPassword,
        string $verificationToken,
        ?int $keepTokenId = null,
    ): User {
        $this->assertCurrentPassword($user, $currentPassword);

        return DB::transaction(function () use ($user, $newPassword, $verificationToken, $keepTokenId) {
            $this->otpService->consumeVerificationToken(
                token: $verificationToken,
                purpose: OtpService::PURPOSE_PASSWORD_CHANGE,
                user: $user,
                email: $user->email,
            );

            $user->forceFill([
                'password' => $newPassword,
            ])->setRememberToken(Str::random(60));
            $user->save();

            $user->tokens()
                ->when($keepTokenId !== null, fn ($query) => $query->where('id', '!=', $keepTokenId))
                ->delete();

            return $user->fresh(['profile', 'aiPreference']);
        });
    }

    /**
     * @return array<int, mixed>
     */
    public static function strongPasswordRules(): array
    {
        return ['required', 'string', 'confirmed', Password::min(8)->letters()->mixedCase()->numbers()->symbols()];
    }

    private function assertCurrentPassword(User $user, string $currentPassword): void
    {
        if ($currentPassword === '' || ! Hash::check($currentPassword, $user->password)) {
            throw ValidationException::withMessages([
                'current_password' => 'Your current password is incorrect.',
            ]);
        }
    }

    private function assertValidNewEmail(User $user, string $newEmail): string
    {
        $normalized = $this->otpService->normalizeEmail($newEmail);
        if ($normalized === $this->otpService->normalizeEmail($user->email)) {
            throw ValidationException::withMessages([
                'new_email' => 'The new email address must be different from your current email.',
            ]);
        }

        if (User::where('email', $normalized)->where('id', '!=', $user->id)->exists()) {
            throw ValidationException::withMessages([
                'new_email' => 'This email address is already in use by another account.',
            ]);
        }

        return $normalized;
    }
}
