<?php

namespace App\Http\Controllers\Auth;

use App\Exceptions\OtpCooldownException;
use App\Exceptions\OtpDeliveryException;
use App\Http\Controllers\Controller;
use App\Services\AccountSecurityService;
use App\Services\OtpService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Str;
use Illuminate\View\View;

class PasswordResetOtpController extends Controller
{
    public function __construct(
        private readonly AccountSecurityService $security,
    ) {}

    public function create(Request $request): View
    {
        $step = (string) session('password_reset_step', $request->query('step', 'email'));
        if (! in_array($step, ['email', 'verify', 'reset'], true)) {
            $step = 'email';
        }

        $email = (string) (session('password_reset_email') ?: old('email', ''));
        $token = (string) session('password_reset_token', '');
        if ($step === 'reset' && ($email === '' || $token === '')) {
            $step = 'email';
        }
        if ($step === 'verify' && $email === '') {
            $step = 'email';
        }

        return view('auth.forgot-password', [
            'step' => $step,
            'email' => $email,
            'maskedEmail' => $email !== '' ? app(OtpService::class)->maskEmail($email) : '',
            'verificationToken' => $token,
            'cooldown' => (int) session('password_reset_cooldown', 0),
        ]);
    }

    public function sendOtp(Request $request): JsonResponse|RedirectResponse
    {
        $this->normalizeEmail($request);
        $validated = $request->validate([
            'email' => ['required', 'string', 'email:rfc', 'max:255'],
        ]);

        try {
            $result = $this->security->sendPasswordResetOtp($validated['email'], $request->ip());
        } catch (OtpCooldownException $exception) {
            if ($request->expectsJson()) {
                return response()->json([
                    'message' => $exception->getMessage(),
                    'retry_after' => $exception->retryAfterSeconds,
                    'errors' => ['otp' => [$exception->getMessage()]],
                ], 429);
            }

            return redirect()->route('password.request', ['step' => 'verify'])
                ->with([
                    'password_reset_step' => 'verify',
                    'password_reset_email' => $validated['email'],
                ])
                ->withErrors(['otp' => $exception->getMessage()]);
        } catch (OtpDeliveryException $exception) {
            if ($request->expectsJson()) {
                return response()->json([
                    'message' => $exception->getMessage(),
                    'errors' => ['email' => [$exception->getMessage()]],
                ], 503);
            }

            return back()->withInput()->withErrors(['email' => $exception->getMessage()]);
        }

        if ($request->expectsJson()) {
            return response()->json($result);
        }

        return redirect()->route('password.request', ['step' => 'verify'])->with([
            'password_reset_step' => 'verify',
            'password_reset_email' => $validated['email'],
            'password_reset_cooldown' => $result['cooldown'],
            'otp_notice' => $result['message'],
        ]);
    }

    public function verifyOtp(Request $request): JsonResponse|RedirectResponse
    {
        $this->normalizeEmail($request);
        $validated = $request->validate([
            'email' => ['required', 'string', 'email:rfc', 'max:255'],
            'otp' => ['required', 'string', 'digits:6'],
        ]);

        $result = $this->security->verifyPasswordResetOtp($validated['email'], $validated['otp']);

        if ($request->expectsJson()) {
            return response()->json($result);
        }

        return redirect()->route('password.request', ['step' => 'reset'])->with([
            'password_reset_step' => 'reset',
            'password_reset_email' => $validated['email'],
            'password_reset_token' => $result['verification_token'],
            'otp_notice' => $result['message'],
        ]);
    }

    public function resetPassword(Request $request): JsonResponse|RedirectResponse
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

        if ($request->expectsJson()) {
            return response()->json([
                'message' => 'Your password has been reset. You can now sign in.',
                'redirect' => route('login'),
            ]);
        }

        $request->session()->forget(['password_reset_step', 'password_reset_email', 'password_reset_token']);

        return redirect()->route('login')
            ->with('success', 'Your password has been reset. You can now sign in.');
    }

    private function normalizeEmail(Request $request): void
    {
        $email = $request->input('email');
        if (is_string($email)) {
            $request->merge(['email' => Str::lower(trim($email))]);
        }
    }
}
