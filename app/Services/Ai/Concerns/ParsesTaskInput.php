<?php

namespace App\Services\Ai\Concerns;

use Carbon\Carbon;

trait ParsesTaskInput
{
    /**
     * Parse natural language text into task title, due_date, priority, category, and tags.
     * Example: "Fix login auth bug by Friday 5pm priority high #Dev"
     */
    public function parseNlp(string $input): array
    {
        $text = trim($input);
        $priority = 'medium';
        $category = null;
        $dueDate = null;
        $tags = [];

        // 1. Extract hashtags for Category & Tags
        if (preg_match_all('/#([\p{L}\p{N}_\-]+)/u', $text, $matches)) {
            $validCategories = ['Work', 'Personal', 'Urgent', 'Design', 'Dev', 'Study', 'Finance'];
            $itTags = ['devops', 'backend', 'frontend', 'database', 'db', 'api', 'security', 'bug', 'infra', 'code', 'qa', 'sysadmin', 'cloud'];
            foreach ($matches[1] as $tag) {
                $matchedCat = null;
                $lowerTag = strtolower($tag);

                foreach ($validCategories as $validCat) {
                    if (strcasecmp($tag, $validCat) === 0) {
                        $matchedCat = $validCat;
                        break;
                    }
                }

                if (! $matchedCat && in_array($lowerTag, $itTags, true)) {
                    $matchedCat = 'Dev';
                }

                if ($matchedCat && ! $category) {
                    $category = $matchedCat;
                }
                $tags[] = $lowerTag;
            }
            $text = preg_replace('/#[\p{L}\p{N}_\-]+/u', '', $text);
        }

        // 2. Extract Priority expressions
        // Remove explicit negative urgency first so "not urgent" / "មិនបន្ទាន់" is never
        // accidentally classified as high merely because it contains the word "urgent".
        $negativeLowPattern = '/\b(?:not\s+urgent|non[-\s]?urgent)\b|មិន\s*បន្ទាន់/iu';
        $hasNegativeLowSignal = preg_match($negativeLowPattern, $text) === 1;
        if ($hasNegativeLowSignal) {
            $priority = 'low';
            $text = preg_replace($negativeLowPattern, '', $text);
        }

        if (preg_match('/(?:!high\b|\b(?:p1|priority\s*:\s*high|priority\s+high|urgent|critical|asap)\b|បន្ទាន់|អាទិភាពខ្ពស់|សំខាន់|ប្រញាប់)/iu', $text, $pMatch)) {
            $priority = 'high';
            $text = preg_replace('/(?:!high\b|\b(?:p1|priority\s*:\s*high|priority\s+high|urgent|critical|asap)\b|បន្ទាន់|អាទិភាពខ្ពស់|សំខាន់|ប្រញាប់)/iu', '', $text);
        } elseif (preg_match('/(?:!medium\b|\b(?:p2|priority\s*:\s*medium|priority\s+medium|normal)\b|មធ្យម|ធម្មតា)/iu', $text, $pMatch)) {
            $priority = 'medium';
            $text = preg_replace('/(?:!medium\b|\b(?:p2|priority\s*:\s*medium|priority\s+medium|normal)\b|មធ្យម|ធម្មតា)/iu', '', $text);
        } elseif (preg_match('/(?:!low\b|\b(?:p3|priority\s*:\s*low|priority\s+low)\b|ទាប)/iu', $text, $pMatch)) {
            $priority = 'low';
            $text = preg_replace('/(?:!low\b|\b(?:p3|priority\s*:\s*low|priority\s+low)\b|ទាប)/iu', '', $text);
        }

        // 3. Extract Due Date expressions
        $now = Carbon::now();
        $datePatterns = [
            '/\b(today|tonight)\b|ថ្ងៃនេះ|យប់នេះ/iu' => fn () => $now->toDateString(),
            '/\b(tomorrow)\b|ថ្ងៃស្អែក|ព្រឹកស្អែក/iu' => fn () => $now->copy()->addDay()->toDateString(),
            '/ខានស្អែក/iu' => fn () => $now->copy()->addDays(2)->toDateString(),
            '/\bin\s+(\d+)\s+days?\b|(?:ក្នុង|ទៀត)?\s*(\d+)\s*ថ្ងៃ(?:ទៀត)?/iu' => fn ($m) => $now->copy()->addDays((int) (! empty($m[1]) ? $m[1] : ($m[2] ?? 1)))->toDateString(),
            '/\bnext\s+(monday|tuesday|wednesday|thursday|friday|saturday|sunday)\b/i' => function ($m) use ($now) {
                $day = strtolower($m[1]);

                return $now->copy()->next($day)->toDateString();
            },
            '/\b(?:this\s+|by\s+)?(monday|tuesday|wednesday|thursday|friday|saturday|sunday)\b/i' => function ($m) use ($now) {
                $day = strtolower($m[1]);
                $target = $now->copy()->next($day);
                if ($now->format('l') === ucfirst($day)) {
                    $target = $now->copy();
                }

                return $target->toDateString();
            },
            '/ថ្ងៃចន្ទ/iu' => fn () => ($now->format('l') === 'Monday' ? $now->copy() : $now->copy()->next('monday'))->toDateString(),
            '/ថ្ងៃអង្គារ/iu' => fn () => ($now->format('l') === 'Tuesday' ? $now->copy() : $now->copy()->next('tuesday'))->toDateString(),
            '/ថ្ងៃពុធ/iu' => fn () => ($now->format('l') === 'Wednesday' ? $now->copy() : $now->copy()->next('wednesday'))->toDateString(),
            '/ថ្ងៃព្រហស្បតិ៍/iu' => fn () => ($now->format('l') === 'Thursday' ? $now->copy() : $now->copy()->next('thursday'))->toDateString(),
            '/ថ្ងៃសុក្រ/iu' => fn () => ($now->format('l') === 'Friday' ? $now->copy() : $now->copy()->next('friday'))->toDateString(),
            '/ថ្ងៃសៅរ៍/iu' => fn () => ($now->format('l') === 'Saturday' ? $now->copy() : $now->copy()->next('saturday'))->toDateString(),
            '/ថ្ងៃអាទិត្យ/iu' => fn () => ($now->format('l') === 'Sunday' ? $now->copy() : $now->copy()->next('sunday'))->toDateString(),
            '/\bnext\s+week\b|សប្តាហ៍ក្រោយ|អាទិត្យក្រោយ/iu' => fn () => $now->copy()->addWeek()->startOfWeek()->toDateString(),
            '/\bend\s+of\s+week\b|ចុងសប្តាហ៍/iu' => fn () => $now->copy()->endOfWeek()->toDateString(),
            '/\bby\s+(\d{4}-\d{2}-\d{2})\b/i' => fn ($m) => $m[1],
        ];

        foreach ($datePatterns as $pattern => $resolver) {
            if (preg_match($pattern, $text, $m)) {
                $dueDate = $resolver($m);
                $text = preg_replace($pattern, '', $text);
                break;
            }
        }

        // Clean extra prepositions like "by", "on", "at", extra spaces
        $cleanTitle = trim(preg_replace('/\s+/', ' ', preg_replace('/(\b(by|due|at|on|for)\s*$|^(?:នៅថ្ងៃ|ត្រឹមថ្ងៃ|ថ្ងៃ|កាលបរិច្ឆេទ|ផុតកំណត់)\s*|\s*(?:នៅថ្ងៃ|ត្រឹមថ្ងៃ|ថ្ងៃ|ផុតកំណត់)\s*$)/iu', '', $text)));
        $cleanTitle = trim($cleanTitle, " \t\n\r\0\x0B-:,");
        $cleanTitle = preg_replace('/^[\s\-:,៖]+|[\s\-:,៖]+$/u', '', $cleanTitle);

        if (empty($cleanTitle)) {
            $cleanTitle = trim($input);
        }

        $cleanTitle = $this->canonicalizeTechnologyNames($cleanTitle);

        // Fallback category detection if none specified
        if (! $category) {
            $category = $this->detectCategory($cleanTitle);
        }

        return [
            'original' => $input,
            'title' => $cleanTitle,
            'priority' => $priority,
            'category' => $category,
            'due_date' => $dueDate,
            'tags' => array_values(array_unique($tags)),
        ];
    }

    /**
     * Auto-detect category from keywords
     */
    protected function detectCategory(string $text): string
    {
        $lower = mb_strtolower($text);

        if (preg_match('/(code|bug|api|test|feature|database|postgres|supabase|superbase|pgsql|git|deploy|server|network|security|cyber|cloud|kubernetes|docker|data|analytics|machine learning|sql|app|front|back|auth|laravel|flutter|កូដ|កែកូដ|សរសេរកូដ|កំហុស|ប្រព័ន្ធ|បណ្ដាញ|សុវត្ថិភាព)/u', $lower)) {
            return 'Dev';
        }
        if (preg_match('/(design|ui|ux|figma|logo|banner|color|layout|poster|mockup|រចនា|គំនូរ|ប្លង់|រូបភាព)/u', $lower)) {
            return 'Design';
        }
        if (preg_match('/(tax|invoice|finance|budget|salary|payment|bank|crypto|cost|money|dollar|លុយ|ប្រាក់|ហិរញ្ញវត្ថុ|ពន្ធ|វិក្កយបត្រ|ចំណាយ|ចំណូល|ថ្លៃ)/u', $lower)) {
            return 'Finance';
        }
        if (preg_match('/(study|learn|book|read|exam|university|course|homework|school|រៀន|អាន|ស្រាវជ្រាវ|ប្រឡង|មេរៀន|សៀវភៅ|កិច្ចការផ្ទះ)/u', $lower)) {
            return 'Study';
        }
        if (preg_match('/(urgent|asap|emergency|crisis|danger|critical|បន្ទាន់|ប្រញាប់|អាសន្ន)/u', $lower)) {
            return 'Urgent';
        }
        if (preg_match('/(gym|workout|health|doctor|career|interview|resume|cv|job application|event|wedding|travel|trip|grocer|clean|home|family|dinner|cook|buy|call|ផ្ទាល់ខ្លួន|សុខភាព|ហាត់ប្រាណ|ពេទ្យ|អាជីព|សម្ភាសន៍|ព្រឹត្តិការណ៍|ដំណើរ|ទិញ|ចម្អិន|គ្រួសារ)/u', $lower)) {
            return 'Personal';
        }

        return 'Work';
    }

    /**
     * Fix frequent technology-name typos without rewriting the user's intent.
     */
    protected function canonicalizeTechnologyNames(string $text): string
    {
        $replacements = [
            '/\bsuperbase\b/iu' => 'Supabase',
            '/\bsupa\s+base\b/iu' => 'Supabase',
            '/\bpostgresql\b/iu' => 'PostgreSQL',
            '/\bpostgres\b/iu' => 'PostgreSQL',
        ];

        return preg_replace(array_keys($replacements), array_values($replacements), $text) ?? $text;
    }
}
