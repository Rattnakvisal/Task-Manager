<?php

use App\Http\Controllers\Auth\AuthenticatedSessionController;
use App\Http\Controllers\Auth\PasswordResetOtpController;
use App\Http\Controllers\Auth\RegisteredUserController;
use App\Http\Controllers\Web\AiCopilotController;
use App\Http\Controllers\Web\NotificationController;
use App\Http\Controllers\Web\OnboardingController;
use App\Http\Controllers\Web\ProfileController;
use App\Http\Controllers\Web\Tasks\TaskChecklistController;
use App\Http\Controllers\Web\Tasks\TaskController;
use App\Http\Controllers\Web\Tasks\TaskExportController;
use App\Http\Controllers\Web\Tasks\TaskListController;
use App\Http\Controllers\Web\Tasks\WorkspacePageController;
use Illuminate\Support\Facades\Route;

Route::redirect('/login', '/sign-in');
Route::redirect('/register', '/sign-up');

Route::middleware('guest')->group(function () {
    Route::get('/sign-in', [AuthenticatedSessionController::class, 'create'])->name('login');
    Route::post('/sign-in', [AuthenticatedSessionController::class, 'store'])->name('login.store');
    Route::get('/sign-up', [RegisteredUserController::class, 'create'])->name('register');
    Route::post('/sign-up', [RegisteredUserController::class, 'store'])->name('register.store');
    Route::get('/forgot-password', [PasswordResetOtpController::class, 'create'])->name('password.request');
    Route::post('/forgot-password/send-otp', [PasswordResetOtpController::class, 'sendOtp'])
        ->middleware('throttle:10,1,pw-reset-send')
        ->name('password.otp.send');
    Route::post('/forgot-password/verify-otp', [PasswordResetOtpController::class, 'verifyOtp'])
        ->middleware('throttle:15,1,pw-reset-verify')
        ->name('password.otp.verify');
    Route::post('/forgot-password/reset', [PasswordResetOtpController::class, 'resetPassword'])
        ->middleware('throttle:10,1,pw-reset-submit')
        ->name('password.otp.reset');
});

Route::redirect('/', '/dashboard')->name('home');
Route::get('/dashboard', [WorkspacePageController::class, 'dashboard'])->middleware('onboarded')->name('dashboard');

Route::middleware(['auth', 'auth.session'])->group(function () {
    Route::get('/onboarding', [OnboardingController::class, 'show'])->name('onboarding.show');
    Route::post('/onboarding', [OnboardingController::class, 'store'])->name('onboarding.store');
    Route::post('/sign-out', [AuthenticatedSessionController::class, 'destroy'])->name('logout');

    Route::middleware('onboarded')->group(function () {
        Route::get('/projects', [WorkspacePageController::class, 'projects'])->name('projects');
        Route::get('/calendar', [WorkspacePageController::class, 'calendar'])->name('calendar');
        Route::get('/priority', [WorkspacePageController::class, 'priority'])->name('priority');
        Route::get('/focus', [WorkspacePageController::class, 'focus'])->name('focus');
        Route::get('/analytics', [WorkspacePageController::class, 'analytics'])->name('analytics');
        Route::get('/notifications', [NotificationController::class, 'index'])->name('notifications.index');
        Route::patch('/notifications/read-all', [NotificationController::class, 'markAllRead'])->name('notifications.read-all');
        Route::delete('/notifications/clear-read', [NotificationController::class, 'clearRead'])->name('notifications.clear-read');
        Route::post('/notifications/test', [NotificationController::class, 'sendTest'])->middleware('throttle:20,1')->name('notifications.test');
        Route::post('/notifications/sync-reminders', [NotificationController::class, 'syncReminders'])->middleware('throttle:20,1')->name('notifications.sync-reminders');
        Route::patch('/notifications/reminders/{task}/read', [NotificationController::class, 'markReminderRead'])->name('notifications.reminders.read');
        Route::patch('/notifications/{notification}/read', [NotificationController::class, 'markRead'])->name('notifications.read');
        Route::delete('/notifications/{notification}', [NotificationController::class, 'destroy'])->name('notifications.destroy');
        Route::get('/all-tasks', [TaskListController::class, 'allTasks'])->name('all-tasks');
        Route::get('/tasks/today', [TaskListController::class, 'today'])->name('tasks.today');
        Route::get('/tasks/overdue', [TaskListController::class, 'overdue'])->name('tasks.overdue');
        Route::get('/tasks/completed', [TaskListController::class, 'completed'])->name('tasks.completed');
        Route::get('/profile', [ProfileController::class, 'edit'])->name('profile.edit');
        Route::put('/profile', [ProfileController::class, 'update'])->name('profile.update');
        Route::post('/profile/otp/send', [ProfileController::class, 'sendOtp'])
            ->middleware('throttle:10,1,profile-otp-send')
            ->name('profile.otp.send');
        Route::post('/profile/otp/verify', [ProfileController::class, 'verifyOtp'])
            ->middleware('throttle:15,1,profile-otp-verify')
            ->name('profile.otp.verify');
        Route::put('/profile/email', [ProfileController::class, 'updateEmail'])
            ->middleware('throttle:10,1,profile-email-update')
            ->name('profile.email.update');
        Route::put('/profile/password', [ProfileController::class, 'updatePassword'])
            ->middleware('throttle:10,1,profile-password-update')
            ->name('profile.password.update');
        Route::post('/profile/avatar', [ProfileController::class, 'updateAvatar'])->name('profile.avatar.update');
        Route::delete('/profile/avatar', [ProfileController::class, 'destroyAvatar'])->name('profile.avatar.destroy');
        Route::post('/tasks/quick', [TaskController::class, 'quickStore'])->name('tasks.quick-store');
        Route::patch('/tasks/{task}/toggle-status', [TaskController::class, 'toggleStatus'])->name('tasks.toggle-status');
        Route::patch('/tasks/{task}/toggle-pin', [TaskController::class, 'togglePin'])->name('tasks.toggle-pin');
        Route::patch('/tasks/{task}/subtasks/{subtaskId}/toggle', [TaskChecklistController::class, 'toggleSubtask'])->name('tasks.toggle-subtask');
        Route::post('/tasks/{task}/subtasks', [TaskChecklistController::class, 'storeSubtask'])->name('tasks.subtasks.store');
        Route::delete('/tasks/{task}/subtasks/{subtaskId}', [TaskChecklistController::class, 'destroySubtask'])->name('tasks.subtasks.destroy');
        Route::patch('/tasks/{task}/quick-update', [TaskController::class, 'quickUpdate'])->name('tasks.quick-update');
        Route::get('/tasks-export/{format}', [TaskExportController::class, 'export'])->name('tasks.export');

        // Cost-bearing AI generations use a tighter budget than lightweight history/status reads.
        Route::middleware('throttle:20,1')->group(function () {
            Route::post('/tasks/ai/breakdown', [AiCopilotController::class, 'breakdown'])->name('tasks.ai.breakdown');
            Route::post('/tasks/{task}/ai-breakdown', [AiCopilotController::class, 'breakdownExistingTask'])->name('tasks.ai.breakdown-existing');
            Route::post('/tasks/ai/enhance', [AiCopilotController::class, 'enhance'])->name('tasks.ai.enhance');
            Route::post('/tasks/ai/analyze', [AiCopilotController::class, 'analyze'])->name('tasks.ai.analyze');
            Route::post('/tasks/ai/chat', [AiCopilotController::class, 'chat'])->name('tasks.ai.chat');
        });

        Route::middleware('throttle:120,1')->group(function () {
            Route::post('/tasks/ai/parse-nlp', [AiCopilotController::class, 'parseNlp'])->name('tasks.ai.parse-nlp');
            Route::get('/tasks/ai/standup-brief', [AiCopilotController::class, 'standupBrief'])->name('tasks.ai.standup-brief');
            Route::get('/tasks/ai/chat/history', [AiCopilotController::class, 'chatHistory'])->name('tasks.ai.chat.history');
            Route::get('/tasks/ai/preferences', [AiCopilotController::class, 'preferences'])->name('tasks.ai.preferences');
            Route::get('/tasks/ai/status', [AiCopilotController::class, 'itStatus'])->name('tasks.ai.status');
        });

        Route::middleware('throttle:30,1')->group(function () {
            Route::post('/tasks/ai/chat/clear', [AiCopilotController::class, 'clearChat'])->name('tasks.ai.chat.clear');
            Route::post('/tasks/ai/drafts/{draftId}/confirm', [AiCopilotController::class, 'confirmDraft'])->name('tasks.ai.drafts.confirm');
            Route::delete('/tasks/{task}/ai-undo', [AiCopilotController::class, 'undoCreatedTask'])->name('tasks.ai.undo');
            Route::put('/tasks/ai/preferences', [AiCopilotController::class, 'updatePreferences'])->name('tasks.ai.preferences.update');
        });

        Route::get('/tasks', [TaskListController::class, 'index'])->name('tasks.index');
        Route::resource('tasks', TaskController::class)->except('index');
    });
});
