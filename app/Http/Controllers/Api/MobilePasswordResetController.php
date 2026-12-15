<?php

namespace App\Http\Controllers\Api;

use App\Exceptions\OtpCooldownException;
use App\Exceptions\OtpDeliveryException;
use App\Http\Controllers\Controller;
use App\Services\AccountSecurityService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Str;

class MobilePasswordResetController extends Controller
{
    public function __construct(
        private readonly AccountSecurityService $security,
    ) {}

    public function sendOtp(Request $request): JsonResponse
    {
        $this->normalizeEmail($request);
        $validated = $request->validate([
            'email' => ['required', 'string', 'email:rfc', 'max:255'],
        ]);

        try {
            $result = $this->security->sendPasswordResetOtp($validated['email'], $request->ip());
        } catch (OtpCooldownException $exception) {
            return response()->json([
                'message' => $exception->getMessage(),
                'retry_after' => $exception->retryAfterSeconds,
                'errors' => ['otp' => [$exception->getMessage()]],
            ], 429);
        } catch (OtpDeliveryException $exception) {
            return response()->json([
                'message' => $exception->getMessage(),
                'errors' => ['email' => [$exception->getMessage()]],
            ], 503);
        }

        return response()->json($result);
    }

    public function verifyOtp(Request $request): JsonResponse
    {
        $this->normalizeEmail($request);
        $validated = $request->validate([
            'email' => ['required', 'string', 'email:rfc', 'max:255'],
            'otp' => ['required', 'string', 'digits:6'],
        ]);

        return response()->json(
            $this->security->verifyPasswordResetOtp($validated['email'], $validated['otp']),
        );
    }

    public function resetPassword(Request $request): JsonResponse
    {
        $this->normalizeEmail($request);
        $validated = $request->validate([
            'email' => ['required', 'string', 'email:rfc', 'max:255'],
            'otp_verification_token' => ['required', 'string'],
            'password' => AccountSecurityService::strongPasswordRules(),
        ]);

        $this->security->resetPasswordWithToken(
            email: $validated['email'],
            token: $validated['otp_verification_token'],
            newPassword: $validated['password'],
        );

        return response()->json([
            'message' => 'Your password has been reset. Please sign in with your new password.',
        ]);
    }

    private function normalizeEmail(Request $request): void
    {
        $email = $request->input('email');
        if (is_string($email)) {
            $request->merge(['email' => Str::lower(trim($email))]);
        }
    }
}
