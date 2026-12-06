<?php

use App\Http\Controllers\Api\TaskAlertController;
use App\Http\Controllers\Api\TaskApiController;
use App\Http\Controllers\Api\WorkspaceSyncController;
use Illuminate\Support\Facades\Route;

require __DIR__.'/mobile.php';

Route::match(['get', 'post'], '/cron/task-reminders', [TaskAlertController::class, 'cronReminders'])
    ->middleware('throttle:30,1')
    ->name('api.cron.task-reminders');

Route::middleware(['web', 'auth', 'auth.session'])->group(function () {
    Route::get('/dashboard', [TaskApiController::class, 'dashboard']);
    Route::get('/calendar', [TaskApiController::class, 'calendar']);
    Route::get('/priority', [TaskApiController::class, 'priority']);
    Route::get('/all-tasks', [TaskApiController::class, 'allTasks']);
    Route::get('/completed', [TaskApiController::class, 'completed']);
    Route::get('/search', [TaskApiController::class, 'search']);
    Route::get('/notifications', [TaskApiController::class, 'notifications']);
    Route::get('/task-alerts', [TaskAlertController::class, 'index'])->name('api.task-alerts.index');
    Route::post('/task-alerts/test', [TaskAlertController::class, 'sendTest'])->middleware('throttle:20,1')->name('api.task-alerts.test');
    Route::post('/task-alerts/sync-reminders', [TaskAlertController::class, 'syncReminders'])->middleware('throttle:20,1')->name('api.task-alerts.sync-reminders');
    Route::patch('/task-alerts/read-all', [TaskAlertController::class, 'markAllRead'])->name('api.task-alerts.read-all');
    Route::patch('/task-reminders/{task}/read', [TaskAlertController::class, 'markReminderRead'])->name('api.task-reminders.read');
    Route::patch('/task-alerts/{notification}/read', [TaskAlertController::class, 'markRead'])->name('api.task-alerts.read');

    Route::get('/focus', [WorkspaceSyncController::class, 'focusSummary'])->name('api.focus.summary');
    Route::post('/focus/sessions', [WorkspaceSyncController::class, 'storeFocusSession'])->middleware('throttle:30,1')->name('api.focus.sessions.store');
    Route::post('/streak/sync', [WorkspaceSyncController::class, 'syncStreak'])->middleware('throttle:30,1')->name('api.streak.sync');
    Route::get('/preferences', [WorkspaceSyncController::class, 'preferences'])->name('api.preferences.show');
    Route::patch('/preferences', [WorkspaceSyncController::class, 'updatePreferences'])->middleware('throttle:30,1')->name('api.preferences.update');

    Route::apiResource('tasks', TaskApiController::class)->names([
        'index' => 'api.tasks.index',
        'store' => 'api.tasks.store',
        'show' => 'api.tasks.show',
        'update' => 'api.tasks.update',
        'destroy' => 'api.tasks.destroy',
    ]);
});
