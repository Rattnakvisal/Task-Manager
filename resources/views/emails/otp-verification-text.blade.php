{{ $appName }} Security - {{ $actionTitle }}

Hello{{ $recipientName ? ' '.$recipientName : '' }},

{{ $actionDescription }}

Verification Code: {{ $otpCode }}

This code expires in {{ $expiresInMinutes }} minutes and can only be used once.
If you did not request this change, you can safely ignore this email.
