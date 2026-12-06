<?php

use App\Models\FocusSession;
use App\Models\User;
use App\Services\WorkspaceSyncService;
use Carbon\Carbon;
use Illuminate\Database\QueryException;
use Illuminate\Foundation\Testing\RefreshDatabase;

uses(RefreshDatabase::class);

test('focus timestamps are normalized to the application day before calculating streaks', function (string $completedAt) {
    $this->travelTo(Carbon::parse('2026-12-04 00:30:00', 'Asia/Phnom_Penh'));
    $user = User::factory()->create();

    $this->actingAs($user)->postJson('/api/focus/sessions', [
        'mode' => 'work',
        'duration_seconds' => 1500,
        'completed_at' => $completedAt,
    ])->assertCreated()
        ->assertJsonPath('summary.focus.today_sessions', 1)
        ->assertJsonPath('summary.streak.active_today', true)
        ->assertJsonPath('session.completed_at', '2026-12-04T00:15:00+07:00');

    $this->assertDatabaseHas('user_activity_days', ['user_id' => $user->id, 'activity_date' => '2026-12-04']);
    $this->travelBack();
})->with(['2026-12-03T17:15:00Z', '2026-12-04T01:15:00+08:00']);

test('focus service applies its default mode and source', function () {
    $user = User::factory()->create();
    $session = app(WorkspaceSyncService::class)->recordFocusSession($user, ['duration_seconds' => 1500]);
    expect($session->mode)->toBe('work')->and($session->source)->toBe('web');
});

test('activity recording preserves sources and does not hide database failures', function () {
    $user = User::factory()->create();
    $sync = app(WorkspaceSyncService::class);
    $sync->recordActivityDay($user, source: 'web');
    $sync->recordActivityDay($user, source: 'mobile');
    $sync->recordActivityDay($user, source: 'web');
    expect($user->activityDays()->sole()->sources)->toBe(['web', 'mobile']);
    expect(fn () => $sync->recordActivityDay($user->id + 999999))->toThrow(QueryException::class);
});

function syncToken(User $user): string
{
    return $user->createToken('Mobile sync test', ['*'], now()->addDays(30))->plainTextToken;
}

test('guests cannot access focus page or sync endpoints', function () {
    $this->get(route('focus'))->assertRedirect(route('login'));
    $this->getJson('/api/focus')->assertUnauthorized();
    $this->postJson('/api/focus/sessions', [])->assertUnauthorized();
    $this->patchJson('/api/preferences', ['language' => 'km'])->assertUnauthorized();

    $this->getJson('/api/mobile/focus')->assertUnauthorized();
    $this->postJson('/api/mobile/focus/sessions', [])->assertUnauthorized();
    $this->postJson('/api/mobile/streak/sync', [])->assertUnauthorized();
    $this->patchJson('/api/mobile/preferences', ['theme' => 'dark'])->assertUnauthorized();
});

test('focus mode page renders for authenticated user with synced summary', function () {
    $user = User::factory()->create();
    $user->tasks()->create(['title' => 'Deep architecture review', 'priority' => 'high', 'status' => 'in_progress']);

    $this->actingAs($user)
        ->get(route('focus'))
        ->assertOk()
        ->assertSee('Focus Mode')
        ->assertSee('Deep architecture review')
        ->assertSee('Brain Dump');
});

test('focus sessions and streaks sync idempotently across web and mobile', function () {
    $this->travelTo(now()->setDate(2026, 12, 4)->setTime(10, 0));
    $user = User::factory()->create();
    $user->profile()->create(['onboarding_completed_at' => now()]);
    $other = User::factory()->create();
    $task = $user->tasks()->create(['title' => 'Write sync tests', 'priority' => 'high', 'status' => 'in_progress']);
    $foreignTask = $other->tasks()->create(['title' => 'Secret task', 'priority' => 'low', 'status' => 'pending']);

    // Record a mobile focus session with client_session_id (including a foreign task_id attempt that must be ignored).
    $token = syncToken($user);
    $sessionPayload = [
        'task_id' => $foreignTask->id,
        'mode' => 'work',
        'duration_seconds' => 1500,
        'source' => 'mobile',
        'client_session_id' => 'mob-sync-100',
    ];

    $this->withToken($token)
        ->postJson('/api/mobile/focus/sessions', $sessionPayload)
        ->assertCreated()
        ->assertJsonPath('session.task_id', null)
        ->assertJsonPath('summary.focus.today_sessions', 1)
        ->assertJsonPath('summary.focus.today_minutes', 25)
        ->assertJsonPath('summary.streak.current_streak', 1);

    // Retrying with the same client_session_id must remain idempotent.
    $this->withToken($token)
        ->postJson('/api/mobile/focus/sessions', $sessionPayload)
        ->assertCreated()
        ->assertJsonPath('summary.focus.today_sessions', 1);

    expect(FocusSession::where('user_id', $user->id)->count())->toBe(1);

    // Web records a second session on the same day linked to user's own task.
    $this->flushHeaders();
    $this->actingAs($user, 'web')
        ->postJson('/api/focus/sessions', [
            'task_id' => $task->id,
            'mode' => 'flow',
            'duration_seconds' => 1800,
            'source' => 'web',
            'client_session_id' => 'web-sync-200',
        ])
        ->assertCreated()
        ->assertJsonPath('session.task_id', $task->id)
        ->assertJsonPath('summary.focus.today_sessions', 2)
        ->assertJsonPath('summary.focus.today_minutes', 55);

    // Merging consecutive past mobile days (and ignoring invalid future dates) computes multi-day streak.
    $this->withToken($token)
        ->postJson('/api/mobile/streak/sync', [
            'active_dates' => ['2026-12-02', '2026-12-03', '2099-01-01'],
        ])
        ->assertOk()
        ->assertJsonPath('streak.current_streak', 3)
        ->assertJsonPath('streak.longest_streak', 3)
        ->assertJsonPath('streak.total_active_days', 3);

    // Web dashboard & analytics immediately reflect the synced 3-day streak.
    $this->flushHeaders();
    $this->actingAs($user, 'web')->get(route('dashboard'))
        ->assertOk()
        ->assertViewHas('syncSummary', fn ($s) => $s['streak']['current_streak'] === 3 && $s['focus']['today_sessions'] === 2);

    $this->travelBack();
});

test('completing a task automatically records an active streak day', function () {
    $this->travelTo(now()->setDate(2026, 12, 4)->setTime(15, 0));
    $user = User::factory()->create();
    $task = $user->tasks()->create(['title' => 'Ship feature', 'priority' => 'medium', 'status' => 'pending']);

    $this->actingAs($user)
        ->patchJson(route('tasks.toggle-status', $task), ['status' => 'completed'])
        ->assertOk();

    $this->getJson('/api/focus')
        ->assertOk()
        ->assertJsonPath('streak.current_streak', 1)
        ->assertJsonPath('streak.active_today', true);

    $this->travelBack();
});

test('language, theme, and daily focus target sync between web and mobile', function () {
    $user = User::factory()->create();
    $user->profile()->create(['onboarding_completed_at' => now()]);
    $token = syncToken($user);

    // Update from Web -> visible on Mobile /me and /preferences
    $this->actingAs($user)
        ->patchJson('/api/preferences', [
            'language' => 'km',
            'theme' => 'dark',
            'daily_focus_target' => 6,
        ])
        ->assertOk()
        ->assertJsonPath('preferences.language', 'km')
        ->assertJsonPath('preferences.theme', 'dark')
        ->assertJsonPath('preferences.daily_focus_target', 6);

    $this->withToken($token)
        ->getJson('/api/mobile/me')
        ->assertOk()
        ->assertJsonPath('user.preferences.language', 'km')
        ->assertJsonPath('user.preferences.theme', 'dark')
        ->assertJsonPath('user.preferences.daily_focus_target', 6);

    // Update from Mobile -> visible on Web layout attributes & /api/preferences
    $this->withToken($token)
        ->patchJson('/api/mobile/preferences', [
            'language' => 'en',
            'theme' => 'light',
            'daily_focus_target' => 8,
        ])
        ->assertOk()
        ->assertJsonPath('preferences.language', 'en')
        ->assertJsonPath('preferences.theme', 'light');

    $this->flushHeaders();
    $this->actingAs($user, 'web')
        ->getJson('/api/preferences')
        ->assertOk()
        ->assertJsonPath('preferences.language', 'en')
        ->assertJsonPath('preferences.theme', 'light')
        ->assertJsonPath('preferences.daily_focus_target', 8);

    $this->actingAs($user, 'web')
        ->get(route('dashboard'))
        ->assertOk()
        ->assertSee('data-synced-lang="en"', false)
        ->assertSee('data-synced-theme="light"', false);
});
