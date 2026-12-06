<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Services\WorkspaceSyncService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class WorkspaceSyncController extends Controller
{
    public function __construct(
        private readonly WorkspaceSyncService $sync,
    ) {}

    public function focusSummary(Request $request): JsonResponse
    {
        return response()->json($this->sync->summary($request->user()));
    }

    public function storeFocusSession(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'task_id' => ['nullable', 'integer'],
            'mode' => ['required', 'string', 'in:work,flow,short_break,long_break'],
            'duration_seconds' => ['required', 'integer', 'min:1', 'max:86400'],
            'completed_at' => ['nullable', 'date'],
            'notes' => ['nullable', 'array', 'max:20'],
            'notes.*' => ['string', 'max:255'],
            'source' => ['nullable', 'string', 'in:web,mobile'],
            'client_session_id' => ['nullable', 'string', 'max:100'],
        ]);

        if (! isset($validated['source'])) {
            $validated['source'] = $request->is('api/mobile/*') ? 'mobile' : 'web';
        }

        $session = $this->sync->recordFocusSession($request->user(), $validated);

        return response()->json([
            'success' => true,
            'session' => [
                'id' => $session->id,
                'task_id' => $session->task_id,
                'mode' => $session->mode,
                'duration_seconds' => $session->duration_seconds,
                'source' => $session->source,
                'client_session_id' => $session->client_session_id,
                'completed_at' => $session->completed_at?->toIso8601String(),
            ],
            'summary' => $this->sync->summary($request->user()),
        ], 201);
    }

    public function syncStreak(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'active_dates' => ['nullable', 'array', 'max:3650'],
            'active_dates.*' => ['string', 'date_format:Y-m-d'],
            'record_today' => ['nullable', 'boolean'],
            'source' => ['nullable', 'string', 'in:web,mobile'],
        ]);

        $user = $request->user();
        $source = $validated['source'] ?? ($request->is('api/mobile/*') ? 'mobile_sync' : 'web_sync');

        if (! empty($validated['active_dates'])) {
            $this->sync->mergeActivityDates($user, $validated['active_dates'], $source);
        }

        if (! empty($validated['record_today'])) {
            $this->sync->recordActivityDay($user, now()->toDateString(), $source);
        }

        return response()->json($this->sync->summary($user));
    }

    public function preferences(Request $request): JsonResponse
    {
        return response()->json([
            'preferences' => $this->sync->preferencesPayload($request->user()),
        ]);
    }

    public function updatePreferences(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'language' => ['sometimes', 'string', 'in:en,km'],
            'theme' => ['sometimes', 'string', 'in:system,light,dark'],
            'daily_focus_target' => ['sometimes', 'integer', 'min:1', 'max:24'],
        ]);

        $preferences = $this->sync->updatePreferences($request->user(), $validated);

        return response()->json([
            'success' => true,
            'preferences' => $preferences,
            'summary' => $this->sync->summary($request->user()),
        ]);
    }
}
