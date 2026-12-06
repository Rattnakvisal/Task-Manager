<?php

namespace App\Services\Ai\Concerns;

use Illuminate\Http\Client\PendingRequest;
use Illuminate\Support\Facades\Http;

trait CallsGemini
{
    /**
     * Sanitize user input before interpolating into prompt strings to prevent prompt injection and delimiter breakout.
     */
    protected function sanitizePromptText(?string $text, int $maxLength = 1000): string
    {
        if ($text === null) {
            return '';
        }

        // Remove non-printable and ASCII control characters while keeping standard UTF-8 (Khmer, English, etc.)
        $clean = preg_replace('/[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]/u', '', $text);
        $clean = trim($clean ?? '');

        // Escape double quotes and backslashes so user data cannot break out of string delimiters in prompts
        $clean = str_replace(['\\', '"'], ['\\\\', '\"'], $clean);

        return mb_substr($clean, 0, $maxLength);
    }

    /**
     * Safely parse JSON from Gemini response, stripping any surrounding markdown code fences or conversational text.
     */
    protected function parseGeminiJsonResponse(?string $content): ?array
    {
        if (empty($content)) {
            return null;
        }

        $text = trim($content);

        // Strip markdown code fences if present (e.g. ```json ... ```)
        if (preg_match('/```(?:json)?\s*([\s\S]*?)\s*```/i', $text, $matches)) {
            $text = trim($matches[1]);
        }

        // Try direct JSON decode
        $decoded = json_decode($text, true);
        if (is_array($decoded)) {
            return $decoded;
        }

        // If surrounded by extra text, extract outermost JSON object { ... }
        $start = strpos($text, '{');
        $end = strrpos($text, '}');
        if ($start !== false && $end !== false && $end > $start) {
            $jsonCandidate = substr($text, $start, $end - $start + 1);
            $decoded = json_decode($jsonCandidate, true);
            if (is_array($decoded)) {
                return $decoded;
            }
        }

        return null;
    }

    /**
     * Build a verified Gemini client, using an explicit CA bundle only when PHP
     * has no CA store configured. Never disable TLS certificate verification.
     */
    protected function geminiHttpClient(string $apiKey): PendingRequest
    {
        $client = Http::withHeaders([
            'x-goog-api-key' => $apiKey,
        ])->timeout(12);

        $configuredBundle = config('services.gemini.ca_bundle');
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

    public function configuredGeminiModel(): string
    {
        $configured = config('services.gemini.model');

        return is_string($configured) && trim($configured) !== '' ? trim($configured) : self::DEFAULT_GEMINI_MODEL;
    }

    protected function resolveGeminiModels(): array
    {
        return array_values(array_unique([$this->configuredGeminiModel(), 'gemini-3.8-flash', 'gemini-3.5-flash-lite']));
    }

    protected function geminiGenerationConfig(string $model, string $thinkingLevel): array
    {
        $config = ['maxOutputTokens' => 4096];
        if (str_starts_with($model, 'gemini-4-')) {
            $config['thinkingConfig'] = ['thinkingLevel' => $thinkingLevel];
        }

        return $config;
    }

    protected function geminiReplyText(array $parts): string
    {
        $text = '';
        foreach ($parts as $part) {
            if (empty($part['thought']) && is_string($part['text'] ?? null)) {
                $text .= $part['text'];
            }
        }

        return trim($text);
    }
}
