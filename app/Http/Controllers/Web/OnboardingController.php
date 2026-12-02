<?php

namespace App\Http\Controllers\Web;

use App\Http\Controllers\Controller;
use App\Services\WorkspaceOnboardingService;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\View\View;

class OnboardingController extends Controller
{
    public function show(Request $request): View|RedirectResponse
    {
        $profile = $request->user()->profile()->first();

        if (! $profile || $profile->onboarding_completed_at) {
            return redirect()->intended(route('dashboard'));
        }

        return view('onboarding.show', [
            'user' => $request->user(),
            'profile' => $profile,
            'preferences' => $request->user()->aiPreference()->first(),
        ]);
    }

    public function store(Request $request, WorkspaceOnboardingService $onboarding): RedirectResponse
    {
        $profile = $request->user()->profile()->first();
        if (! $profile || $profile->onboarding_completed_at) {
            return redirect()->intended(route('dashboard'));
        }

        $validated = $request->validate($onboarding->onboardingRules());
        $onboarding->completeOnboarding($request->user(), $validated);

        return redirect()->intended(route('dashboard'))
            ->with('success', 'Welcome to WorkMind! Your profile and Nova personalization are ready.');
    }
}
