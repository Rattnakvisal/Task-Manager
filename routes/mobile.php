<?php

use App\Http\Controllers\Api\MobileAuthController;
use App\Http\Controllers\Api\MobileDeviceTokenController;
use App\Http\Controllers\Api\MobileOnboardingController;
use App\Http\Controllers\Api\MobilePasswordResetController;
use App\Http\Controllers\Api\MobileProfileController;
use App\Http\Controllers\Api\TaskAlertController;
use App\Http\Controllers\Api\TaskApiController;
use App\Http\Controllers\Api\WorkspaceSyncController;
use App\Http\Controllers\Web\AiCopilotController;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;

Route::prefix('mobile')->group(function () {
    Route::get('/', fn (Request $request) => response()->json([
        'status' => 'ok',
        'app' => config('app.name'),
        'message' => 'Task Manager Mobile API is running.',
        'client_ip' => $request->ip(),
        'server_host' => $request->getHost(),
        'timestamp' => now()->toIso8601String(),
    ]));
    Route::get('/ping', fn (Request $request) => response()->json([
        'status' => 'ok',
        'revision' => config('app.revision'),
        'app' => config('app.name'),
        'client_ip' => $request->ip(),
        'timestamp' => now()->toIso8601String(),
    ]));

    Route::post('/login', [MobileAuthController::class, 'login'])->middleware('throttle:5,1');
    Route::post('/register', [MobileAuthController::class, 'register'])->middleware('throttle:5,1');
    Route::post('/forgot-password/send-otp', [MobilePasswordResetController::class, 'sendOtp'])->middleware('throttle:10,1,mob-pw-reset-send');
    Route::post('/forgot-password/verify-otp', [MobilePasswordResetController::class, 'verifyOtp'])->middleware('throttle:15,1,mob-pw-reset-verify');
    Route::post('/forgot-password/reset', [MobilePasswordResetController::class, 'resetPassword'])->middleware('throttle:10,1,mob-pw-reset-submit');

    Route::middleware(['auth:sanctum', 'throttle:120,1'])->group(function () {
        Route::get('/me', [MobileAuthController::class, 'me']);
        Route::get('/onboarding', [MobileOnboardingController::class, 'show']);
        Route::post('/onboarding', [MobileOnboardingController::class, 'store'])->middleware('throttle:30,1');
        Route::get('/profile', [MobileProfileController::class, 'show']);
        Route::post('/profile/otp/send', [MobileProfileController::class, 'sendOtp'])->middleware('throttle:10,1,mob-profile-otp-send');
        Route::post('/profile/otp/verify', [MobileProfileController::class, 'verifyOtp'])->middleware('throttle:15,1,mob-profile-otp-verify');
        Route::patch('/profile', [MobileProfileController::class, 'update'])->middleware('throttle:30,1,mob-profile-update');
        Route::patch('/profile/email', [MobileProfileController::class, 'updateEmail'])->middleware('throttle:10,1,mob-profile-email');
        Route::patch('/profile/password', [MobileProfileController::class, 'updatePassword'])->middleware('throttle:10,1,mob-profile-password');
        Route::post('/profile/avatar', [MobileProfileController::class, 'uploadAvatar'])->middleware('throttle:30,1');
        Route::delete('/profile/avatar', [MobileProfileController::class, 'removeAvatar'])->middleware('throttle:30,1');
        Route::post('/logout', [MobileAuthController::class, 'logout']);
        Route::get('/dashboard', [TaskApiController::class, 'dashboard']);
        Route::get('/calendar', [TaskApiController::class, 'calendar']);
        Route::get('/notifications', [TaskApiController::class, 'notifications']);
        Route::get('/alerts', [TaskAlertController::class, 'index']);
        Route::post('/alerts/test', [TaskAlertController::class, 'sendTest'])->middleware('throttle:20,1');
        Route::post('/alerts/sync-reminders', [TaskAlertController::class, 'syncReminders'])->middleware('throttle:20,1');
        Route::patch('/alerts/read-all', [TaskAlertController::class, 'markAllRead']);
        Route::patch('/alerts/{notification}/read', [TaskAlertController::class, 'markRead']);
        Route::patch('/reminders/{task}/read', [TaskAlertController::class, 'markReminderRead']);
        Route::post('/device-tokens', [MobileDeviceTokenController::class, 'store']);
        Route::delete('/device-tokens', [MobileDeviceTokenController::class, 'destroy']);

        Route::get('/focus', [WorkspaceSyncController::class, 'focusSummary']);
        Route::post('/focus/sessions', [WorkspaceSyncController::class, 'storeFocusSession'])->middleware('throttle:30,1');
        Route::post('/streak/sync', [WorkspaceSyncController::class, 'syncStreak'])->middleware('throttle:30,1');
        Route::get('/preferences', [WorkspaceSyncController::class, 'preferences']);
        Route::patch('/preferences', [WorkspaceSyncController::class, 'updatePreferences'])->middleware('throttle:30,1');

        Route::prefix('ai')->group(function () {
            Route::middleware('throttle:20,1')->group(function () {
                Route::post('/breakdown', [AiCopilotController::class, 'breakdown']);
                Route::post('/tasks/{task}/breakdown', [AiCopilotController::class, 'breakdownExistingTask']);
                Route::post('/enhance', [AiCopilotController::class, 'enhance']);
                Route::post('/analyze', [AiCopilotController::class, 'analyze']);
                Route::post('/chat', [AiCopilotController::class, 'chat']);
            });

            Route::middleware('throttle:120,1')->group(function () {
                Route::post('/parse-nlp', [AiCopilotController::class, 'parseNlp']);
                Route::get('/standup-brief', [AiCopilotController::class, 'standupBrief']);
                Route::get('/chat/history', [AiCopilotController::class, 'chatHistory']);
                Route::get('/preferences', [AiCopilotController::class, 'preferences']);
                Route::get('/status', [AiCopilotController::class, 'itStatus']);
            });

            Route::middleware('throttle:30,1')->group(function () {
                Route::post('/chat/clear', [AiCopilotController::class, 'clearChat']);
                Route::post('/drafts/{draftId}/confirm', [AiCopilotController::class, 'confirmDraft']);
                Route::delete('/tasks/{task}/undo', [AiCopilotController::class, 'undoCreatedTask']);
                Route::put('/preferences', [AiCopilotController::class, 'updatePreferences']);
            });
        });

        Route::apiResource('tasks', TaskApiController::class)->names([
            'index' => 'mobile.tasks.index',
            'store' => 'mobile.tasks.store',
            'show' => 'mobile.tasks.show',
            'update' => 'mobile.tasks.update',
            'destroy' => 'mobile.tasks.destroy',
        ]);
    });
});
