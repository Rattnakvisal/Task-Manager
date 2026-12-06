<?php

namespace App\Services\Ai\Concerns;

use App\Models\User;
use Illuminate\Support\Facades\Log;

trait RequestsGeminiPlans
{
    /**
     * Gemini API integration for generating subtasks
     */
    protected function callGeminiForBreakdown(
        string $apiKey,
        string $title,
        ?string $description,
        ?string $category,
        string $lang,
        string $planType,
        ?User $user = null,
    ): ?array {
        $models = $this->resolveGeminiModels();

        $langName = ($lang === 'km') ? 'Khmer' : 'English';

        $cleanTitle = $this->sanitizePromptText($title, 255);
        $cleanDescription = $this->sanitizePromptText($description, 2000);
        $cleanCategory = $this->sanitizePromptText($category, 50);
        $planningProfile = $this->planningPreferenceContext($user);
        $workMindContext = self::WORKMIND_CONTEXT;

        $prompt = <<<PROMPT
You are Nova, an expert planning assistant for work, study, projects, and personal goals.
Turn the user's task title or topic into 4 to 7 ordered, specific, and immediately actionable steps.
Respond in {$langName} language.

{$workMindContext}

Task title or topic: "{$cleanTitle}"
User context or desired result: "{$cleanDescription}"
Category: "{$cleanCategory}"
Requested plan type: "{$planType}" (auto means infer the best type)
User planning profile: {$planningProfile}

Quality requirements:
- First identify whether this is an action task, learning roadmap, project plan, or personal goal.
- Adapt the plan length to complexity: 3 steps for a simple action, 4-5 for normal work, and 6-7 for a complex project. Never add filler steps.
- For a learning topic, progress from foundations to hands-on practice and a knowledge check.
- For a project, progress from scope to execution, verification, and delivery.
- Every step must start with a clear action verb and produce a concrete result or checkpoint.
- Use the user's specific subject in the steps; avoid generic phrases such as "do the task".
- Apply accurate domain knowledge for technology, business, design, study, writing, health, finance, career, and personal tasks.
- Correct obvious product-name spelling while preserving the user's intent.
- Never invent credentials, private data, legal facts, medical diagnoses, or financial guarantees.
- Give realistic time estimates and keep the full plan practical for one user.

You MUST respond strictly with a valid JSON object in this exact schema:
{
  "plan_type": "task" | "learning" | "project" | "personal",
  "outcome": "One clear sentence describing what the user will have achieved",
  "subtasks": [
    {"id": "ai_1", "title": "First actionable step", "completed": false, "estimated_minutes": 25},
    {"id": "ai_2", "title": "Second actionable step", "completed": false, "estimated_minutes": 30}
  ],
  "suggested_priority": "high" | "medium" | "low",
  "suggested_category": "Work" | "Personal" | "Urgent" | "Design" | "Dev" | "Study" | "Finance",
  "estimated_minutes": 90,
  "suggested_tags": ["tag1", "tag2"],
  "summary": "A concise, practical recommendation for completing this plan in {$langName}."
}
Do not include markdown code block backticks (like ```json), just raw JSON.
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
                        ...$this->geminiGenerationConfig($model, 'medium'),
                    ],
                ]);

                if ($response->successful()) {
                    $data = $response->json();
                    $content = $this->geminiReplyText($data['candidates'][0]['content']['parts'] ?? []);
                    $decoded = $this->parseGeminiJsonResponse($content);
                    if (is_array($decoded) && ! empty($decoded['subtasks'])) {
                        $normalized = $this->normalizeBreakdownResult(
                            $decoded,
                            $title,
                            $category,
                            $lang,
                            $planType,
                            'gemini',
                            $data['modelVersion'] ?? $model,
                        );

                        if ($normalized !== null) {
                            return $normalized;
                        }
                    }
                } else {
                    $errorMsg = $response->json('error.message') ?? $response->body();
                    $errorSummary = mb_substr(strip_tags((string) $errorMsg), 0, 200);
                    Log::warning("Gemini task breakdown API call failed with model {$model} (HTTP {$response->status()}): {$errorSummary}");
                }
            } catch (\Throwable $e) {
                Log::warning("Gemini task breakdown API call failed with model {$model}: ".$e->getMessage());
            }
        }

        return null;
    }

    /**
     * Provide compact, non-sensitive preferences so generated plans match the user.
     */
    protected function planningPreferenceContext(?User $user): string
    {
        if (! $user) {
            return 'Not configured.';
        }

        $preferences = $user->aiPreference()->first();
        if (! $preferences) {
            return 'Not configured.';
        }

        return $this->sanitizePromptText(json_encode([
            'occupation' => str_replace('_', ' ', (string) $preferences->occupation),
            'experience_level' => $preferences->experience_level,
            'learning_interests' => $preferences->learning_interests ?? [],
            'work_skills' => $preferences->work_skills ?? [],
            'assistance_areas' => $preferences->assistance_areas ?? [],
        ], JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES), 1200);
    }
}
