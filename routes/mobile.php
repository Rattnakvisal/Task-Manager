<?php

use App\Http\Controllers\Api\MobileAuthController;
use App\Http\Controllers\Api\MobileDeviceTokenController;
use App\Http\Controllers\Api\MobileOnboardingController;
use App\Http\Controllers\Api\MobileProfileController;
use App\Http\Controllers\Api\TaskAlertController;
use App\Http\Controllers\Api\TaskApiController;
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
        'app' => config('app.name'),
        'client_ip' => $request->ip(),
        'timestamp' => now()->toIso8601String(),
    ]));

    Route::post('/login', [MobileAuthController::class, 'login'])->middleware('throttle:5,1');
    Route::post('/register', [MobileAuthController::class, 'register'])->middleware('throttle:5,1');

    Route::middleware(['auth:sanctum', 'throttle:120,1'])->group(function () {
        Route::get('/me', [MobileAuthController::class, 'me']);
        Route::get('/onboarding', [MobileOnboardingController::class, 'show']);
        Route::post('/onboarding', [MobileOnboardingController::class, 'store'])->middleware('throttle:30,1');
        Route::get('/profile', [MobileProfileController::class, 'show']);
        Route::patch('/profile', [MobileProfileController::class, 'update'])->middleware('throttle:30,1');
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
        Route::apiResource('tasks', TaskApiController::class)->names([
            'index' => 'mobile.tasks.index',
            'store' => 'mobile.tasks.store',
            'show' => 'mobile.tasks.show',
            'update' => 'mobile.tasks.update',
            'destroy' => 'mobile.tasks.destroy',
        ]);
    });
});
