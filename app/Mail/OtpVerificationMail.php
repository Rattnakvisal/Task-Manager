<?php

namespace App\Mail;

use Illuminate\Bus\Queueable;
use Illuminate\Mail\Mailable;
use Illuminate\Mail\Mailables\Content;
use Illuminate\Mail\Mailables\Envelope;
use Illuminate\Queue\SerializesModels;

class OtpVerificationMail extends Mailable
{
    use Queueable, SerializesModels;

    public function __construct(
        public readonly string $otpCode,
        public readonly string $purpose,
        public readonly int $expiresInMinutes = 10,
        public readonly ?string $recipientName = null,
    ) {}

    public function envelope(): Envelope
    {
        $appName = (string) config('app.name', 'WorkMind');
        $subject = match ($this->purpose) {
            'password_reset' => "{$appName}: Your password reset code",
            'email_change' => "{$appName}: Confirm your new email address",
            'password_change' => "{$appName}: Confirm your password change",
            default => "{$appName}: Verify your profile update",
        };

        return new Envelope(subject: $subject);
    }

    public function content(): Content
    {
        return new Content(
            view: 'emails.otp-verification',
            text: 'emails.otp-verification-text',
            with: [
                'appName' => (string) config('app.name', 'WorkMind'),
                'otpCode' => $this->otpCode,
                'expiresInMinutes' => $this->expiresInMinutes,
                'recipientName' => $this->recipientName,
                'actionTitle' => $this->actionTitle(),
                'actionDescription' => $this->actionDescription(),
            ],
        );
    }

    private function actionTitle(): string
    {
        return match ($this->purpose) {
            'password_reset' => 'Reset your password',
            'email_change' => 'Verify your new email address',
            'password_change' => 'Confirm password change',
            default => 'Verify your information update',
        };
    }

    private function actionDescription(): string
    {
        return match ($this->purpose) {
            'password_reset' => 'Use this verification code to confirm your password reset request.',
            'email_change' => 'Enter this verification code to confirm updating your WorkMind sign-in email.',
            'password_change' => 'Enter this verification code to authorize updating your account password.',
            default => 'Enter this verification code to confirm saving changes to your account information.',
        };
    }
}
