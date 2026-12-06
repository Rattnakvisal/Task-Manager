<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Services\WorkspaceOnboardingService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use InvalidArgumentException;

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
