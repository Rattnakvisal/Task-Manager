<?php

namespace App\Http\Controllers\Web;

use App\Exceptions\OtpCooldownException;
use App\Exceptions\OtpDeliveryException;
use App\Http\Controllers\Controller;
use App\Services\AccountSecurityService;
use App\Services\OtpService;
use App\Services\WorkspaceOnboardingService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Validator;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;
use Illuminate\View\View;
use InvalidArgumentException;

class ProfileController extends Controller
{
    public function edit(Request $request, WorkspaceOnboardingService $onboarding): View
    {
        $user = $request->user();
        $profile = $user->profile()->firstOrNew();
        $taskStats = $user->tasks()
            ->selectRaw('COUNT(*) AS total_tasks')
            ->selectRaw("COALESCE(SUM(CASE WHEN status = 'completed' THEN 1 ELSE 0 END), 0) AS completed_tasks")
            ->first();
        $selectedSections = $onboarding->selectedSections($profile);

        return view('profile.edit', [
            'user' => $user,
            'profile' => $profile,
            'totalTasks' => (int) $taskStats->total_tasks,
            'completedTasks' => (int) $taskStats->completed_tasks,
            'profileCompletion' => $onboarding->profileCompletion($user, $profile),
            'selectedSections' => $selectedSections,
        ]);
    }

    public function sendOtp(Request $request, AccountSecurityService $security): JsonResponse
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
            $result = $security->sendAccountOtp(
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

    public function verifyOtp(Request $request, AccountSecurityService $security): JsonResponse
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

        return response()->json($security->verifyAccountOtp(
            user: $request->user(),
            purpose: $validated['purpose'],
            otp: $validated['otp'],
            newEmail: $validated['new_email'] ?? null,
        ));
    }

    public function update(
        Request $request,
        WorkspaceOnboardingService $onboarding,
        OtpService $otpService,
    ): RedirectResponse|JsonResponse {
        $sections = ['personal', 'work', 'study', 'other'];
        $requestedSection = $request->string('section')->toString();
        $section = in_array($requestedSection, $sections, true) ? $requestedSection : 'personal';

        if ($section !== 'personal' && ! in_array($section, $onboarding->selectedSections($request->user()->profile), true)) {
            if ($request->expectsJson()) {
                return response()->json([
                    'message' => 'Select and save this profile area before adding its information.',
                    'errors' => ['profile_sections' => ['Select and save this profile area before adding its information.']],
                ], 422);
            }

            return redirect()->to(route('profile.edit').'#personal')
                ->withErrors(['profile_sections' => 'Select and save this profile area before adding its information.']);
        }

        $sectionRules = match ($section) {
            'work' => [
                'work_status' => 'nullable|string|in:not_working,employed,self_employed,freelancer,looking_for_work',
                'job_title' => 'nullable|string|max:120',
                'company' => 'nullable|string|max:120',
                'industry' => 'nullable|string|max:120',
            ],
            'study' => [
                'study_status' => 'nullable|string|in:not_studying,student,self_learning,graduated',
                'education_level' => 'nullable|string|in:high_school,associate,bachelor,master,doctorate,professional,other',
                'institution' => 'nullable|string|max:160',
                'field_of_study' => 'nullable|string|max:160',
            ],
            'other' => [
                'skills' => 'nullable|string|max:1000',
                'interests' => 'nullable|string|max:1000',
                'website' => 'nullable|url:http,https|max:255',
            ],
            default => [
                'name' => 'required|string|max:100',
                'headline' => 'nullable|string|max:160',
                'bio' => 'nullable|string|max:1500',
                'city' => 'nullable|string|max:100',
                'country' => 'nullable|string|max:100',
                'profile_sections' => 'required|array|min:1|max:3',
                'profile_sections.*' => 'required|string|distinct|in:work,study,other',
            ],
        };

        $validator = Validator::make($request->all(), [
            'section' => 'required|string|in:personal,work,study,other',
            'otp_verification_token' => 'required|string',
            ...$sectionRules,
        ], [
            'otp_verification_token.required' => 'Please verify the OTP sent to your email before saving changes.',
        ]);

        if ($validator->fails()) {
            if ($request->expectsJson()) {
                return response()->json([
                    'message' => $validator->errors()->first(),
                    'errors' => $validator->errors()->toArray(),
                ], 422);
            }

            return redirect()->to(route('profile.edit').'#'.$section)
                ->withErrors($validator)
                ->withInput();
        }

        $validated = $validator->validated();
        $otpToken = (string) $validated['otp_verification_token'];
        unset($validated['section'], $validated['otp_verification_token']);

        $user = $request->user();
        $otpService->assertValidVerificationToken(
            token: $otpToken,
            purpose: OtpService::PURPOSE_PROFILE_UPDATE,
            user: $user,
            email: $user->email,
        );

        $profileData = collect($validated)->except(['name', 'skills', 'interests'])->all();
        if ($section === 'other') {
            $profileData['skills'] = $onboarding->parseList($validated['skills'] ?? null);
            $profileData['interests'] = $onboarding->parseList($validated['interests'] ?? null);
        }

        DB::transaction(function () use ($user, $section, $validated, $profileData, $otpService, $otpToken) {
            $otpService->consumeVerificationToken(
                token: $otpToken,
                purpose: OtpService::PURPOSE_PROFILE_UPDATE,
                user: $user,
                email: $user->email,
            );

            if ($section === 'personal') {
                $user->update(['name' => $validated['name']]);
            }

            $user->profile()->updateOrCreate(
                ['user_id' => $user->id],
                $profileData,
            );
        });

        $message = ucfirst($section).' information has been updated.';
        if ($request->expectsJson()) {
            return response()->json([
                'message' => $message,
                'redirect' => route('profile.edit').'#'.$section,
            ]);
        }

        return redirect()->to(route('profile.edit').'#'.$section)
            ->with('success', $message);
    }

    public function updateEmail(Request $request, AccountSecurityService $security): RedirectResponse|JsonResponse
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

        $user = $security->updateEmailWithOtp(
            user: $request->user(),
            newEmail: $validated['new_email'],
            currentPassword: $validated['current_password'],
            verificationToken: $validated['otp_verification_token'],
        );

        $message = 'Your sign-in email has been updated.';
        if ($request->expectsJson()) {
            return response()->json([
                'message' => $message,
                'email' => $user->email,
            ]);
        }

        return redirect()->to(route('profile.edit').'#security')
            ->with('success', $message);
    }

    public function updatePassword(Request $request, AccountSecurityService $security): RedirectResponse|JsonResponse
    {
        $validated = $request->validate([
            'current_password' => ['required', 'string'],
            'password' => AccountSecurityService::strongPasswordRules(),
            'otp_verification_token' => ['required', 'string'],
        ]);

        $security->updatePasswordWithOtp(
            user: $request->user(),
            currentPassword: $validated['current_password'],
            newPassword: $validated['password'],
            verificationToken: $validated['otp_verification_token'],
        );

        $request->session()->regenerate();

        $message = 'Your password has been updated.';
        if ($request->expectsJson()) {
            return response()->json([
                'message' => $message,
            ]);
        }

        return redirect()->to(route('profile.edit').'#security')
            ->with('success', $message);
    }

    public function updateAvatar(Request $request, WorkspaceOnboardingService $onboarding): RedirectResponse
    {
        $validator = Validator::make($request->all(), [
            'avatar' => 'nullable|file|mimes:jpg,jpeg,png,webp,gif|max:4096',
            'avatar_data' => 'nullable|string|max:5500000',
        ]);

        $validator->after(function ($validator) use ($request) {
            if (! $request->hasFile('avatar') && ! filled($request->input('avatar_data'))) {
                $validator->errors()->add('avatar', 'Please select a profile photo to upload.');
            }
        });

        if ($validator->fails()) {
            return redirect()->route('profile.edit')
                ->withErrors($validator);
        }

        try {
            $input = $request->hasFile('avatar')
                ? $request->file('avatar')
                : $request->string('avatar_data')->toString();
            $onboarding->storeAvatar($request->user(), $input);
        } catch (InvalidArgumentException $e) {
            return redirect()->route('profile.edit')
                ->withErrors(['avatar' => $e->getMessage()]);
        }

        return redirect()->route('profile.edit')
            ->with('success', 'Profile photo updated.');
    }

    public function destroyAvatar(Request $request, WorkspaceOnboardingService $onboarding): RedirectResponse
    {
        $onboarding->removeAvatar($request->user());

        return redirect()->route('profile.edit')
            ->with('success', 'Profile photo removed.');
    }
}
