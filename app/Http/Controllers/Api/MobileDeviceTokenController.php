<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\DeviceToken;
use App\Services\FcmNotificationService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class MobileDeviceTokenController extends Controller
{
    public function store(Request $request, FcmNotificationService $fcm): JsonResponse
    {
        $validated = $request->validate([
            'token' => ['required', 'string', 'max:512'],
            'platform' => ['nullable', 'string', 'in:android,ios,web'],
            'device_name' => ['nullable', 'string', 'max:120'],
        ]);

        $device = DeviceToken::updateOrCreate(
            ['token' => trim($validated['token'])],
            [
                'user_id' => $request->user()->id,
                'platform' => $validated['platform'] ?? 'android',
                'device_name' => $validated['device_name'] ?? 'Work-Mind Android',
                'last_seen_at' => now(),
            ],
        );

        return response()->json([
            'success' => true,
            'device_id' => $device->id,
            'fcm_configured' => $fcm->isConfigured(),
        ]);
    }

    public function destroy(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'token' => ['required', 'string', 'max:512'],
        ]);

        $request->user()->deviceTokens()
            ->where('token', trim($validated['token']))
            ->delete();

        return response()->json([
            'success' => true,
        ]);
    }
}
