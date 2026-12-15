<?php

use App\Mail\OtpVerificationMail;
use App\Models\OtpCode;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Mail;

uses(RefreshDatabase::class);

function latestSentOtpCode(): string
{
    $code = null;
    Mail::assertSent(OtpVerificationMail::class, function (OtpVerificationMail $mail) use (&$code) {
        $code = $mail->otpCode;

        return true;
    });

    expect($code)->toBeString()->toMatch('/^\d{6}$/');

    return $code;
}

test('resend mail transport sends formatted email payload via Resend HTTP API', function () {
    config()->set('services.resend.key', 're_test_secret_key');
    config()->set('services.resend.url', 'https://api.resend.com/emails');
    config()->set('mail.from.address', 'onboarding@resend.dev');
    config()->set('mail.from.name', 'WorkMind');

    Http::fake([
        'https://api.resend.com/emails' => Http::response(['id' => 'email_resend_123'], 200),
    ]);

    Mail::mailer('resend')->to('visal@example.com')->send(
        new OtpVerificationMail(otpCode: '482910', purpose: 'password_reset', expiresInMinutes: 10, recipientName: 'Visal'),
    );

    Http::assertSent(function ($request) {
        $body = $request->data();

        return $request->url() === 'https://api.resend.com/emails'
            && $request->hasHeader('Authorization', 'Bearer re_test_secret_key')
            && $body['to'] === ['visal@example.com']
            && str_contains($body['subject'], 'password reset code')
            && str_contains($body['html'], '482910')
            && str_contains($body['text'], '482910');
    });
});

test('missing Resend API key returns 503 without locking user in cooldown', function () {
    $user = User::factory()->create(['email' => 'visal@example.com']);
    config()->set('mail.default', 'resend');
    config()->set('services.resend.key', '');

    $this->postJson('/api/mobile/forgot-password/send-otp', [
        'email' => $user->email,
    ])->assertStatus(503)
        ->assertJsonPath('errors.email.0', 'Email delivery is not configured yet. Set RESEND_API_KEY in your .env file to send verification codes.');

    expect(OtpCode::count())->toBe(0);
});

test('website forgot password page renders cleanly without inline scripts and links from sign-in', function () {
    $this->app->detectEnvironment(fn () => 'production');

    $this->get(route('login'))
        ->assertOk()
        ->assertSee('Forgot password?')
        ->assertSee('href="/forgot-password"', false);

    $this->get(route('password.request'))
        ->assertOk()
        ->assertSee('Forgot password')
        ->assertSee('Send OTP code')
        ->assertDontSee('<script>', false);
});

test('website forgot password verifies OTP, enforces attempts and cooldown, and resets password', function () {
    Mail::fake();
    $user = User::factory()->create([
        'email' => 'member@example.com',
        'password' => 'OldPass!123',
    ]);
    $user->createToken('Mobile Pixel');

    // Non-existent email returns generic response without sending mail
    $this->post(route('password.otp.send'), ['email' => 'unknown@example.com'])
        ->assertRedirect(route('password.request', ['step' => 'verify']));
    Mail::assertNothingSent();

    // Real user triggers OTP email
    $this->post(route('password.otp.send'), ['email' => '  MEMBER@EXAMPLE.COM '])
        ->assertRedirect(route('password.request', ['step' => 'verify']))
        ->assertSessionHas('password_reset_step', 'verify');

    $code = latestSentOtpCode();
    $otpRecord = OtpCode::latest('id')->firstOrFail();
    expect($otpRecord->code_hash)->not->toBe($code);

    // Rapid resend hits 60s cooldown
    $this->post(route('password.otp.send'), ['email' => 'member@example.com'])
        ->assertSessionHasErrors('otp');

    // Wrong OTP increments attempts
    $this->post(route('password.otp.verify'), [
        'email' => 'member@example.com',
        'otp' => $code === '000000' ? '111111' : '000000',
    ])->assertSessionHasErrors('otp');
    expect($otpRecord->fresh()->attempts)->toBe(1);

    // Correct OTP verifies and advances to reset step
    $this->post(route('password.otp.verify'), [
        'email' => 'member@example.com',
        'otp' => $code,
    ])->assertRedirect(route('password.request', ['step' => 'reset']))
        ->assertSessionHas('password_reset_step', 'reset');

    $verifiedToken = (string) session('password_reset_token');
    expect($verifiedToken)->not->toBeEmpty();

    // Reset password using verified token
    $this->post(route('password.otp.reset'), [
        'email' => 'member@example.com',
        'otp_verification_token' => $verifiedToken,
        'password' => 'NewSecure!123',
        'password_confirmation' => 'NewSecure!123',
    ])->assertRedirect(route('login'))
        ->assertSessionHas('success');

    expect(Hash::check('NewSecure!123', $user->fresh()->password))->toBeTrue()
        ->and($user->tokens()->count())->toBe(0);

    // Token cannot be reused
    $this->post(route('password.otp.reset'), [
        'email' => 'member@example.com',
        'otp_verification_token' => $verifiedToken,
        'password' => 'Another!123',
        'password_confirmation' => 'Another!123',
    ])->assertSessionHasErrors('otp_verification_token');
});

test('mobile API forgot password verifies OTP, handles expiry and lockout, and resets password', function () {
    Mail::fake();
    $user = User::factory()->create([
        'email' => 'android@example.com',
        'password' => 'OldPass!123',
    ]);
    $user->createToken('Android Pixel');

    $this->postJson('/api/mobile/forgot-password/send-otp', [
        'email' => $user->email,
    ])->assertOk()->assertJsonStructure(['message', 'masked_email', 'expires_in', 'cooldown']);

    $code = latestSentOtpCode();

    // 5 wrong attempts lock the OTP
    $wrong = $code === '123456' ? '654321' : '123456';
    for ($i = 0; $i < 5; $i++) {
        $this->postJson('/api/mobile/forgot-password/verify-otp', [
            'email' => $user->email,
            'otp' => $wrong,
        ])->assertUnprocessable()->assertJsonValidationErrors('otp');
    }
    expect(OtpCode::latest('id')->first()->used_at)->not->toBeNull();

    // Wait past cooldown, request a new OTP, and verify it
    $this->travel(61)->seconds();
    Mail::fake();
    $this->postJson('/api/mobile/forgot-password/send-otp', [
        'email' => $user->email,
    ])->assertOk();
    $newCode = latestSentOtpCode();

    $token = $this->postJson('/api/mobile/forgot-password/verify-otp', [
        'email' => $user->email,
        'otp' => $newCode,
    ])->assertOk()->json('verification_token');

    $this->postJson('/api/mobile/forgot-password/reset', [
        'email' => $user->email,
        'otp_verification_token' => $token,
        'password' => 'ResetPass!123',
        'password_confirmation' => 'ResetPass!123',
    ])->assertOk();

    expect(Hash::check('ResetPass!123', $user->fresh()->password))->toBeTrue()
        ->and($user->tokens()->count())->toBe(0);

    // User can sign in with new password
    $this->postJson('/api/mobile/login', [
        'email' => $user->email,
        'password' => 'ResetPass!123',
        'device_name' => 'Pixel 9',
    ])->assertOk()->assertJsonStructure(['token', 'user']);
});

test('expired OTP is rejected on verify', function () {
    Mail::fake();
    $user = User::factory()->create(['email' => 'expired@example.com']);

    $this->postJson('/api/mobile/forgot-password/send-otp', ['email' => $user->email])->assertOk();
    $code = latestSentOtpCode();

    $this->travel(11)->minutes();
    $this->postJson('/api/mobile/forgot-password/verify-otp', [
        'email' => $user->email,
        'otp' => $code,
    ])->assertUnprocessable()->assertJsonValidationErrors('otp');
});

test('website and mobile require OTP when changing profile info, email, and password', function () {
    Mail::fake();
    $user = User::factory()->create([
        'email' => 'original@example.com',
        'password' => 'Current!123',
    ]);
    $user->profile()->create(['onboarding_completed_at' => now()]);

    // Web profile update fails without OTP token
    $this->actingAs($user)
        ->put(route('profile.update'), [
            'section' => 'personal',
            'name' => 'Blocked Name',
            'profile_sections' => ['work'],
        ])
        ->assertSessionHasErrors('otp_verification_token');
    expect($user->fresh()->name)->not->toBe('Blocked Name');

    // Web email change requires current password + OTP sent to NEW email
    $this->actingAs($user)->postJson(route('profile.otp.send'), [
        'purpose' => 'email_change',
        'new_email' => 'new-web@example.com',
        'current_password' => 'wrong',
    ])->assertUnprocessable()->assertJsonValidationErrors('current_password');

    $this->actingAs($user)->postJson(route('profile.otp.send'), [
        'purpose' => 'email_change',
        'new_email' => 'new-web@example.com',
        'current_password' => 'Current!123',
    ])->assertOk();
    Mail::assertSent(OtpVerificationMail::class, fn (OtpVerificationMail $mail) => $mail->hasTo('new-web@example.com'));
    $emailCode = latestSentOtpCode();

    $emailToken = $this->actingAs($user)->postJson(route('profile.otp.verify'), [
        'purpose' => 'email_change',
        'new_email' => 'new-web@example.com',
        'otp' => $emailCode,
    ])->assertOk()->json('verification_token');

    // Cannot swap new_email after OTP verified
    $this->actingAs($user)->put(route('profile.email.update'), [
        'new_email' => 'attacker@example.com',
        'current_password' => 'Current!123',
        'otp_verification_token' => $emailToken,
    ])->assertSessionHasErrors('otp_verification_token');

    $this->actingAs($user)->put(route('profile.email.update'), [
        'new_email' => 'new-web@example.com',
        'current_password' => 'Current!123',
        'otp_verification_token' => $emailToken,
    ])->assertRedirect(route('profile.edit').'#security');
    expect($user->fresh()->email)->toBe('new-web@example.com');

    // Mobile password change verifies OTP, updates password, and revokes other devices only
    app('auth')->forgetGuards();
    $currentMobileToken = $user->createToken('Current Phone')->plainTextToken;
    $otherMobileToken = $user->createToken('Old Tablet')->plainTextToken;

    Mail::fake();
    $sendPasswordOtpRes = $this->withToken($currentMobileToken)->postJson('/api/mobile/profile/otp/send', [
        'purpose' => 'password_change',
        'current_password' => 'Current!123',
    ]);
    expect($sendPasswordOtpRes->status())->toBe(200, $sendPasswordOtpRes->getContent());
    $passCode = latestSentOtpCode();

    $passToken = $this->withToken($currentMobileToken)->postJson('/api/mobile/profile/otp/verify', [
        'purpose' => 'password_change',
        'otp' => $passCode,
    ])->assertOk()->json('verification_token');

    $patchRes = $this->withToken($currentMobileToken)->patchJson('/api/mobile/profile/password', [
        'current_password' => 'Current!123',
        'password' => 'Updated!456',
        'password_confirmation' => 'Updated!456',
        'otp_verification_token' => $passToken,
    ]);
    expect($patchRes->status())->toBe(200, $patchRes->getContent());

    expect(Hash::check('Updated!456', $user->fresh()->password))->toBeTrue()
        ->and($user->tokens()->count())->toBe(1);

    app('auth')->forgetGuards();
    $meRes = $this->withToken($currentMobileToken)->getJson('/api/mobile/me');
    expect($meRes->status())->toBe(200, $meRes->getContent());
    app('auth')->forgetGuards();
    $this->withToken($otherMobileToken)->getJson('/api/mobile/me')->assertUnauthorized();
});
