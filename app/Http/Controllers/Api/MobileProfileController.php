<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Services\WorkspaceOnboardingService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class MobileProfileController extends Controller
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

    public function update(Request $request): JsonResponse
    {
        $validated = $request->validate($this->onboarding->mobileProfileUpdateRules());
        $user = $this->onboarding->updateMobileProfile($request->user(), $validated);

        return response()->json([
            'user' => $this->onboarding->serializeMobileUser($user),
        ]);
    }
}
