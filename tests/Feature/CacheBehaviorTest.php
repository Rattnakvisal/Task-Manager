<?php

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Cache;

uses(RefreshDatabase::class);

test('dynamic guest pages and API responses cannot be stored by browsers or shared caches', function () {
    foreach (['/dashboard', '/sign-in', '/api/mobile/ping', '/api/mobile/me'] as $url) {
        $this->getJson($url)
            ->assertHeader('Cache-Control', 'no-store, private');
    }
});

test('mobile preferences return fresh data after updates and stay private', function () {
    $user = User::factory()->create();
    $this->withToken($user->createToken('Cache test')->plainTextToken);

    $this->getJson('/api/mobile/preferences')
        ->assertOk()->assertJsonPath('preferences.theme', 'system')
        ->assertHeader('Cache-Control', 'no-store, private');
    $this->patchJson('/api/mobile/preferences', ['theme' => 'dark'])->assertOk();
    $this->getJson('/api/mobile/preferences')
        ->assertOk()->assertJsonPath('preferences.theme', 'dark')
        ->assertHeader('Cache-Control', 'no-store, private');
});

test('database cache survives a new cache manager and expires at its TTL', function () {
    $key = 'regression:'.bin2hex(random_bytes(8));
    $store = Cache::store('database');
    try {
        $store->put($key, 'saved', now()->addSeconds(60));
        Cache::forgetDriver('database');
        expect(Cache::store('database')->get($key))->toBe('saved');
        $this->travel(61)->seconds();
        expect(Cache::store('database')->get($key))->toBeNull();
    } finally {
        $this->travelBack();
        $store->forget($key);
    }
});
