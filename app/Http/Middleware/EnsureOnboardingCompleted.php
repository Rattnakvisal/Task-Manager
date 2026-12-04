<?php

namespace App\Http\Middleware;

use App\Models\UserProfile;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class EnsureOnboardingCompleted
{
    /**
     * Redirect newly registered users who have not finished onboarding back to /onboarding.
     */
    public function handle(Request $request, Closure $next): Response
    {
        $user = $request->user();
        if (! $user) {
            return $next($request);
        }

        // Query without mutating the user's cached Eloquent relations on subsequent controller calls.
        $profile = $user->profile()->first();

        if ($this->requiresOnboarding($profile)) {
            if ($request->routeIs('onboarding.*', 'logout')) {
                return $next($request);
            }

            if ($request->expectsJson()) {
                return response()->json([
                    'message' => 'Please complete your workspace onboarding first.',
                    'redirect' => route('onboarding.show'),
                ], 403);
            }

            return redirect()->route('onboarding.show');
        }

        return $next($request);
    }

    private function requiresOnboarding(?UserProfile $profile): bool
    {
        if (! $profile || $profile->onboarding_completed_at !== null) {
            return false;
        }

        return empty($profile->profile_sections)
            && blank($profile->headline)
            && blank($profile->bio)
            && blank($profile->work_status)
            && blank($profile->study_status);
    }
}
