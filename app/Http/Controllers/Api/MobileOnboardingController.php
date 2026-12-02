<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Services\WorkspaceOnboardingService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class MobileOnboardingController extends Controller
{
    public function __construct(
        private readonly WorkspaceOnboardingService $onboarding,
    ) {}

    public function show(Request $request): JsonResponse
    {
        return response()->json([
            'user' => $this->onboarding->serializeMobileUser($request->user()),
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate($this->onboarding->onboardingRules(allowListArrays: true));
        $user = $this->onboarding->completeOnboarding($request->user(), $validated);

        return response()->json([
            'message' => 'Welcome to WorkMind! Your profile and Nova personalization are ready.',
            'user' => $this->onboarding->serializeMobileUser($user),
        ]);
    }
}
