<?php

use App\Models\Task;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;

uses(RefreshDatabase::class);

function mobileAiToken(User $user): string
{
    return $user->createToken('Android AI test', ['*'], now()->addDays(30))->plainTextToken;
}

test('mobile AI endpoints require sanctum authentication', function () {
    $this->postJson('/api/mobile/ai/chat', ['message' => 'standup'])->assertUnauthorized();
    $this->getJson('/api/mobile/ai/chat/history')->assertUnauthorized();
    $this->postJson('/api/mobile/ai/breakdown', ['title' => 'Test'])->assertUnauthorized();
    $this->postJson('/api/mobile/ai/analyze', ['title' => 'Test'])->assertUnauthorized();
    $this->postJson('/api/mobile/ai/parse-nlp', ['text' => 'Test'])->assertUnauthorized();
    $this->getJson('/api/mobile/ai/standup-brief')->assertUnauthorized();
});

test('mobile Nova AI chat generates stateless draft, confirms idempotently, shares history with web, and supports undo', function () {
    config(['services.gemini.key' => null]);
    $user = User::factory()->create();
    $token = mobileAiToken($user);

    // 1. Mobile sends chat command -> generates persisted draft without PHP session
    $chat = $this->withToken($token)->postJson('/api/mobile/ai/chat', [
        'message' => 'create task: Launch mobile Nova AI #Dev !high by tomorrow',
        'lang' => 'en',
    ])->assertOk();
    expect($chat->json('reply'))->toBeString()->not->toBeEmpty()
        ->and($chat->json('reply'))->toBe($chat->json('message'));

    $draftId = $chat->json('action_data.draft_id');
    expect($chat->json('action_type'))->toBe('task_draft')
        ->and($draftId)->not->toBeEmpty();

    // 2. Shared history is immediately visible on both Mobile and Web
    $this->withToken($token)->getJson('/api/mobile/ai/chat/history')
        ->assertOk()
        ->assertJsonCount(2, 'history');

    $this->flushHeaders();
    $this->actingAs($user, 'web')->getJson(route('tasks.ai.chat.history'))
        ->assertOk()
        ->assertJsonCount(2, 'history');

    // 3. Mobile confirms the draft statelessly -> creates task idempotently
    $confirm = $this->withToken($token)
        ->postJson("/api/mobile/ai/drafts/{$draftId}/confirm")
        ->assertOk()
        ->assertJsonPath('action_type', 'task_created');

    $taskId = $confirm->json('action_data.task_id');
    $this->assertDatabaseHas('tasks', ['id' => $taskId, 'user_id' => $user->id]);

    // Retrying confirm returns the exact same task
    $this->withToken($token)
        ->postJson("/api/mobile/ai/drafts/{$draftId}/confirm")
        ->assertOk()
        ->assertJsonPath('action_data.task_id', $taskId);

    expect(Task::where('user_id', $user->id)->count())->toBe(1);

    // 4. Mobile can undo the AI-created task
    $this->withToken($token)
        ->deleteJson("/api/mobile/ai/tasks/{$taskId}/undo")
        ->assertOk()
        ->assertJsonPath('success', true);

    $this->assertDatabaseMissing('tasks', ['id' => $taskId]);
});

test('draft created on web can be confirmed from mobile', function () {
    config(['services.gemini.key' => null]);
    $user = User::factory()->create();
    $token = mobileAiToken($user);

    $webDraft = $this->actingAs($user)->postJson(route('tasks.ai.chat'), [
        'message' => 'create task: Sync draft across devices #Work',
        'lang' => 'en',
    ])->assertOk();

    $draftId = $webDraft->json('action_data.draft_id');

    $this->withToken($token)
        ->postJson("/api/mobile/ai/drafts/{$draftId}/confirm")
        ->assertOk()
        ->assertJsonPath('action_type', 'task_created');

    $this->assertDatabaseHas('tasks', [
        'user_id' => $user->id,
        'ai_request_id' => $draftId,
    ]);
});

test('mobile AI analyze, parse-nlp, standup-brief, and existing task breakdown enforce ownership', function () {
    config(['services.gemini.key' => null]);
    $user = User::factory()->create();
    $other = User::factory()->create();
    $ownTask = $user->tasks()->create(['title' => 'Build REST API', 'priority' => 'high', 'status' => 'pending']);
    $foreignTask = $other->tasks()->create(['title' => 'Private task', 'priority' => 'low', 'status' => 'pending']);
    $token = mobileAiToken($user);

    $this->withToken($token)
        ->postJson('/api/mobile/ai/parse-nlp', ['text' => 'Fix login auth !high #Dev'])
        ->assertOk()
        ->assertJsonPath('parsed.priority', 'high')
        ->assertJsonPath('parsed.category', 'Dev');

    $this->withToken($token)
        ->postJson('/api/mobile/ai/analyze', ['title' => 'Deploy Laravel to production', 'lang' => 'en'])
        ->assertOk()
        ->assertJsonPath('success', true)
        ->assertJsonStructure(['subtasks', 'suggested_category', 'suggested_priority']);

    $this->withToken($token)
        ->getJson('/api/mobile/ai/standup-brief?lang=km')
        ->assertOk()
        ->assertJsonPath('success', true)
        ->assertJsonStructure(['brief' => ['headline', 'summary', 'action_recommendation']]);

    $this->withToken($token)
        ->postJson("/api/mobile/ai/tasks/{$ownTask->id}/breakdown", ['lang' => 'en'])
        ->assertOk()
        ->assertJsonPath('success', true);

    expect($ownTask->fresh()->subtasks_count)->toBeGreaterThan(0);

    $this->withToken($token)
        ->postJson("/api/mobile/ai/tasks/{$foreignTask->id}/breakdown", ['lang' => 'en'])
        ->assertNotFound();
});
