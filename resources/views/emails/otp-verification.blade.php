<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>{{ $actionTitle }} · {{ $appName }}</title>
</head>
<body style="margin:0;padding:0;background-color:#f4f7fc;font-family:-apple-system,BlinkMacSystemFont,'Segoe UI',Roboto,Helvetica,Arial,sans-serif;color:#0f172a;">
    <table role="presentation" width="100%" cellspacing="0" cellpadding="0" style="padding:32px 16px;">
        <tr>
            <td align="center">
                <table role="presentation" width="100%" cellspacing="0" cellpadding="0" style="max-width:520px;background-color:#ffffff;border:1px solid #e2e8f0;border-radius:20px;overflow:hidden;">
                    <tr>
                        <td style="padding:28px 32px;background:linear-gradient(135deg,#1e3a8a,#4f46e5);color:#ffffff;">
                            <div style="font-size:12px;font-weight:700;letter-spacing:0.14em;text-transform:uppercase;opacity:0.85;">{{ $appName }} Security</div>
                            <h1 style="margin:8px 0 0;font-size:22px;line-height:1.3;font-weight:800;color:#ffffff;">{{ $actionTitle }}</h1>
                        </td>
                    </tr>
                    <tr>
                        <td style="padding:28px 32px;">
                            <p style="margin:0 0 14px;font-size:15px;line-height:1.6;color:#334155;">
                                Hello{{ $recipientName ? ' '.e($recipientName) : '' }},
                            </p>
                            <p style="margin:0 0 22px;font-size:15px;line-height:1.6;color:#475569;">
                                {{ $actionDescription }}
                            </p>
                            <div style="margin:0 0 22px;padding:20px;border-radius:14px;background-color:#f8fafc;border:1px dashed #93c5fd;text-align:center;">
                                <div style="font-size:11px;font-weight:700;letter-spacing:0.14em;text-transform:uppercase;color:#64748b;margin-bottom:8px;">Verification Code</div>
                                <div style="font-size:34px;font-weight:800;letter-spacing:0.28em;color:#1d4ed8;font-family:'Courier New',Courier,monospace;">{{ $otpCode }}</div>
                            </div>
                            <p style="margin:0 0 12px;font-size:13px;line-height:1.6;color:#64748b;">
                                This code expires in <strong>{{ $expiresInMinutes }} minutes</strong> and can only be used once.
                            </p>
                            <p style="margin:0;font-size:13px;line-height:1.6;color:#94a3b8;">
                                If you did not request this change, you can safely ignore this email.
                            </p>
                        </td>
                    </tr>
                </table>
            </td>
        </tr>
    </table>
</body>
</html>
