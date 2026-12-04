<?php

use App\Models\Task;
use App\Models\User;
use App\Notifications\AiTaskCreatedNotification;
use App\Notifications\TaskActivityNotification;
use Illuminate\Foundation\Testing\RefreshDatabase;

uses(RefreshDatabase::class);

function notificationsFeedHtml(string $html): string
{
    $start = strpos($html, 'data-notifications-feed');
    expect($start)->not->toBeFalse();

    $end = strpos($html, '</section>', $start);
    expect($end)->not->toBeFalse();

    return substr($html, $start, $end - $start);
}

test('guests are redirected to sign in when accessing the notifications page and actions', function () {
    $this->get(route('notifications.index'))->assertRedirect(route('login'));
    $this->patch(route('notifications.read-all'))->assertRedirect(route('login'));
    $this->post(route('notifications.test'))->assertRedirect(route('login'));
    $this->post(route('notifications.sync-reminders'))->assertRedirect(route('login'));
    $this->delete(route('notifications.clear-read'))->assertRedirect(route('login'));
});

test('notifications page renders user notifications, due reminders, and navigation links without leaking other users data', function () {
    $user = User::factory()->create();
    $otherUser = User::factory()->create();

    Task::create([
        'user_id' => $user->id,
        'title' => 'Submit Q4 budget',
        'priority' => 'high',
        'status' => 'pending',
        'category' => 'Finance',
        'end_date' => today(),
    ]);

    $aiTask = Task::create([
        'user_id' => $user->id,
        'title' => 'Prepare Laravel demo',
        'priority' => 'medium',
        'status' => 'completed',
        'category' => 'Dev',
    ]);

    $privateTask = Task::create([
        'user_id' => $otherUser->id,
        'title' => 'Secret other user task',
        'priority' => 'high',
        'status' => 'pending',
        'end_date' => today(),
    ]);

    $user->notify(new AiTaskCreatedNotification($aiTask));
    $user->notify(new TaskActivityNotification(
        event: 'task_completed',
        title: $aiTask->title,
        message: 'Marked as completed',
        task: $aiTask,
        source: 'mobile',
    ));
    $otherUser->notify(new AiTaskCreatedNotification($privateTask));

    $this->actingAs($user)
        ->get(route('notifications.index'))
        ->assertOk()
        ->assertSee('Notifications')
        ->assertSee('Due Today & Tomorrow', false)
        ->assertSee('Submit Q4 budget')
        ->assertSee('Prepare Laravel demo')
        ->assertSee('View all notifications')
        ->assertDontSee('Secret other user task');

    $this->actingAs($user)
        ->get(route('dashboard'))
        ->assertOk()
        ->assertSee(route('notifications.index'), false);
});

test('notifications page filters by status, event, source, and search query', function () {
    $user = User::factory()->create();
    $task = Task::create([
        'user_id' => $user->id,
        'title' => 'Deploy release build',
        'priority' => 'high',
        'status' => 'pending',
        'category' => 'Dev',
    ]);

    $user->notify(new AiTaskCreatedNotification($task));
    $user->notify(new TaskActivityNotification(
        event: 'task_completed',
        title: 'Finish design spec',
        message: 'Marked as completed',
        task: $task,
        source: 'mobile',
    ));

    $firstNotification = $user->notifications()->where('type', AiTaskCreatedNotification::class)->firstOrFail();
    $firstNotification->markAsRead();

    $unreadResponse = $this->actingAs($user)
        ->get(route('notifications.index', ['status' => 'unread']))
        ->assertOk()
        ->assertViewHas('notifications', fn ($items) => collect($items->items())->pluck('title')->all() === ['Finish design spec']);
    $unreadFeed = notificationsFeedHtml($unreadResponse->getContent());
    expect($unreadFeed)->toContain('Finish design spec')
        ->not->toContain('Deploy release build');

    $readResponse = $this->actingAs($user)
        ->get(route('notifications.index', ['status' => 'read']))
        ->assertOk()
        ->assertViewHas('notifications', fn ($items) => collect($items->items())->pluck('title')->all() === ['Deploy release build']);
    $readFeed = notificationsFeedHtml($readResponse->getContent());
    expect($readFeed)->toContain('Deploy release build')
        ->not->toContain('Finish design spec');

    $filteredResponse = $this->actingAs($user)
        ->get(route('notifications.index', ['event' => 'task_completed', 'source' => 'mobile', 'q' => 'design']))
        ->assertOk()
        ->assertViewHas('notifications', fn ($items) => collect($items->items())->pluck('title')->all() === ['Finish design spec']);
    $filteredFeed = notificationsFeedHtml($filteredResponse->getContent());
    expect($filteredFeed)->toContain('Finish design spec')
        ->not->toContain('Deploy release build');

    $this->actingAs($user)
        ->getJson(route('notifications.index', ['status' => 'invalid', 'q' => ['invalid']]))
        ->assertUnprocessable()
        ->assertJsonValidationErrors(['status', 'q']);
});

test('notifications page paginates long histories and handles notifications whose task was deleted', function () {
    $user = User::factory()->create();
    $deletedTask = Task::create([
        'user_id' => $user->id,
        'title' => 'Temporary task',
        'priority' => 'medium',
        'status' => 'pending',
    ]);

    $this->travelTo(now()->subMinutes(30));
    $user->notify(new AiTaskCreatedNotification($deletedTask));
    $deletedTask->delete();
    $this->travelBack();

    foreach (range(1, 16) as $index) {
        $user->notify(new TaskActivityNotification(
            event: 'task_updated',
            title: 'Paginated update '.$index,
            message: 'Task updated · Pending',
            task: null,
            source: 'web',
        ));
    }

    $pageTwo = $this->actingAs($user)
        ->get(route('notifications.index', ['page' => 2]))
        ->assertOk()
        ->assertViewHas('notifications', fn ($items) => $items->count() === 2 && $items->total() === 17);

    $feed = notificationsFeedHtml($pageTwo->getContent());
    expect($feed)->toContain('Temporary task')
        ->toContain('Task deleted');
});

test('user can mark read, mark all read, sync reminders, send test alert, delete, and clear read notifications', function () {
    $user = User::factory()->create();
    $otherUser = User::factory()->create();

    $dueTask = Task::create([
        'user_id' => $user->id,
        'title' => 'Renew domain',
        'priority' => 'high',
        'status' => 'pending',
        'end_date' => today(),
    ]);
    $otherTask = Task::create([
        'user_id' => $otherUser->id,
        'title' => 'Other reminder',
        'priority' => 'low',
        'status' => 'pending',
        'end_date' => today(),
    ]);

    $user->notify(new TaskActivityNotification(
        event: 'task_created',
        title: 'First alert',
        message: 'New High priority task created',
        task: $dueTask,
        source: 'web',
    ));
    $user->notify(new TaskActivityNotification(
        event: 'task_updated',
        title: 'Second alert',
        message: 'Task updated · Pending',
        task: $dueTask,
        source: 'web',
    ));
    $otherUser->notify(new TaskActivityNotification(
        event: 'task_created',
        title: 'Other user alert',
        message: 'Private',
        task: $otherTask,
        source: 'web',
    ));

    $first = $user->notifications()->where('data', 'like', '%First alert%')->firstOrFail();
    $second = $user->notifications()->where('data', 'like', '%Second alert%')->firstOrFail();
    $otherAlert = $otherUser->notifications()->firstOrFail();

    $this->actingAs($user);

    // Cross-user access is forbidden/404.
    $this->patch(route('notifications.read', $otherAlert->id))->assertNotFound();
    $this->patch(route('notifications.reminders.read', $otherTask->id))->assertNotFound();
    $this->delete(route('notifications.destroy', $otherAlert->id))->assertNotFound();

    // Mark single notification read.
    $this->from(route('notifications.index'))
        ->patch(route('notifications.read', $first->id))
        ->assertRedirect(route('notifications.index'));
    expect($first->fresh()->read_at)->not->toBeNull();

    // Mark due reminder read.
    $this->from(route('notifications.index'))
        ->patch(route('notifications.reminders.read', $dueTask->id))
        ->assertRedirect(route('notifications.index'));
    expect($dueTask->fresh()->reminder_read_at)->not->toBeNull();

    // Delete single notification.
    $this->from(route('notifications.index'))
        ->delete(route('notifications.destroy', $second->id))
        ->assertRedirect(route('notifications.index'));
    expect($user->notifications()->whereKey($second->id)->exists())->toBeFalse();

    // Clear read notifications leaves unread notifications untouched and never deletes another user's.
    $this->from(route('notifications.index'))
        ->delete(route('notifications.clear-read'))
        ->assertRedirect(route('notifications.index'));
    expect($user->notifications()->whereKey($first->id)->exists())->toBeFalse()
        ->and($otherUser->notifications()->count())->toBe(1);

    // Send test alert & sync due reminders.
    $this->from(route('notifications.index'))
        ->post(route('notifications.test'))
        ->assertRedirect(route('notifications.index'));
    $this->from(route('notifications.index'))
        ->post(route('notifications.sync-reminders'))
        ->assertRedirect(route('notifications.index'));

    expect($user->notifications()->count())->toBe(2);

    // Mark all read clears all unread notifications and reminders.
    $this->from(route('notifications.index'))
        ->patch(route('notifications.read-all'))
        ->assertRedirect(route('notifications.index'));

    expect($user->fresh()->unreadNotifications()->count())->toBe(0)
        ->and($otherUser->fresh()->unreadNotifications()->count())->toBe(1);
});
