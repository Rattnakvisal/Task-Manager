<?php

use App\Mail\OtpVerificationMail;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Mail;
use Laravel\Sanctum\Sanctum;

uses(RefreshDatabase::class);

function webProfileOtpToken(mixed $testCase, User $user): string
{
    Mail::fake();
    $testCase->travel(61)->seconds();
    $testCase->actingAs($user)
        ->postJson(route('profile.otp.send'), ['purpose' => 'profile_update'])
        ->assertOk();

    $code = null;
    Mail::assertSent(OtpVerificationMail::class, function (OtpVerificationMail $mail) use (&$code) {
        $code = $mail->otpCode;

        return true;
    });

    return (string) $testCase->actingAs($user)
        ->postJson(route('profile.otp.verify'), [
            'purpose' => 'profile_update',
            'otp' => $code,
        ])
        ->assertOk()
        ->json('verification_token');
}

test('guests cannot access or update a profile', function () {
    $this->get(route('profile.edit'))->assertRedirect(route('login'));
    $this->put(route('profile.update'), ['name' => 'Guest'])->assertRedirect(route('login'));
});

test('authenticated user can view the connected profile sections without a phone field', function () {
    $user = User::factory()->create(['name' => 'Sok Dara']);

    $this->actingAs($user)
        ->get(route('profile.edit'))
        ->assertOk()
        ->assertSee('Your personal workspace identity')
        ->assertSee('Personal information')
        ->assertSee('Work information')
        ->assertSee('Study information')
        ->assertSee('Skills and other information')
        ->assertSee('My Profile')
        ->assertSee('Glossy Blue Checklist App Icon.png')
        ->assertDontSee('name="phone"', false);
});

test('authenticated user can save personal work study and other information with otp', function () {
    $user = User::factory()->create(['name' => 'Old Name']);

    $this->actingAs($user)
        ->put(route('profile.update'), [
            'section' => 'personal',
            'otp_verification_token' => webProfileOtpToken($this, $user),
            'name' => 'Sok Dara',
            'headline' => 'Product designer and lifelong learner',
            'bio' => 'I design useful digital products and study business.',
            'city' => 'Phnom Penh',
            'country' => 'Cambodia',
            'profile_sections' => ['work', 'study', 'other'],
        ])
        ->assertRedirect(route('profile.edit').'#personal')
        ->assertSessionHas('success');

    $this->actingAs($user)
        ->put(route('profile.update'), [
            'section' => 'work',
            'otp_verification_token' => webProfileOtpToken($this, $user),
            'work_status' => 'employed',
            'job_title' => 'Product Designer',
            'company' => 'WorkMind Studio',
            'industry' => 'Technology',
        ])
        ->assertRedirect(route('profile.edit').'#work')
        ->assertSessionHas('success');

    $this->actingAs($user)
        ->put(route('profile.update'), [
            'section' => 'study',
            'otp_verification_token' => webProfileOtpToken($this, $user),
            'study_status' => 'self_learning',
            'education_level' => 'bachelor',
            'institution' => 'Royal University of Phnom Penh',
            'field_of_study' => 'Business Administration',
        ])
        ->assertRedirect(route('profile.edit').'#study')
        ->assertSessionHas('success');

    $this->actingAs($user)
        ->put(route('profile.update'), [
            'section' => 'other',
            'otp_verification_token' => webProfileOtpToken($this, $user),
            'skills' => "Figma, Communication, Figma\nProduct strategy",
            'interests' => 'AI, Business, Personal growth',
            'website' => 'https://example.com/portfolio',
        ])
        ->assertRedirect(route('profile.edit').'#other')
        ->assertSessionHas('success');

    expect($user->fresh()->name)->toBe('Sok Dara')
        ->and($user->profile()->first()->skills)->toBe(['Figma', 'Communication', 'Product strategy'])
        ->and($user->profile()->first()->interests)->toBe(['AI', 'Business', 'Personal growth']);

    $this->assertDatabaseHas('user_profiles', [
        'user_id' => $user->id,
        'job_title' => 'Product Designer',
        'field_of_study' => 'Business Administration',
        'website' => 'https://example.com/portfolio',
    ]);

    $this->actingAs($user)
        ->get(route('profile.edit'))
        ->assertOk()
        ->assertSee('Profile Snapshot')
        ->assertSee('Product Designer @ WorkMind Studio')
        ->assertSee('Product Designer')
        ->assertSee('Business Administration')
        ->assertSee('Figma, Communication, Product strategy');
});

test('saving one profile section does not change information in other sections', function () {
    $user = User::factory()->create();
    $user->profile()->create([
        'profile_sections' => ['work', 'study', 'other'],
        'study_status' => 'student',
        'field_of_study' => 'Computer Science',
        'skills' => ['PHP'],
    ]);

    $this->actingAs($user)
        ->put(route('profile.update'), [
            'section' => 'work',
            'otp_verification_token' => webProfileOtpToken($this, $user),
            'work_status' => 'employed',
            'job_title' => 'Developer',
            'study_status' => 'graduated',
            'field_of_study' => 'Should be ignored',
            'skills' => 'Should be ignored',
        ])
        ->assertRedirect(route('profile.edit').'#work');

    $profile = $user->profile()->first();
    expect($profile->job_title)->toBe('Developer')
        ->and($profile->study_status)->toBe('student')
        ->and($profile->field_of_study)->toBe('Computer Science')
        ->and($profile->skills)->toBe(['PHP']);
});

test('profile validates only the selected section', function () {
    $user = User::factory()->create();
    $user->profile()->create(['profile_sections' => ['work', 'study', 'other']]);
    $token = webProfileOtpToken($this, $user);

    $this->actingAs($user)
        ->from(route('profile.edit').'#work')
        ->put(route('profile.update'), [
            'section' => 'work',
            'otp_verification_token' => $token,
            'work_status' => 'unknown',
            'study_status' => 'unknown-but-not-selected',
        ])
        ->assertRedirect(route('profile.edit').'#work')
        ->assertSessionHasErrors(['work_status'])
        ->assertSessionDoesntHaveErrors(['study_status']);

    $this->actingAs($user)
        ->put(route('profile.update'), [
            'section' => 'study',
            'otp_verification_token' => $token,
            'study_status' => 'unknown',
            'education_level' => 'unknown',
        ])
        ->assertRedirect(route('profile.edit').'#study')
        ->assertSessionHasErrors(['study_status', 'education_level']);

    $this->actingAs($user)
        ->put(route('profile.update'), [
            'section' => 'other',
            'otp_verification_token' => $token,
            'website' => 'not-a-url',
        ])
        ->assertRedirect(route('profile.edit').'#other')
        ->assertSessionHasErrors(['website']);

    $this->assertDatabaseHas('user_profiles', [
        'user_id' => $user->id,
        'work_status' => null,
        'study_status' => null,
        'website' => null,
    ]);
});

test('users can choose multiple profile areas and unselected tabs stay hidden', function () {
    $user = User::factory()->create();

    $this->actingAs($user)
        ->put(route('profile.update'), [
            'section' => 'personal',
            'otp_verification_token' => webProfileOtpToken($this, $user),
            'name' => $user->name,
            'profile_sections' => ['work', 'study'],
        ])
        ->assertRedirect(route('profile.edit').'#personal');

    expect($user->profile()->first()->profile_sections)->toBe(['work', 'study']);

    $response = $this->actingAs($user)->get(route('profile.edit'));
    $response->assertOk()
        ->assertSee('name="profile_sections[]" value="work"', false)
        ->assertSee('name="profile_sections[]" value="study"', false)
        ->assertSee('data-profile-tab="other"', false);

    expect($response->getContent())->toMatch('/data-profile-tab="work"[^>]+class="profile-tab inline-flex/')
        ->toMatch('/data-profile-tab="study"[^>]+class="profile-tab inline-flex/')
        ->toMatch('/data-profile-tab="other"[^>]+class="profile-tab hidden/');
});

test('web users can upload, view, and remove a profile photo', function () {
    $user = User::factory()->create(['name' => 'Sreyneang Chan']);
    $png = base64_decode('iVBORw0KGgoAAAANSUhEUgAAAAQAAAAECAYAAACp8Z5+AAAADklEQVR4AWP4z8DwHwAFAAH/iZk9HQAAAABJRU5ErkJggg==');
    $file = UploadedFile::fake()->createWithContent('avatar.png', $png);

    $this->actingAs($user)
        ->post(route('profile.avatar.update'), [
            'avatar' => $file,
        ])
        ->assertRedirect(route('profile.edit'))
        ->assertSessionHas('success');

    $avatarData = $user->profile()->first()?->avatar_data;
    expect($avatarData)->toBeString()->toStartWith('data:image/');

    $this->actingAs($user)
        ->get(route('profile.edit'))
        ->assertOk()
        ->assertSee('Change photo')
        ->assertSee($avatarData, false);

    $this->actingAs($user)
        ->delete(route('profile.avatar.destroy'))
        ->assertRedirect(route('profile.edit'))
        ->assertSessionHas('success');

    expect($user->profile()->first()?->avatar_data)->toBeNull();
});

test('mobile users can upload, sync, and remove a profile photo via API', function () {
    $user = User::factory()->create(['name' => 'Mobile Member']);
    Sanctum::actingAs($user);

    $pngDataUri = 'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAQAAAAECAYAAACp8Z5+AAAADklEQVR4AWP4z8DwHwAFAAH/iZk9HQAAAABJRU5ErkJggg==';

    $this->postJson('/api/mobile/profile/avatar', [
        'avatar_data' => $pngDataUri,
    ])->assertOk()
        ->assertJsonPath('message', 'Profile photo updated.');

    $avatarUrl = $this->getJson('/api/mobile/me')
        ->assertOk()
        ->json('user.profile.avatar_url');

    expect($avatarUrl)->toBeString()->toStartWith('data:image/');

    $this->postJson('/api/mobile/profile/avatar', [
        'avatar_data' => 'data:image/svg+xml;base64,'.base64_encode('<svg></svg>'),
    ])->assertStatus(422);

    expect($user->profile()->first()?->avatar_data)->toBe($avatarUrl);

    $this->actingAs($user, 'web')->get(route('profile.edit'))
        ->assertOk()
        ->assertSee($avatarUrl, false);

    Sanctum::actingAs($user);
    $this->deleteJson('/api/mobile/profile/avatar')
        ->assertOk()
        ->assertJsonPath('user.profile.avatar_url', null);

    expect($user->profile()->first()?->avatar_data)->toBeNull();
});

test('profile photo routes require authentication', function () {
    $this->postJson('/api/mobile/profile/avatar')->assertUnauthorized();
    $this->deleteJson('/api/mobile/profile/avatar')->assertUnauthorized();
    $this->post(route('profile.avatar.update'))->assertRedirect(route('login'));
    $this->delete(route('profile.avatar.destroy'))->assertRedirect(route('login'));
});

test('mobile photo replacement only updates the signed-in account', function () {
    $owner = User::factory()->create();
    $other = User::factory()->create();
    $oldPhoto = 'data:image/png;base64,'.base64_encode('previous photo');
    $owner->profile()->create(['avatar_data' => $oldPhoto, 'headline' => 'Keep my headline']);
    $other->profile()->create(['avatar_data' => $oldPhoto]);
    Sanctum::actingAs($owner);

    $png = base64_decode('iVBORw0KGgoAAAANSUhEUgAAAAQAAAAECAYAAACp8Z5+AAAADklEQVR4AWP4z8DwHwAFAAH/iZk9HQAAAABJRU5ErkJggg==');
    $photo = $this->postJson('/api/mobile/profile/avatar', [
        'avatar' => UploadedFile::fake()->createWithContent('replacement.png', $png),
        'user_id' => $other->id,
    ])->assertOk()->json('user.profile.avatar_url');

    expect($photo)->toStartWith('data:image/')->not->toBe($oldPhoto);
    expect($owner->profile()->first()->headline)->toBe('Keep my headline');
    expect($other->profile()->first()->avatar_data)->toBe($oldPhoto);

    $this->deleteJson('/api/mobile/profile/avatar')->assertOk();
    expect($owner->profile()->first()->avatar_data)->toBeNull();
    expect($other->profile()->first()->avatar_data)->toBe($oldPhoto);
});
