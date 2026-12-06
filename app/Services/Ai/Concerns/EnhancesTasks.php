<?php

namespace App\Services\Ai\Concerns;

use Illuminate\Support\Facades\Log;

trait EnhancesTasks
{
    /**
     * Enhance and polish a task title and description into a clear, professional plan.
     */
    public function enhance(string $title, ?string $description = null, string $lang = 'en'): array
    {
        $apiKey = config('services.gemini.key');

        if (! empty($apiKey)) {
            $geminiResult = $this->callGeminiForEnhance($apiKey, $title, $description, $lang);
            if ($geminiResult !== null) {
                return $geminiResult;
            }
        }

        return $this->smartHeuristicEnhance($title, $description, $lang);
    }

    /**
     * Gemini API call for task enhancement
     */
    protected function callGeminiForEnhance(string $apiKey, string $title, ?string $description, string $lang): ?array
    {
        $models = $this->resolveGeminiModels();
        $langName = ($lang === 'km') ? 'Khmer' : 'English';

        $cleanTitle = $this->sanitizePromptText($title, 255);
        $cleanDescription = $this->sanitizePromptText($description, 2000);
        $workMindContext = self::WORKMIND_CONTEXT;

        $prompt = <<<PROMPT
You are a professional task strategist. Polish and enhance the following task title and description to make it professional, clear, and actionable with clear deliverables.
Respond in {$langName}.

{$workMindContext}

Input Title: "{$cleanTitle}"
Input Description: "{$cleanDescription}"

Respond ONLY with this JSON schema:
{
  "title": "Enhanced action-oriented title",
  "description": "Structured description with objectives and definition of done",
  "suggested_category": "Work" | "Personal" | "Urgent" | "Design" | "Dev" | "Study" | "Finance",
  "suggested_priority": "high" | "medium" | "low",
  "suggested_tags": ["tag1", "tag2"]
}
PROMPT;

        foreach ($models as $model) {
            $endpoint = "https://generativelanguage.googleapis.com/v1beta/models/{$model}:generateContent";
            try {
                $response = $this->geminiHttpClient($apiKey)->post($endpoint, [
                    'contents' => [
                        [
                            'parts' => [
                                ['text' => $prompt],
                            ],
                        ],
                    ],
                    'generationConfig' => [
                        'responseMimeType' => 'application/json',
                        ...$this->geminiGenerationConfig($model, 'low'),
                    ],
                ]);

                if ($response->successful()) {
                    $data = $response->json();
                    $content = $this->geminiReplyText($data['candidates'][0]['content']['parts'] ?? []);
                    $decoded = $this->parseGeminiJsonResponse($content);
                    if (is_array($decoded) && ! empty($decoded['title'])) {
                        $normalized = $this->normalizeEnhanceResult($decoded, $title, $lang, 'gemini', $data['modelVersion'] ?? $model);
                        if ($normalized !== null) {
                            return $normalized;
                        }
                    }
                } else {
                    $errorMsg = $response->json('error.message') ?? $response->body();
                    $errorSummary = mb_substr(strip_tags((string) $errorMsg), 0, 200);
                    Log::warning("Gemini task enhance API call failed with model {$model} (HTTP {$response->status()}): {$errorSummary}");
                }
            } catch (\Throwable $e) {
                Log::warning("Gemini task enhance API call failed with model {$model}: ".$e->getMessage());
            }
        }

        return null;
    }

    /**
     * Smart heuristic enhancement for titles and descriptions
     */
    protected function smartHeuristicEnhance(string $title, ?string $description, string $lang): array
    {
        $isKhmer = ($lang === 'km');
        $cleanTitle = $this->canonicalizeTechnologyNames(trim($title));

        $category = $this->detectCategory($cleanTitle);
        $priority = 'medium';

        if (preg_match('/(urgent|asap|critical|fix|bug|broken|error|បន្ទាន់|អាទិភាពខ្ពស់|សំខាន់|ប្រញាប់)/iu', $cleanTitle)) {
            $priority = 'high';
        } elseif (preg_match('/(read|later|someday|idea|optional|អាន|ស្វែងយល់|ទាប)/iu', $cleanTitle)) {
            $priority = 'low';
        }

        // Polish title casing and structure
        $polishedTitle = ucfirst($cleanTitle);
        if (! preg_match('/[.!?]$/', $polishedTitle)) {
            // Keep action title punchy without period
        }

        $enhancedDescription = $description;
        if (empty($enhancedDescription)) {
            $enhancedDescription = $isKhmer
                ? "🎯 គោលបំណង៖ សម្រេចកិច្ចការ {$cleanTitle} ដោយជោគជ័យ។\n\n📌 លទ្ធផលរំពឹងទុក៖\n- បញ្ចប់ជំហានដែលបានគ្រោងទុកឱ្យទាន់ពេល\n- ផ្ទៀងផ្ទាត់គុណភាព និងភាពត្រឹមត្រូវ\n- រាយការណ៍លទ្ធផល"
                : "🎯 Objective: Successfully complete {$cleanTitle}.\n\n📌 Deliverables & Definition of Done:\n- Core deliverables executed to high standard\n- Quality checked and verified\n- Status updated upon completion";
        }

        return [
            'success' => true,
            'source' => 'smart_heuristic',
            'title' => $polishedTitle,
            'description' => $enhancedDescription,
            'suggested_category' => $category,
            'suggested_priority' => $priority,
            'suggested_tags' => [strtolower($category)],
        ];
    }

    /**
     * Normalize model output for task enhancement so fields are safe, valid, and within limits.
     */
    protected function normalizeEnhanceResult(
        array $result,
        string $title,
        string $lang,
        string $source,
        ?string $model = null,
    ): ?array {
        $enhancedTitle = $this->canonicalizeTechnologyNames(trim(strip_tags((string) ($result['title'] ?? ''))));
        if ($enhancedTitle === '') {
            return null;
        }

        $allowedCategories = ['Work', 'Personal', 'Urgent', 'Design', 'Dev', 'Study', 'Finance'];
        $suggestedCategory = in_array($result['suggested_category'] ?? null, $allowedCategories, true)
            ? $result['suggested_category']
            : $this->detectCategory($enhancedTitle ?: $title);

        $suggestedPriority = in_array(strtolower($result['suggested_priority'] ?? ''), ['low', 'medium', 'high'], true)
            ? strtolower($result['suggested_priority'])
            : 'medium';

        $tags = collect($result['suggested_tags'] ?? [])
            ->filter(fn ($tag) => is_string($tag) && trim($tag) !== '')
            ->map(fn ($tag) => mb_substr(trim($tag), 0, 30))
            ->unique()
            ->take(5)
            ->values()
            ->all();

        return [
            'success' => true,
            'source' => $source,
            'model' => $model,
            'title' => mb_substr($enhancedTitle, 0, 255),
            'description' => mb_substr(trim(strip_tags((string) ($result['description'] ?? ''))), 0, 5000),
            'suggested_category' => $suggestedCategory,
            'suggested_priority' => $suggestedPriority,
            'suggested_tags' => $tags,
        ];
    }
}
