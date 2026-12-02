<?php

use App\Models\DeviceToken;
use App\Models\Task;
use App\Models\User;
use App\Notifications\AiTaskCreatedNotification;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Http;

uses(RefreshDatabase::class);

function testRsaPrivateKeyPem(): string
{
    $key = openssl_pkey_new([
        'private_key_bits' => 2048,
        'private_key_type' => OPENSSL_KEYTYPE_RSA,
    ]);

    $tempConfig = null;
    if ($key === false) {
        $tempConfig = tempnam(sys_get_temp_dir(), 'ossl_');
        file_put_contents($tempConfig, "[req]\ndistinguished_name = dn\n[dn]\n");
        $key = openssl_pkey_new([
            'config' => $tempConfig,
            'private_key_bits' => 2048,
            'private_key_type' => OPENSSL_KEYTYPE_RSA,
        ]);
    }

    $pem = '';
    if ($key !== false) {
        openssl_pkey_export($key, $pem, null, $tempConfig ? ['config' => $tempConfig] : []);
    }

    if ($tempConfig && is_file($tempConfig)) {
        @unlink($tempConfig);
    }

    expect($pem)->toContain('PRIVATE KEY');

    return $pem;
}

test('guest cannot access persistent task alerts', function () {
    $this->getJson(route('api.task-alerts.index'))->assertUnauthorized();
    $this->patchJson(route('api.task-alerts.read-all'))->assertUnauthorized();
});

test('mobile notification history pages through only the signed-in users stored alerts', function () {
    $user = User::factory()->create();
    $otherUser = User::factory()->create();
    $tasks = [];
    foreach ([$user, $otherUser] as $owner) {
        $tasks[] = Task::create([
            'user_id' => $owner->id,
            'title' => 'Review notification history',
            'priority' => 'medium',
            'status' => 'pending',
        ]);
    }
    [$task, $privateTask] = $tasks;

    $this->freezeTime();
    foreach (range(1, 26) as $index) {
        $user->notify(new AiTaskCreatedNotification($task));
    }
    $otherUser->notify(new AiTaskCreatedNotification($privateTask));

    $this->withToken($user->createToken('Android')->plainTextToken);
    $firstPage = $this->getJson('/api/mobile/alerts')
        ->assertOk()
        ->assertJsonPath('unread_count', 26)
        ->assertJsonCount(25, 'notifications');
    $cursor = $firstPage->json('next_cursor');
    expect($cursor)->toBeString();

    $nextUrl = '/api/mobile/alerts?'.http_build_query(['cursor' => $cursor]);
    $olderPage = $this->getJson($nextUrl)
        ->assertOk()
        ->assertJsonCount(1, 'notifications')
        ->assertJsonPath('next_cursor', null)
        ->assertJsonPath('notifications.0.task_id', $task->id);
    $olderId = $olderPage->json('notifications.0.notification_id');
    expect($firstPage->json('notifications.*.notification_id'))->not->toContain($olderId);

    $this->patchJson("/api/mobile/alerts/{$olderId}/read")->assertOk();
    $this->getJson($nextUrl)->assertJsonPath('notifications.0.read', true);
});

test('user can fetch and mark a Nova task alert as read', function () {
    $user = User::factory()->create();
    $task = Task::create([
        'user_id' => $user->id,
        'title' => 'Prepare AI project demo',
        'priority' => 'high',
        'category' => 'Work',
        'status' => 'pending',
    ]);
    $user->notify(new AiTaskCreatedNotification($task));
    $notification = $user->notifications()->first();

    $this->actingAs($user)
        ->getJson(route('api.task-alerts.index'))
        ->assertOk()
        ->assertJsonPath('unread_count', 1)
        ->assertJsonPath('notifications.0.notification_id', $notification->id)
        ->assertJsonPath('notifications.0.task_id', $task->id)
        ->assertJsonPath('notifications.0.title', 'Prepare AI project demo')
        ->assertJsonPath('notifications.0.task_url', route('tasks.show', $task, false))
        ->assertJsonPath('notifications.0.read', false);

    $this->actingAs($user)
        ->patchJson(route('api.task-alerts.read', $notification->id))
        ->assertOk()
        ->assertJson(['success' => true]);

    expect($notification->fresh()->read_at)->not->toBeNull();
});

test('user can mark all Nova task alerts as read without changing another users alerts', function () {
    $user = User::factory()->create();
    $otherUser = User::factory()->create();

    foreach ([$user, $user, $otherUser] as $index => $owner) {
        $task = Task::create([
            'user_id' => $owner->id,
            'title' => 'Generated task '.($index + 1),
            'priority' => 'medium',
            'category' => 'Work',
            'status' => 'pending',
        ]);
        $owner->notify(new AiTaskCreatedNotification($task));
    }

    $this->actingAs($user)
        ->patchJson(route('api.task-alerts.read-all'))
        ->assertOk();

    expect($user->fresh()->unreadNotifications()->count())->toBe(0)
        ->and($otherUser->fresh()->unreadNotifications()->count())->toBe(1);
});

test('mark all read also persists the read state of current task reminders', function () {
    $user = User::factory()->create();
    $task = Task::create([
        'user_id' => $user->id,
        'title' => 'Reminder due today',
        'priority' => 'high',
        'status' => 'pending',
        'end_date' => today(),
    ]);

    $this->actingAs($user)
        ->getJson(route('api.task-alerts.index'))
        ->assertOk()
        ->assertJsonPath('unread_reminder_count', 1);

    $this->actingAs($user)
        ->patchJson(route('api.task-alerts.read-all'))
        ->assertOk()
        ->assertJsonPath('unread_reminder_count', 0);

    expect($task->fresh()->reminder_read_at)->not->toBeNull();

    $this->actingAs($user)
        ->getJson(route('api.task-alerts.index'))
        ->assertJsonPath('unread_reminder_count', 0);
});

test('user cannot mark another users alert as read', function () {
    $user = User::factory()->create();
    $otherUser = User::factory()->create();
    $task = Task::create([
        'user_id' => $otherUser->id,
        'title' => 'Private generated task',
        'priority' => 'medium',
        'category' => 'Personal',
        'status' => 'pending',
    ]);
    $otherUser->notify(new AiTaskCreatedNotification($task));

    $this->actingAs($user)
        ->patchJson(route('api.task-alerts.read', $otherUser->notifications()->first()->id))
        ->assertNotFound();
});

test('mobile device tokens can be registered, reassigned on device switch, and removed on logout', function () {
    $firstUser = User::factory()->create();
    $secondUser = User::factory()->create();

    $firstToken = $firstUser->createToken('Android 1', ['*'], now()->addDays(30))->plainTextToken;
    $secondToken = $secondUser->createToken('Android 2', ['*'], now()->addDays(30))->plainTextToken;

    $this->withToken($firstToken)
        ->postJson('/api/mobile/device-tokens', [
            'token' => 'fcm-shared-device-token',
            'platform' => 'android',
            'device_name' => 'Pixel 9a',
        ])
        ->assertOk()
        ->assertJsonPath('success', true);

    $this->assertDatabaseHas('device_tokens', [
        'token' => 'fcm-shared-device-token',
        'user_id' => $firstUser->id,
    ]);

    // Switching accounts on the same phone transfers ownership of the device token.
    app('auth')->forgetGuards();
    $this->withToken($secondToken)
        ->postJson('/api/mobile/device-tokens', [
            'token' => 'fcm-shared-device-token',
            'platform' => 'android',
        ])
        ->assertOk();

    expect(DeviceToken::where('token', 'fcm-shared-device-token')->count())->toBe(1);
    $this->assertDatabaseHas('device_tokens', [
        'token' => 'fcm-shared-device-token',
        'user_id' => $secondUser->id,
    ]);

    // First user cannot delete second user's token.
    app('auth')->forgetGuards();
    $this->withToken($firstToken)
        ->deleteJson('/api/mobile/device-tokens', [
            'token' => 'fcm-shared-device-token',
        ])
        ->assertOk();
    $this->assertDatabaseHas('device_tokens', ['token' => 'fcm-shared-device-token']);

    // Second user logout removes only the matching device token.
    app('auth')->forgetGuards();
    $this->withToken($secondToken)
        ->postJson('/api/mobile/logout', [
            'fcm_token' => 'fcm-shared-device-token',
        ])
        ->assertOk();
    $this->assertDatabaseMissing('device_tokens', ['token' => 'fcm-shared-device-token']);
});

test('task lifecycle dispatches persistent alerts and FCM HTTP v1 push while pruning stale tokens', function () {
    config()->set('services.fcm.credentials_json', null);
    config()->set('services.fcm.credentials_path', null);
    config()->set('services.fcm.project_id', 'test-firebase-project');
    config()->set('services.fcm.client_email', 'firebase-admin@test-firebase-project.iam.gserviceaccount.com');
    config()->set('services.fcm.private_key', testRsaPrivateKeyPem());

    $user = User::factory()->create();
    DeviceToken::create([
        'user_id' => $user->id,
        'token' => 'valid-android-token',
        'platform' => 'android',
    ]);
    DeviceToken::create([
        'user_id' => $user->id,
        'token' => 'stale-android-token',
        'platform' => 'android',
    ]);
    DeviceToken::create([
        'user_id' => $user->id,
        'token' => 'unavailable-android-token',
        'platform' => 'android',
    ]);

    Http::fake([
        'https://oauth2.googleapis.com/token' => Http::response([
            'access_token' => 'fake-google-oauth-token',
            'expires_in' => 3600,
        ], 200),
        'https://fcm.googleapis.com/v1/projects/test-firebase-project/messages:send' => function ($request) {
            $token = data_get($request->data(), 'message.token');
            if ($token === 'stale-android-token') {
                return Http::response([
                    'error' => [
                        'code' => 404,
                        'status' => 'NOT_FOUND',
                        'details' => [[], ['errorCode' => 'UNREGISTERED']],
                    ],
                ], 404);
            }
            if ($token === 'unavailable-android-token') {
                return Http::response(['error' => ['status' => 'NOT_FOUND']], 404);
            }

            return Http::response(['name' => 'projects/test-firebase-project/messages/1'], 200);
        },
    ]);

    // Web task creation pushes to registered Android devices and stores a DB alert.
    $this->actingAs($user)
        ->postJson(route('tasks.store'), [
            'title' => 'Review Q4 roadmap',
            'priority' => 'high',
            'status' => 'pending',
        ])
        ->assertCreated();

    $task = Task::where('user_id', $user->id)->firstOrFail();

    expect($user->notifications()->count())->toBe(1)
        ->and($user->notifications()->first()->data['event'])->toBe('task_created')
        ->and($user->notifications()->first()->data['source'])->toBe('web');

    // Stale token should have been deleted automatically on 404 UNREGISTERED.
    $this->assertDatabaseMissing('device_tokens', ['token' => 'stale-android-token']);
    $this->assertDatabaseHas('device_tokens', ['token' => 'valid-android-token']);
    $this->assertDatabaseHas('device_tokens', ['token' => 'unavailable-android-token']);

    // Completing from Mobile with X-FCM-Token excludes the originating device from redundant push.
    $mobileToken = $user->createToken('Android', ['*'], now()->addDays(30))->plainTextToken;
    $this->withToken($mobileToken)
        ->withHeader('X-FCM-Token', 'valid-android-token')
        ->putJson("/api/mobile/tasks/{$task->id}", [
            'title' => 'Review Q4 roadmap',
            'priority' => 'high',
            'status' => 'completed',
        ])
        ->assertOk();

    expect($user->notifications()->count())->toBe(2);
    $events = $user->notifications()->pluck('data')->pluck('event')->all();
    expect($events)->toContain('task_completed');

    // The mobile test alert targets the current device when its token is supplied.
    $this->withToken($mobileToken)
        ->withHeader('X-FCM-Token', 'valid-android-token')
        ->postJson('/api/mobile/alerts/test')
        ->assertOk()
        ->assertJsonPath('success', true)
        ->assertJsonPath('notification.event', 'test_alert')
        ->assertJsonPath('push.configured', true)
        ->assertJsonPath('push.device_count', 1)
        ->assertJsonPath('push.sent', 1);

    $this->withToken($mobileToken)
        ->getJson('/api/mobile/alerts')
        ->assertOk()
        ->assertJsonPath('success', true)
        ->assertJsonPath('unread_count', 3);

    $this->withToken($mobileToken)
        ->patchJson('/api/mobile/alerts/read-all')
        ->assertOk()
        ->assertJsonPath('unread_count', 0);
});

test('due task reminders run once per day and cron endpoint validates CRON_SECRET', function () {
    $user = User::factory()->create();
    $task = Task::create([
        'user_id' => $user->id,
        'title' => 'Submit tax filing',
        'priority' => 'high',
        'status' => 'pending',
        'end_date' => today(),
    ]);
    $task->forceFill(['reminder_read_at' => now()])->saveQuietly();
    $this->travel(1)->minutes();

    config()->set('services.fcm.cron_secret', 'super-secret-cron-token');

    $this->getJson('/api/cron/task-reminders')->assertForbidden();
    $this->withHeader('Authorization', 'Bearer wrong-token')
        ->getJson('/api/cron/task-reminders')
        ->assertForbidden();

    $this->withHeader('Authorization', 'Bearer super-secret-cron-token')
        ->getJson('/api/cron/task-reminders')
        ->assertOk()
        ->assertJsonPath('users', 1)
        ->assertJsonPath('reminders_sent', 1);

    // Running again on the same day does not send duplicate reminder notifications.
    $this->artisan('tasks:send-reminders')
        ->expectsOutputToContain('sent 0 reminder(s)')
        ->assertExitCode(0);

    expect($user->notifications()->count())->toBe(1)
        ->and($user->notifications()->first()->data['event'])->toBe('task_reminder')
        ->and($task->fresh()->updated_at->equalTo($task->updated_at))->toBeTrue();
});
