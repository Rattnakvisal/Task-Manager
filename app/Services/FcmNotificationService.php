<?php

namespace App\Services;

use App\Models\DeviceToken;
use App\Models\User;
use Illuminate\Http\Client\PendingRequest;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use Throwable;

class FcmNotificationService
{
    private ?array $resolvedCredentials = null;

    private bool $credentialsResolved = false;

    private ?string $instanceAccessToken = null;

    public function isConfigured(): bool
    {
        return $this->credentials() !== null;
    }

    /**
     * Send an FCM HTTP v1 push notification to all registered devices for a user.
     *
     * @param  array<string, scalar|null>  $data
     * @return array{configured: bool, device_count: int, sent: int, failed: int, removed: int}
     */
    public function sendToUser(
        User $user,
        string $title,
        string $body,
        array $data = [],
        ?string $excludeToken = null,
        ?string $onlyToken = null,
    ): array {
        $tokens = $user->deviceTokens()
            ->when($onlyToken !== null, fn ($query) => $query->where('token', $onlyToken))
            ->when(
                $excludeToken !== null && trim($excludeToken) !== '',
                fn ($query) => $query->where('token', '!=', trim($excludeToken)),
            )
            ->get();

        $configured = $this->isConfigured();
        if ($tokens->isEmpty() || ! $configured) {
            return [
                'configured' => $configured,
                'device_count' => $tokens->count(),
                'sent' => 0,
                'failed' => 0,
                'removed' => 0,
            ];
        }

        $credentials = $this->credentials();
        $accessToken = $this->getAccessToken($credentials);
        if (! $accessToken) {
            return [
                'configured' => true,
                'device_count' => $tokens->count(),
                'sent' => 0,
                'failed' => $tokens->count(),
                'removed' => 0,
            ];
        }

        $sent = 0;
        $failed = 0;
        $removed = 0;

        foreach ($tokens as $deviceToken) {
            $result = $this->sendToToken(
                $accessToken,
                $credentials['project_id'],
                $deviceToken,
                $title,
                $body,
                $data,
            );

            match ($result) {
                'sent' => $sent++,
                'removed' => $removed++,
                default => $failed++,
            };
        }

        return [
            'configured' => true,
            'device_count' => $tokens->count(),
            'sent' => $sent,
            'failed' => $failed,
            'removed' => $removed,
        ];
    }

    /**
     * @param  array<string, scalar|null>  $data
     */
    private function sendToToken(
        string $accessToken,
        string $projectId,
        DeviceToken $deviceToken,
        string $title,
        string $body,
        array $data,
    ): string {
        $stringData = [];
        foreach ($data as $key => $value) {
            $stringData[(string) $key] = $value === null ? '' : (string) $value;
        }

        $payload = [
            'message' => [
                'token' => $deviceToken->token,
                'notification' => [
                    'title' => $title,
                    'body' => $body,
                ],
                'data' => $stringData,
                'android' => [
                    'priority' => 'HIGH',
                    'notification' => [
                        'channel_id' => 'workmind_realtime_alerts',
                        'sound' => 'default',
                        'click_action' => 'FLUTTER_NOTIFICATION_CLICK',
                    ],
                ],
            ],
        ];

        try {
            $response = $this->googleHttpClient()
                ->withToken($accessToken)
                ->acceptJson()
                ->timeout(8)
                ->post("https://fcm.googleapis.com/v1/projects/{$projectId}/messages:send", $payload);

            if ($response->successful()) {
                return 'sent';
            }

            $error = $response->json('error');
            $errorCode = collect(data_get($error, 'details', []))->pluck('errorCode')->filter()->first()
                ?? data_get($error, 'status');

            if ($errorCode === 'UNREGISTERED') {
                $deviceToken->delete();

                return 'removed';
            }

            Log::warning('FCM push delivery failed.', [
                'status' => $response->status(),
                'error' => $errorCode,
                'device_token_id' => $deviceToken->id,
            ]);

            return 'failed';
        } catch (Throwable $exception) {
            Log::warning('FCM push request threw exception.', [
                'message' => $exception->getMessage(),
                'device_token_id' => $deviceToken->id,
            ]);

            return 'failed';
        }
    }

    /**
     * @return array{project_id: string, client_email: string, private_key: string}|null
     */
    private function credentials(): ?array
    {
        if ($this->credentialsResolved) {
            return $this->resolvedCredentials;
        }

        $this->credentialsResolved = true;
        $config = config('services.fcm', []);
        $decoded = null;

        $rawJson = $config['credentials_json'] ?? null;
        if (is_string($rawJson) && trim($rawJson) !== '') {
            $parsed = json_decode($rawJson, true);
            if (is_array($parsed)) {
                $decoded = $parsed;
            }
        }

        $inlineProjectId = trim((string) ($config['project_id'] ?? ''));
        $inlineClientEmail = trim((string) ($config['client_email'] ?? ''));
        $inlinePrivateKey = str_replace('\n', "\n", trim((string) ($config['private_key'] ?? '')));

        if ($decoded === null && $inlineProjectId !== '' && $inlineClientEmail !== '' && $inlinePrivateKey !== '') {
            $decoded = [
                'project_id' => $inlineProjectId,
                'client_email' => $inlineClientEmail,
                'private_key' => $inlinePrivateKey,
            ];
        }

        if ($decoded === null) {
            $path = $config['credentials_path'] ?? null;
            if (is_string($path) && trim($path) !== '') {
                $candidate = is_file($path) ? $path : base_path($path);
                if (is_file($candidate)) {
                    $contents = file_get_contents($candidate);
                    $parsed = is_string($contents) ? json_decode($contents, true) : null;
                    if (is_array($parsed)) {
                        $decoded = $parsed;
                    }
                }
            }
        }

        $projectId = trim((string) ($decoded['project_id'] ?? $inlineProjectId));
        $clientEmail = trim((string) ($decoded['client_email'] ?? $inlineClientEmail));
        $privateKey = (string) ($decoded['private_key'] ?? $inlinePrivateKey);
        $privateKey = str_replace('\n', "\n", trim($privateKey));

        if ($projectId === '' || $clientEmail === '' || $privateKey === '') {
            $this->resolvedCredentials = null;

            return null;
        }

        $this->resolvedCredentials = [
            'project_id' => $projectId,
            'client_email' => $clientEmail,
            'private_key' => $privateKey,
        ];

        return $this->resolvedCredentials;
    }

    /**
     * @param  array{project_id: string, client_email: string, private_key: string}  $credentials
     */
    private function getAccessToken(array $credentials): ?string
    {
        if ($this->instanceAccessToken !== null) {
            return $this->instanceAccessToken;
        }

        $cacheKey = 'fcm_oauth_token_'.sha1($credentials['project_id'].'|'.$credentials['client_email']);
        $cached = Cache::get($cacheKey);
        if (is_string($cached) && $cached !== '') {
            $this->instanceAccessToken = $cached;

            return $cached;
        }

        $jwt = $this->buildSignedJwt($credentials);
        if ($jwt === null) {
            return null;
        }

        try {
            $response = $this->googleHttpClient()
                ->asForm()
                ->acceptJson()
                ->timeout(8)
                ->post('https://oauth2.googleapis.com/token', [
                    'grant_type' => 'urn:ietf:params:oauth:grant-type:jwt-bearer',
                    'assertion' => $jwt,
                ]);

            if (! $response->successful()) {
                Log::warning('Failed to obtain FCM OAuth2 access token.', [
                    'status' => $response->status(),
                ]);

                return null;
            }

            $token = $response->json('access_token');
            if (! is_string($token) || $token === '') {
                return null;
            }

            $expiresIn = max(60, (int) ($response->json('expires_in') ?? 3600) - 120);
            Cache::put($cacheKey, $token, now()->addSeconds($expiresIn));
            $this->instanceAccessToken = $token;

            return $token;
        } catch (Throwable $exception) {
            Log::warning('FCM OAuth2 token request threw exception.', [
                'message' => $exception->getMessage(),
            ]);

            return null;
        }
    }

    /**
     * @param  array{project_id: string, client_email: string, private_key: string}  $credentials
     */
    private function buildSignedJwt(array $credentials): ?string
    {
        $now = time();
        $header = $this->base64UrlEncode(json_encode([
            'alg' => 'RS256',
            'typ' => 'JWT',
        ]));
        $claims = $this->base64UrlEncode(json_encode([
            'iss' => $credentials['client_email'],
            'scope' => 'https://www.googleapis.com/auth/firebase.messaging',
            'aud' => 'https://oauth2.googleapis.com/token',
            'iat' => $now,
            'exp' => $now + 3600,
        ]));

        $signingInput = "{$header}.{$claims}";
        $privateKey = openssl_pkey_get_private($credentials['private_key']);
        if ($privateKey === false) {
            Log::warning('Configured Firebase service account private_key is invalid.');

            return null;
        }

        $signature = '';
        $signed = openssl_sign($signingInput, $signature, $privateKey, OPENSSL_ALGO_SHA256);
        if (! $signed) {
            Log::warning('Failed to sign Firebase service account JWT.');

            return null;
        }

        return "{$signingInput}.".$this->base64UrlEncode($signature);
    }

    private function base64UrlEncode(string $value): string
    {
        return rtrim(strtr(base64_encode($value), '+/', '-_'), '=');
    }

    /**
     * Build a TLS-verified HTTP client, falling back to an explicit local CA
     * bundle when Windows PHP has no curl.cainfo configured.
     */
    private function googleHttpClient(): PendingRequest
    {
        $client = Http::timeout(8);
        $configuredBundle = config('services.fcm.ca_bundle') ?: config('services.gemini.ca_bundle');
        $bundleCandidates = array_filter([
            is_string($configuredBundle) ? trim($configuredBundle) : null,
            ini_get('curl.cainfo') ?: null,
            ini_get('openssl.cafile') ?: null,
            PHP_OS_FAMILY === 'Windows' ? 'C:/Program Files/Git/usr/ssl/certs/ca-bundle.crt' : null,
        ]);

        foreach ($bundleCandidates as $bundlePath) {
            if (is_file($bundlePath)) {
                return $client->withOptions(['verify' => $bundlePath]);
            }
        }

        return $client;
    }
}
