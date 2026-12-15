<?php

namespace App\Http\Controllers\Api;

use App\Exceptions\OtpCooldownException;
use App\Exceptions\OtpDeliveryException;
use App\Http\Controllers\Controller;
use App\Services\AccountSecurityService;
use App\Services\OtpService;
use App\Services\WorkspaceOnboardingService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;
use InvalidArgumentException;
use Laravel\Sanctum\PersonalAccessToken;

class MobileProfileController extends Controller
{
    public function __construct(
        private readonly WorkspaceOnboardingService $onboarding,
        private readonly AccountSecurityService $security,
        private readonly OtpService $otpService,
    ) {}

    public function show(Request $request): JsonResponse
    {
        return response()->json([
            'user' => $this->onboarding->serializeMobileUser($request->user()),
        ]);
    }

    public function sendOtp(Request $request): JsonResponse
    {
        $newEmail = $request->input('new_email');
        if (is_string($newEmail)) {
            $request->merge(['new_email' => Str::lower(trim($newEmail))]);
        }

        $validated = $request->validate([
            'purpose' => ['required', 'string', Rule::in(OtpService::ALLOWED_PROFILE_PURPOSES)],
            'new_email' => ['required_if:purpose,'.OtpService::PURPOSE_EMAIL_CHANGE, 'nullable', 'string', 'email:rfc', 'max:255'],
            'current_password' => ['required_if:purpose,'.OtpService::PURPOSE_EMAIL_CHANGE.','.OtpService::PURPOSE_PASSWORD_CHANGE, 'nullable', 'string'],
        ]);

        try {
            $result = $this->security->sendAccountOtp(
                user: $request->user(),
                purpose: $validated['purpose'],
                newEmail: $validated['new_email'] ?? null,
                currentPassword: $validated['current_password'] ?? null,
                ipAddress: $request->ip(),
            );
        } catch (OtpCooldownException $exception) {
            return response()->json([
                'message' => $exception->getMessage(),
                'retry_after' => $exception->retryAfterSeconds,
                'errors' => ['otp' => [$exception->getMessage()]],
            ], 429);
        } catch (OtpDeliveryException $exception) {
            return response()->json([
                'message' => $exception->getMessage(),
                'errors' => ['otp' => [$exception->getMessage()]],
            ], 503);
        }

        return response()->json($result);
    }

    public function verifyOtp(Request $request): JsonResponse
    {
        $newEmail = $request->input('new_email');
        if (is_string($newEmail)) {
            $request->merge(['new_email' => Str::lower(trim($newEmail))]);
        }

        $validated = $request->validate([
            'purpose' => ['required', 'string', Rule::in(OtpService::ALLOWED_PROFILE_PURPOSES)],
            'otp' => ['required', 'string', 'digits:6'],
            'new_email' => ['required_if:purpose,'.OtpService::PURPOSE_EMAIL_CHANGE, 'nullable', 'string', 'email:rfc', 'max:255'],
        ]);

        return response()->json($this->security->verifyAccountOtp(
            user: $request->user(),
            purpose: $validated['purpose'],
            otp: $validated['otp'],
            newEmail: $validated['new_email'] ?? null,
        ));
    }

    public function update(Request $request): JsonResponse
    {
        $validated = $request->validate([
            ...$this->onboarding->mobileProfileUpdateRules(),
            'otp_verification_token' => ['required', 'string'],
        ], [
            'otp_verification_token.required' => 'Please verify the OTP sent to your email before saving changes.',
        ]);

        $otpToken = (string) $validated['otp_verification_token'];
        unset($validated['otp_verification_token']);

        $user = $request->user();
        $this->otpService->assertValidVerificationToken(
            token: $otpToken,
            purpose: OtpService::PURPOSE_PROFILE_UPDATE,
            user: $user,
            email: $user->email,
        );

        $updatedUser = DB::transaction(function () use ($user, $validated, $otpToken) {
            $this->otpService->consumeVerificationToken(
                token: $otpToken,
                purpose: OtpService::PURPOSE_PROFILE_UPDATE,
                user: $user,
                email: $user->email,
            );

            return $this->onboarding->updateMobileProfile($user, $validated);
        });

        return response()->json([
            'user' => $this->onboarding->serializeMobileUser($updatedUser),
        ]);
    }

    public function updateEmail(Request $request): JsonResponse
    {
        $newEmail = $request->input('new_email');
        if (is_string($newEmail)) {
            $request->merge(['new_email' => Str::lower(trim($newEmail))]);
        }

        $validated = $request->validate([
            'new_email' => ['required', 'string', 'email:rfc', 'max:255'],
            'current_password' => ['required', 'string'],
            'otp_verification_token' => ['required', 'string'],
        ]);

        $user = $this->security->updateEmailWithOtp(
            user: $request->user(),
            newEmail: $validated['new_email'],
            currentPassword: $validated['current_password'],
            verificationToken: $validated['otp_verification_token'],
        );

        return response()->json([
            'message' => 'Your sign-in email has been updated.',
            'user' => $this->onboarding->serializeMobileUser($user),
        ]);
    }

    public function updatePassword(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'current_password' => ['required', 'string'],
            'password' => AccountSecurityService::strongPasswordRules(),
            'otp_verification_token' => ['required', 'string'],
        ]);

        $currentToken = $request->user()->currentAccessToken();
        $user = $this->security->updatePasswordWithOtp(
            user: $request->user(),
            currentPassword: $validated['current_password'],
            newPassword: $validated['password'],
            verificationToken: $validated['otp_verification_token'],
            keepTokenId: $currentToken instanceof PersonalAccessToken ? $currentToken->id : null,
        );

        return response()->json([
            'message' => 'Your password has been updated.',
            'user' => $this->onboarding->serializeMobileUser($user),
        ]);
    }

    public function uploadAvatar(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'avatar' => ['nullable', 'required_without:avatar_data', 'file', 'mimes:jpg,jpeg,png,webp,gif', 'max:4096'],
            'avatar_data' => ['nullable', 'required_without:avatar', 'string', 'max:5500000'],
        ]);

        try {
            $input = $request->hasFile('avatar')
                ? $request->file('avatar')
                : $validated['avatar_data'];
            $user = $this->onboarding->storeAvatar($request->user(), $input);
        } catch (InvalidArgumentException $e) {
            return response()->json([
                'message' => $e->getMessage(),
                'errors' => ['avatar' => [$e->getMessage()]],
            ], 422);
        }

        return response()->json([
            'message' => 'Profile photo updated.',
            'user' => $this->onboarding->serializeMobileUser($user),
        ]);
    }

    public function removeAvatar(Request $request): JsonResponse
    {
        $user = $this->onboarding->removeAvatar($request->user());

        return response()->json([
            'message' => 'Profile photo removed.',
            'user' => $this->onboarding->serializeMobileUser($user),
        ]);
    }
}
