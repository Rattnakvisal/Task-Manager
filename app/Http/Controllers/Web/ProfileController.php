<?php

namespace App\Http\Controllers\Web;

use App\Http\Controllers\Controller;
use App\Services\WorkspaceOnboardingService;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Validator;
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

    public function update(Request $request, WorkspaceOnboardingService $onboarding): RedirectResponse
    {
        $sections = ['personal', 'work', 'study', 'other'];
        $requestedSection = $request->string('section')->toString();
        $section = in_array($requestedSection, $sections, true) ? $requestedSection : 'personal';

        if ($section !== 'personal' && ! in_array($section, $onboarding->selectedSections($request->user()->profile), true)) {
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
            ...$sectionRules,
        ]);

        if ($validator->fails()) {
            return redirect()->to(route('profile.edit').'#'.$section)
                ->withErrors($validator)
                ->withInput();
        }

        $validated = $validator->validated();
        unset($validated['section']);

        $profileData = collect($validated)->except(['name', 'skills', 'interests'])->all();
        if ($section === 'other') {
            $profileData['skills'] = $onboarding->parseList($validated['skills'] ?? null);
            $profileData['interests'] = $onboarding->parseList($validated['interests'] ?? null);
        }

        DB::transaction(function () use ($request, $section, $validated, $profileData) {
            if ($section === 'personal') {
                $request->user()->update(['name' => $validated['name']]);
            }

            $request->user()->profile()->updateOrCreate(
                ['user_id' => $request->user()->id],
                $profileData,
            );
        });

        return redirect()->to(route('profile.edit').'#'.$section)
            ->with('success', ucfirst($section).' information has been updated.');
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
