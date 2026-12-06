<?php

namespace App\Services\Ai\Concerns;

use App\Models\User;

trait GeneratesTaskPlans
{
    /**
     * Break down a task into actionable, sequential subtasks with priority and category recommendations.
     */
    public function breakdown(
        string $title,
        ?string $description = null,
        ?string $category = null,
        string $lang = 'en',
        string $planType = 'auto',
        ?User $user = null,
    ): array {
        $apiKey = config('services.gemini.key');
        $planType = in_array($planType, ['auto', 'task', 'learning', 'project', 'personal'], true)
            ? $planType
            : 'auto';

        if (! empty($apiKey)) {
            $geminiResult = $this->callGeminiForBreakdown($apiKey, $title, $description, $category, $lang, $planType, $user);
            if ($geminiResult !== null) {
                return $geminiResult;
            }
        }

        return $this->smartHeuristicBreakdown($title, $description, $category, $lang, $planType);
    }

    /**
     * Highly intelligent domain-aware rule engine for instant subtask generation without API keys
     */
    protected function smartHeuristicBreakdown(
        string $title,
        ?string $description,
        ?string $category,
        string $lang,
        string $planType = 'auto'
    ): array {
        $title = $this->canonicalizeTechnologyNames($title);
        $description = $description ? $this->canonicalizeTechnologyNames($description) : null;
        $t = mb_strtolower($title);
        $d = mb_strtolower($description ?? '');
        $combined = $t.' '.$d;

        $isKhmer = ($lang === 'km');
        $resolvedPlanType = $this->resolvePlanType($title, $description, $planType);

        $subtasks = [];
        $priority = 'medium';
        $detectedCategory = $category ?: ($resolvedPlanType === 'learning' ? 'Study' : $this->detectCategory($title));
        $tags = [];
        $summary = '';
        $isSimpleAction = mb_strlen($title) <= 100
            && preg_match('/^(call|email|send|buy|book|pay|schedule|submit|upload|download|renew|confirm|ផ្ញើ|ទិញ|កក់|បង់|ហៅ|បញ្ជាក់)\b/u', $t);

        // Priority heuristics
        if (preg_match('/(urgent|asap|critical|fix|bug|broken|crash|error|emergency|deadline|today|បន្ទាន់|បញ្ហា)/u', $combined)) {
            $priority = 'high';
        } elseif (preg_match('/(idea|explore|someday|read|later|optional|ស្វែងយល់|អាន)/u', $combined)) {
            $priority = 'low';
        }

        // Domain matching
        if ($resolvedPlanType === 'learning') {
            $detectedCategory = $category ?: 'Study';
            $tags = ['learning', 'practice'];
            $subtasks = $isKhmer ? [
                ['title' => "កំណត់គោលដៅសិក្សា និងគោលគំនិតស្នូលសម្រាប់ {$title}", 'estimated_minutes' => 15],
                ['title' => "សិក្សាមូលដ្ឋានគ្រឹះនៃ {$title} និងកត់ត្រាពាក្យសំខាន់ៗ", 'estimated_minutes' => 30],
                ['title' => "អនុវត្ត {$title} តាមឧទាហរណ៍ណែនាំមួយជំហានម្តងៗ", 'estimated_minutes' => 40],
                ['title' => "បង្កើតលំហាត់ ឬគម្រោងតូចមួយដោយប្រើ {$title}", 'estimated_minutes' => 45],
                ['title' => 'ធ្វើស្វ័យតេស្ត ពិនិត្យចំណុចខ្វះខាត និងកំណត់ជំហានបន្ទាប់', 'estimated_minutes' => 20],
            ] : [
                ['title' => "Define a clear learning goal and core concepts for {$title}", 'estimated_minutes' => 15],
                ['title' => "Study the foundations of {$title} and capture concise notes", 'estimated_minutes' => 30],
                ['title' => "Follow one guided {$title} example step by step", 'estimated_minutes' => 40],
                ['title' => "Build a small independent exercise or project using {$title}", 'estimated_minutes' => 45],
                ['title' => 'Self-test the key concepts, review gaps, and choose the next milestone', 'estimated_minutes' => 20],
            ];
            $summary = $isKhmer
                ? 'រៀនជាវគ្គខ្លីៗ ហើយអនុវត្តភ្លាមៗ ដើម្បីបង្កើនការចងចាំ។'
                : 'Use short study sessions and apply each concept immediately for stronger retention.';
        } elseif (preg_match('/(supabase|superbase|postgresql|postgres|pgsql|postgis)/u', $combined)) {
            $detectedCategory = 'Dev';
            $tags = ['supabase', 'postgresql', 'database'];
            $subtasks = $isKhmer ? [
                ['title' => 'បង្កើត Supabase project និងរក្សាទុក database password ដោយសុវត្ថិភាព', 'estimated_minutes' => 10],
                ['title' => 'ចម្លង Session pooler connection ពី Supabase Connect និងប្រើ port 5432', 'estimated_minutes' => 10],
                ['title' => 'កំណត់ Laravel .env ជា DB_CONNECTION=pgsql, DB_URL និង SSL mode=require', 'estimated_minutes' => 15],
                ['title' => 'សម្អាត config cache ហើយផ្ទៀងផ្ទាត់ connection ដោយ php artisan migrate:status', 'estimated_minutes' => 10],
                ['title' => 'ដំណើរការ migrations និងសាកល្បង CRUD ពី Laravel ទៅ Supabase PostgreSQL', 'estimated_minutes' => 20],
            ] : [
                ['title' => 'Create the Supabase project and store the database password securely', 'estimated_minutes' => 10],
                ['title' => 'Copy the Session pooler connection from Supabase Connect using port 5432', 'estimated_minutes' => 10],
                ['title' => 'Configure Laravel .env with DB_CONNECTION=pgsql, DB_URL, and SSL mode=require', 'estimated_minutes' => 15],
                ['title' => 'Clear cached config and verify the connection with php artisan migrate:status', 'estimated_minutes' => 10],
                ['title' => 'Run migrations and test Laravel CRUD against Supabase PostgreSQL', 'estimated_minutes' => 20],
            ];
            $summary = $isKhmer
                ? 'ប្រើ Session pooler port 5432 សម្រាប់ Laravel; កុំប្រើ Transaction pooler port 6543 ជា main connection។'
                : 'Use the Session pooler on port 5432 for Laravel; do not use the transaction pooler on port 6543 as the main connection.';
        } elseif (preg_match('/(security|cyber|vulnerability|penetration|owasp|xss|csrf|injection|malware|phishing|firewall|encryption|សុវត្ថិភាព|សន្តិសុខ)/u', $combined)) {
            $detectedCategory = 'Dev';
            $tags = ['security', 'risk', 'verification'];
            $subtasks = $isKhmer ? [
                ['title' => "កំណត់ទ្រព្យសម្បត្តិ វិសាលភាព និង threat model សម្រាប់ {$title}", 'estimated_minutes' => 25],
                ['title' => 'ពិនិត្យ configuration, dependencies, access control និង attack surface', 'estimated_minutes' => 35],
                ['title' => 'ធ្វើ security checks ក្នុង test environment និងកត់ត្រាភស្តុតាង', 'estimated_minutes' => 45],
                ['title' => 'ជួសជុលចំណុចខ្សោយតាមលំដាប់ហានិភ័យ និងបន្ថែម regression tests', 'estimated_minutes' => 45],
                ['title' => 'ផ្ទៀងផ្ទាត់ការជួសជុល និងរៀបចំរបាយការណ៍ហានិភ័យដែលនៅសល់', 'estimated_minutes' => 25],
            ] : [
                ['title' => "Define assets, scope, and a threat model for {$title}", 'estimated_minutes' => 25],
                ['title' => 'Review configuration, dependencies, access controls, and attack surface', 'estimated_minutes' => 35],
                ['title' => 'Run authorized security checks in a test environment and capture evidence', 'estimated_minutes' => 45],
                ['title' => 'Remediate findings by risk and add security regression tests', 'estimated_minutes' => 45],
                ['title' => 'Retest fixes and document accepted residual risks', 'estimated_minutes' => 25],
            ];
            $summary = $isKhmer
                ? 'អនុវត្តតែក្នុងប្រព័ន្ធដែលមានការអនុញ្ញាត និងផ្តោតលើការវាស់ហានិភ័យ ការជួសជុល និងការផ្ទៀងផ្ទាត់។'
                : 'Work only in authorized systems and focus on measurable risk, remediation, and verification.';
        } elseif (preg_match('/(devops|deploy|deployment|docker|kubernetes|k8s|ci\/cd|pipeline|terraform|aws|azure|gcp|cloud|nginx|server|infrastructure|monitoring|ដាក់ឱ្យដំណើរការ|ម៉ាស៊ីនមេ)/u', $combined)) {
            $detectedCategory = 'Dev';
            $tags = ['devops', 'deployment', 'operations'];
            $subtasks = $isKhmer ? [
                ['title' => "កំណត់ environment, dependencies និង success criteria សម្រាប់ {$title}", 'estimated_minutes' => 20],
                ['title' => 'រៀបចំ infrastructure/configuration និងរក្សាទុក secrets ដោយសុវត្ថិភាព', 'estimated_minutes' => 35],
                ['title' => 'បង្កើត build/deployment pipeline ជាមួយ automated checks', 'estimated_minutes' => 45],
                ['title' => 'Deploy ទៅ staging ហើយធ្វើ smoke, health និងrollback tests', 'estimated_minutes' => 30],
                ['title' => 'ដាក់ production និងបើក logs, metrics, alerts និងrunbook', 'estimated_minutes' => 30],
            ] : [
                ['title' => "Define environments, dependencies, and success criteria for {$title}", 'estimated_minutes' => 20],
                ['title' => 'Provision infrastructure and configuration with secrets stored securely', 'estimated_minutes' => 35],
                ['title' => 'Build the deployment pipeline with automated quality gates', 'estimated_minutes' => 45],
                ['title' => 'Deploy to staging and run smoke, health, and rollback tests', 'estimated_minutes' => 30],
                ['title' => 'Release to production with logs, metrics, alerts, and a runbook', 'estimated_minutes' => 30],
            ];
            $summary = $isKhmer
                ? 'ដំណើរការដាក់ឱ្យប្រើប្រាស់ដែលអាចត្រឡប់ក្រោយបាន និងមាន monitoring ពេញលេញ។'
                : 'Use a repeatable, observable deployment with a tested rollback path.';
        } elseif (preg_match('/(network|dns|tcp|udp|vpn|router|switch|subnet|wifi|latency|connectivity|បណ្ដាញ|អ៊ីនធឺណិត)/u', $combined)) {
            $detectedCategory = 'Dev';
            $tags = ['networking', 'diagnostics'];
            $subtasks = $isKhmer ? [
                ['title' => "គូស network path និងកំណត់ expected behavior សម្រាប់ {$title}", 'estimated_minutes' => 15],
                ['title' => 'ប្រមូល IP, DNS, route, firewall និងlatency evidence ពីចំណុចពាក់ព័ន្ធ', 'estimated_minutes' => 25],
                ['title' => 'បំបែកបញ្ហាតាម layer និងសាកល្បង hypothesis មួយៗ', 'estimated_minutes' => 35],
                ['title' => 'អនុវត្តការកែតូចបំផុតដែលមានសុវត្ថិភាព និងផ្ទៀងផ្ទាត់ end-to-end', 'estimated_minutes' => 30],
                ['title' => 'កត់ត្រា topology, root cause និងការការពារកុំឱ្យកើតឡើងវិញ', 'estimated_minutes' => 15],
            ] : [
                ['title' => "Map the network path and expected behavior for {$title}", 'estimated_minutes' => 15],
                ['title' => 'Collect IP, DNS, route, firewall, and latency evidence at each boundary', 'estimated_minutes' => 25],
                ['title' => 'Isolate the failing layer and test one hypothesis at a time', 'estimated_minutes' => 35],
                ['title' => 'Apply the smallest safe fix and verify connectivity end to end', 'estimated_minutes' => 30],
                ['title' => 'Document topology, root cause, and recurrence prevention', 'estimated_minutes' => 15],
            ];
            $summary = $isKhmer ? 'ដោះស្រាយបញ្ហាបណ្ដាញតាមភស្តុតាង និងតាម layer។' : 'Diagnose networking issues from evidence and isolate one layer at a time.';
        } elseif (preg_match('/(data|analytics|dashboard|machine learning|\bai\b|dataset|python|pandas|excel|power bi|tableau|statistics|visualization|ទិន្នន័យ|វិភាគ)/u', $combined)) {
            $detectedCategory = preg_match('/(dashboard|visualization|power bi|tableau)/u', $combined) ? 'Design' : 'Dev';
            $tags = ['data', 'analysis', 'validation'];
            $subtasks = $isKhmer ? [
                ['title' => "កំណត់សំណួរ business, metric និងលទ្ធផលសម្រាប់ {$title}", 'estimated_minutes' => 20],
                ['title' => 'ប្រមូលទិន្នន័យ និងពិនិត្យ schema, quality, privacy និងmissing values', 'estimated_minutes' => 35],
                ['title' => 'សម្អាត បម្លែង និងវិភាគទិន្នន័យដោយរក្សាជំហានឱ្យអាចធ្វើឡើងវិញបាន', 'estimated_minutes' => 45],
                ['title' => 'បង្កើត analysis/model/visualization ហើយផ្ទៀងផ្ទាត់លទ្ធផល', 'estimated_minutes' => 50],
                ['title' => 'សង្ខេប insight, limitations និងសកម្មភាពបន្ទាប់សម្រាប់អ្នកប្រើប្រាស់', 'estimated_minutes' => 25],
            ] : [
                ['title' => "Define the business question, metrics, and expected decision for {$title}", 'estimated_minutes' => 20],
                ['title' => 'Collect data and profile schema, quality, privacy, and missing values', 'estimated_minutes' => 35],
                ['title' => 'Clean, transform, and analyze the data in a reproducible workflow', 'estimated_minutes' => 45],
                ['title' => 'Build the analysis, model, or visualization and validate its output', 'estimated_minutes' => 50],
                ['title' => 'Present insights, limitations, and recommended next actions', 'estimated_minutes' => 25],
            ];
            $summary = $isKhmer ? 'ចាប់ផ្តើមពីសំណួរដែលត្រូវសម្រេចចិត្ត និងផ្ទៀងផ្ទាត់គុណភាពទិន្នន័យមុនបកស្រាយ។' : 'Start from the decision to be made and validate data quality before interpreting results.';
        } elseif (preg_match('/(bug|fix|error|crash|issue|patch|hotfix|404|500|exception|fail|បញ្ហា|កែកំហុស)/u', $combined)) {
            $detectedCategory = $detectedCategory ?: 'Dev';
            $tags = ['bugfix', 'quality'];
            $subtasks = $isKhmer ? [
                ['title' => 'កំណត់ និងបង្កើតឡើងវិញនូវកំហុស (Reproduce bug & inspect logs)', 'estimated_minutes' => 15],
                ['title' => 'វិភាគមូលហេតុដើម និងបង្កើត automated test បញ្ជាក់កំហុស', 'estimated_minutes' => 25],
                ['title' => 'អនុវត្តកូដកែសម្រួល (Implement bugfix)', 'estimated_minutes' => 30],
                ['title' => 'សាកល្បង regression test និងដាក់ឱ្យដំណើរការឡើងវិញ', 'estimated_minutes' => 15],
            ] : [
                ['title' => 'Reproduce bug locally & review stack trace logs', 'estimated_minutes' => 15],
                ['title' => 'Identify root cause & create failing reproduction test', 'estimated_minutes' => 25],
                ['title' => 'Implement fix and verify code quality', 'estimated_minutes' => 30],
                ['title' => 'Run regression tests & verify deployment in staging', 'estimated_minutes' => 15],
            ];
            $summary = $isKhmer ? 'យុទ្ធសាស្ត្រដោះស្រាយកំហុស ៤ ជំហានដើម្បីជៀសវាងបញ្ហាដដែលៗ។' : '4-step structured debugging workflow to resolve the issue reliably.';
        } elseif (preg_match('/(feature|api|backend|frontend|code|develop|build|database|migration|endpoint|crud|controller|auth|react|vue|laravel|flutter|សរសេរកូដ|បង្កើត)/u', $combined)) {
            $detectedCategory = $detectedCategory ?: 'Dev';
            $tags = ['feature', 'coding'];
            $subtasks = $isKhmer ? [
                ['title' => 'កំណត់តម្រូវការមុខងារ និងគ្រោង Schema/Architecture', 'estimated_minutes' => 20],
                ['title' => 'បង្កើត Database migration, Model និង API endpoints/Services', 'estimated_minutes' => 40],
                ['title' => 'រចនា UI components និងភ្ជាប់ទៅកាន់ Backend APIs', 'estimated_minutes' => 45],
                ['title' => 'សរសេរ Automated Feature tests និងផ្ទៀងផ្ទាត់ UX', 'estimated_minutes' => 25],
            ] : [
                ['title' => 'Define technical requirements & schema/architecture draft', 'estimated_minutes' => 20],
                ['title' => 'Build database migrations, models & API endpoints', 'estimated_minutes' => 40],
                ['title' => 'Implement frontend UI components & integrate APIs', 'estimated_minutes' => 45],
                ['title' => 'Write feature test assertions & verify edge cases', 'estimated_minutes' => 25],
            ];
            $summary = $isKhmer ? 'លំហូរអភិវឌ្ឍន៍មុខងារពេញលេញពី Backend ដល់ Frontend។' : 'Full-stack development steps from architecture to testing.';
        } elseif (preg_match('/(write|writing|article|blog|proposal|documentation|email|copywriting|script|essay|resume|cv|cover letter|សរសេរ|អត្ថបទ|ឯកសារ|សំណើ)/u', $combined)) {
            $detectedCategory = preg_match('/(resume|cv|cover letter)/u', $combined) ? 'Personal' : 'Work';
            $tags = ['writing', 'review'];
            $subtasks = $isKhmer ? [
                ['title' => "កំណត់អ្នកអាន គោលបំណង និង call-to-action សម្រាប់ {$title}", 'estimated_minutes' => 15],
                ['title' => 'ប្រមូល facts, examples និងឯកសារយោងដែលអាចផ្ទៀងផ្ទាត់បាន', 'estimated_minutes' => 25],
                ['title' => 'រៀបចំ outline តាមលំដាប់ហេតុផល និងសរសេរ draft ដំបូង', 'estimated_minutes' => 40],
                ['title' => 'កែសម្រួលភាពច្បាស់លាស់ សំឡេង សង្ខេប និងភាពត្រឹមត្រូវ', 'estimated_minutes' => 25],
                ['title' => 'Proofread ទម្រង់ links និងព័ត៌មានចុងក្រោយ មុនបោះពុម្ពឬផ្ញើ', 'estimated_minutes' => 15],
            ] : [
                ['title' => "Define the audience, purpose, and call to action for {$title}", 'estimated_minutes' => 15],
                ['title' => 'Gather verifiable facts, examples, and source material', 'estimated_minutes' => 25],
                ['title' => 'Create a logical outline and write the first complete draft', 'estimated_minutes' => 40],
                ['title' => 'Edit for clarity, voice, concision, and factual accuracy', 'estimated_minutes' => 25],
                ['title' => 'Proofread formatting, links, and final details before publishing or sending', 'estimated_minutes' => 15],
            ];
            $summary = $isKhmer ? 'សរសេរដោយផ្តោតលើអ្នកអាន និងកែសម្រួលជាពីរជុំ៖ structure បន្ទាប់មក details។' : 'Write for a specific reader and revise in two passes: structure first, details second.';
        } elseif (preg_match('/(marketing|campaign|seo|social media|content plan|brand|audience|lead generation|sales|conversion|launch|ផ្សព្វផ្សាយ|ទីផ្សារ|អតិថិជន|លក់)/u', $combined)) {
            $detectedCategory = preg_match('/(brand|logo|visual)/u', $combined) ? 'Design' : 'Work';
            $tags = ['marketing', 'growth', 'measurement'];
            $subtasks = $isKhmer ? [
                ['title' => "កំណត់ audience, offer និងគោលដៅដែលអាចវាស់បានសម្រាប់ {$title}", 'estimated_minutes' => 20],
                ['title' => 'ស្រាវជ្រាវ customer insight, competitors និងchannel constraints', 'estimated_minutes' => 30],
                ['title' => 'បង្កើត message, creative assets និងcampaign plan', 'estimated_minutes' => 45],
                ['title' => 'Launch ទៅ audience តូច និងពិនិត្យ tracking/attribution', 'estimated_minutes' => 25],
                ['title' => 'វាស់ conversion, cost និងfeedback រួចកែលម្អ iteration បន្ទាប់', 'estimated_minutes' => 30],
            ] : [
                ['title' => "Define the audience, offer, and measurable objective for {$title}", 'estimated_minutes' => 20],
                ['title' => 'Research customer insight, competitors, and channel constraints', 'estimated_minutes' => 30],
                ['title' => 'Create messaging, campaign assets, and the publishing plan', 'estimated_minutes' => 45],
                ['title' => 'Launch to a controlled audience and verify tracking attribution', 'estimated_minutes' => 25],
                ['title' => 'Review conversion, cost, and feedback to plan the next iteration', 'estimated_minutes' => 30],
            ];
            $summary = $isKhmer ? 'កំណត់ metric មុន launch ហើយកែលម្អដោយប្រើលទ្ធផលពិត។' : 'Define the success metric before launch and iterate from observed results.';
        } elseif (preg_match('/(job|career|interview|portfolio|promotion|application|recruit|hiring|ការងារ|អាជីព|សម្ភាសន៍|ប្រវត្តិរូប)/u', $combined)) {
            $detectedCategory = 'Personal';
            $tags = ['career', 'preparation'];
            $subtasks = $isKhmer ? [
                ['title' => "កំណត់ role/company និង success criteria សម្រាប់ {$title}", 'estimated_minutes' => 15],
                ['title' => 'ផ្គូផ្គងបទពិសោធន៍ និងសមិទ្ធផលជាមួយតម្រូវការសំខាន់ៗ', 'estimated_minutes' => 30],
                ['title' => 'រៀបចំ resume/portfolio/examples ឱ្យមានភស្តុតាង និងលេខវាស់វែង', 'estimated_minutes' => 40],
                ['title' => 'ហាត់សំណួរ និងចម្លើយខ្លីៗជាមួយ feedback', 'estimated_minutes' => 35],
                ['title' => 'បញ្ចប់ application/follow-up និងកត់ត្រាជំហានបន្ទាប់', 'estimated_minutes' => 15],
            ] : [
                ['title' => "Define the target role, organization, and success criteria for {$title}", 'estimated_minutes' => 15],
                ['title' => 'Map relevant experience and achievements to the key requirements', 'estimated_minutes' => 30],
                ['title' => 'Tailor the resume, portfolio, and examples with measurable evidence', 'estimated_minutes' => 40],
                ['title' => 'Practice concise interview answers and improve them from feedback', 'estimated_minutes' => 35],
                ['title' => 'Complete the application or follow-up and record the next action', 'estimated_minutes' => 15],
            ];
            $summary = $isKhmer ? 'បង្ហាញភស្តុតាងនៃសមិទ្ធផល និងកែសម្រួលឯកសារតាម role នីមួយៗ។' : 'Lead with evidence of results and tailor every artifact to the specific role.';
        } elseif (preg_match('/(design|ui|ux|figma|logo|banner|landing|poster|prototype|wireframe|mockup|រចនា|គំនូរ)/u', $combined)) {
            $detectedCategory = $detectedCategory ?: 'Design';
            $tags = ['design', 'ui-ux'];
            $subtasks = $isKhmer ? [
                ['title' => 'ស្រាវជ្រាវគំរូរចនា និងប្រមូល Inspiration/Moodboard', 'estimated_minutes' => 25],
                ['title' => 'បង្កើត Wireframe និងកំណត់រចនាសម្ព័ន្ធព័ត៌មាន (Information Hierarchy)', 'estimated_minutes' => 35],
                ['title' => 'រចនា High-fidelity Mockups ជាមួយ Colors & Typography', 'estimated_minutes' => 60],
                ['title' => 'ត្រួតពិនិត្យភាពត្រូវគ្នាលើ Mobile & Desktop និង Export assets', 'estimated_minutes' => 20],
            ] : [
                ['title' => 'Gather visual references, moodboard & competitor inspiration', 'estimated_minutes' => 25],
                ['title' => 'Create low-fidelity wireframes & component layout', 'estimated_minutes' => 35],
                ['title' => 'Design high-fidelity mockups with typography & tokens', 'estimated_minutes' => 60],
                ['title' => 'Test mobile responsive states & export production assets', 'estimated_minutes' => 20],
            ];
            $summary = $isKhmer ? 'ដំណើរការរចនាបែបស្តង់ដារពីគំនិតដល់ការនាំចេញឯកសារ។' : 'End-to-end design pipeline focusing on clarity and polish.';
        } elseif (preg_match('/(meeting|client meeting|client call|sales call|phone call|presentation|demo|sync|pitch|ជួប|ប្រជុំ|បទបង្ហាញ)/u', $combined)) {
            $detectedCategory = $detectedCategory ?: 'Work';
            $tags = ['meeting', 'communication'];
            $subtasks = $isKhmer ? [
                ['title' => 'រៀបចំរបៀបវារៈប្រជុំ (Meeting Agenda) និងឯកសារយោង', 'estimated_minutes' => 15],
                ['title' => 'ពិនិត្យសង្ខេបចំណុចសំខាន់ និងសំណួរដែលត្រូវសួរ', 'estimated_minutes' => 15],
                ['title' => 'ដំណើរការកិច្ចប្រជុំ និងកត់ត្រា Action Items សំខាន់ៗ', 'estimated_minutes' => 30],
                ['title' => 'ផ្ញើអ៊ីមែល Follow-up សង្ខេបការព្រមព្រៀង និងកាលវិភាគបន្ទាប់', 'estimated_minutes' => 15],
            ] : [
                ['title' => 'Draft meeting agenda & gather reference materials', 'estimated_minutes' => 15],
                ['title' => 'Review background context & key talking points', 'estimated_minutes' => 15],
                ['title' => 'Conduct meeting and record specific action items', 'estimated_minutes' => 30],
                ['title' => 'Send recap email with agreed next steps & deadlines', 'estimated_minutes' => 15],
            ];
            $summary = $isKhmer ? 'រៀបចំកិច្ចប្រជុំប្រកបដោយប្រសិទ្ធភាព និងច្បាស់លាស់។' : 'Ensure impactful meetings with clear takeaways and follow-up.';
        } elseif (preg_match('/(health|fitness|workout|exercise|sleep|meal plan|habit|wellness|doctor|សុខភាព|ហាត់ប្រាណ|គេង|ទម្លាប់)/u', $combined)) {
            $detectedCategory = 'Personal';
            $tags = ['wellness', 'habit', 'tracking'];
            $subtasks = $isKhmer ? [
                ['title' => "កំណត់ baseline, limitation និងគោលដៅដែលអាចវាស់បានសម្រាប់ {$title}", 'estimated_minutes' => 15],
                ['title' => 'ជ្រើសរើសសកម្មភាពតូច និងកាលវិភាគដែលអាចអនុវត្តបានជាប់លាប់', 'estimated_minutes' => 20],
                ['title' => 'រៀបចំបរិយាកាស ឧបករណ៍ និងreminder ដើម្បីកាត់បន្ថយឧបសគ្គ', 'estimated_minutes' => 15],
                ['title' => 'អនុវត្តផែនការ និងកត់ត្រាលទ្ធផល អារម្មណ៍ និងបញ្ហា', 'estimated_minutes' => 30],
                ['title' => 'ពិនិត្យវឌ្ឍនភាពប្រចាំសប្តាហ៍ និងកែតម្រូវដោយសុវត្ថិភាព', 'estimated_minutes' => 15],
            ] : [
                ['title' => "Record a baseline, constraints, and a measurable goal for {$title}", 'estimated_minutes' => 15],
                ['title' => 'Choose a small repeatable action and a realistic schedule', 'estimated_minutes' => 20],
                ['title' => 'Prepare the environment, equipment, and reminders to reduce friction', 'estimated_minutes' => 15],
                ['title' => 'Follow the plan and track outcomes, effort, and warning signs', 'estimated_minutes' => 30],
                ['title' => 'Review progress weekly and adjust safely or seek professional guidance', 'estimated_minutes' => 15],
            ];
            $summary = $isKhmer ? 'ចាប់ផ្តើមតូច វាស់វឌ្ឍនភាព និងស្វែងរកអ្នកជំនាញពេលមានរោគសញ្ញាឬហានិភ័យ។' : 'Start small, measure consistency, and seek professional guidance for symptoms or material health risks.';
        } elseif (preg_match('/(report|tax|finance|invoice|budget|audit|expense|revenue|quarterly|accounting|ហិរញ្ញវត្ថុ|ពន្ធ|របាយការណ៍)/u', $combined)) {
            $detectedCategory = $detectedCategory ?: 'Finance';
            $tags = ['finance', 'reporting'];
            $subtasks = $isKhmer ? [
                ['title' => 'ប្រមូល និងផ្ទៀងផ្ទាត់ទិន្នន័យចំណូល-ចំណាយ និងវិក្កយបត្រ', 'estimated_minutes' => 30],
                ['title' => 'គណនាតួលេខ និងផ្ទៀងផ្ទាត់សមតុល្យគណនី (Reconcile balances)', 'estimated_minutes' => 45],
                ['title' => 'រៀបចំសេចក្តីព្រាងរបាយការណ៍ និងក្រាហ្វិកសង្ខេប', 'estimated_minutes' => 30],
                ['title' => 'ពិនិត្យចុងក្រោយ និងបញ្ជូនទៅកាន់អ្នកពាក់ព័ន្ធ', 'estimated_minutes' => 15],
            ] : [
                ['title' => 'Collect and organize transaction receipts & source data', 'estimated_minutes' => 30],
                ['title' => 'Reconcile ledger balances & calculate key metrics', 'estimated_minutes' => 45],
                ['title' => 'Draft financial summary report with breakdown charts', 'estimated_minutes' => 30],
                ['title' => 'Final review for compliance & deliver to stakeholders', 'estimated_minutes' => 15],
            ];
            $summary = $isKhmer ? 'ជំហានច្បាស់លាស់សម្រាប់របាយការណ៍ហិរញ្ញវត្ថុត្រឹមត្រូវ។' : 'Structured financial review ensuring accuracy and compliance.';
        } elseif (preg_match('/(business plan|strategy|operations|process|workflow|vendor|inventory|procurement|policy|sop|roadmap|អាជីវកម្ម|យុទ្ធសាស្ត្រ|ដំណើរការ)/u', $combined)) {
            $detectedCategory = 'Work';
            $tags = ['business', 'operations', 'measurement'];
            $subtasks = $isKhmer ? [
                ['title' => "កំណត់បញ្ហា stakeholder និងលទ្ធផលអាជីវកម្មសម្រាប់ {$title}", 'estimated_minutes' => 20],
                ['title' => 'ប្រមូល baseline data, constraints, costs និងrisks', 'estimated_minutes' => 30],
                ['title' => 'បង្កើត options ហើយប្រៀបធៀប impact, effort និងtrade-offs', 'estimated_minutes' => 35],
                ['title' => 'ជ្រើសរើសផែនការ បែងចែកម្ចាស់ការងារ timeline និងsuccess metrics', 'estimated_minutes' => 30],
                ['title' => 'អនុវត្ត pilot ពិនិត្យលទ្ធផល និងកែលម្អមុនពង្រីក', 'estimated_minutes' => 35],
            ] : [
                ['title' => "Define the problem, stakeholders, and business outcome for {$title}", 'estimated_minutes' => 20],
                ['title' => 'Collect baseline data, constraints, costs, and material risks', 'estimated_minutes' => 30],
                ['title' => 'Develop options and compare impact, effort, and trade-offs', 'estimated_minutes' => 35],
                ['title' => 'Select the plan and assign owners, timeline, and success metrics', 'estimated_minutes' => 30],
                ['title' => 'Run a pilot, review measured results, and improve before scaling', 'estimated_minutes' => 35],
            ];
            $summary = $isKhmer ? 'ចាប់ផ្តើមពី baseline និងសាកល្បង pilot មុនពង្រីកការផ្លាស់ប្តូរ។' : 'Start with a baseline and validate the change in a pilot before scaling it.';
        } elseif (preg_match('/(event|wedding|party|conference|workshop|travel|trip|vacation|booking|ព្រឹត្តិការណ៍|អាពាហ៍ពិពាហ៍|ដំណើរ|ទេសចរណ៍)/u', $combined)) {
            $detectedCategory = 'Personal';
            $tags = ['planning', 'schedule', 'logistics'];
            $subtasks = $isKhmer ? [
                ['title' => "កំណត់គោលបំណង ថវិកា កាលបរិច្ឆេទ និងអ្នកចូលរួមសម្រាប់ {$title}", 'estimated_minutes' => 20],
                ['title' => 'ស្រាវជ្រាវទីកន្លែង/ជម្រើស ពិនិត្យលក្ខខណ្ឌ និងរៀបចំ shortlist', 'estimated_minutes' => 30],
                ['title' => 'កក់ធាតុសំខាន់ៗ និងរក្សាទុក confirmations/receipts នៅកន្លែងតែមួយ', 'estimated_minutes' => 30],
                ['title' => 'បង្កើត timeline, checklist, contacts និងbackup plan', 'estimated_minutes' => 25],
                ['title' => 'ផ្ទៀងផ្ទាត់ព័ត៌មានចុងក្រោយ និងចែករំលែក itinerary/brief', 'estimated_minutes' => 15],
            ] : [
                ['title' => "Define the objective, budget, dates, and participants for {$title}", 'estimated_minutes' => 20],
                ['title' => 'Research options, compare constraints, and create a shortlist', 'estimated_minutes' => 30],
                ['title' => 'Book critical items and centralize confirmations and receipts', 'estimated_minutes' => 30],
                ['title' => 'Build the timeline, checklist, contact list, and contingency plan', 'estimated_minutes' => 25],
                ['title' => 'Reconfirm final details and share the itinerary or participant brief', 'estimated_minutes' => 15],
            ];
            $summary = $isKhmer ? 'កក់ធាតុដែលមានហានិភ័យខ្ពស់មុន និងរក្សាទុក confirmations នៅកន្លែងតែមួយ។' : 'Book high-risk dependencies first and keep every confirmation in one place.';
        } elseif (preg_match('/(study|learn|read|book|exam|course|chapter|research|រៀន|អាន|ប្រឡង|ស្រាវជ្រាវ)/u', $combined)) {
            $detectedCategory = $detectedCategory ?: 'Study';
            $tags = ['learning', 'knowledge'];
            $subtasks = $isKhmer ? [
                ['title' => 'មើលទិដ្ឋភាពទូទៅនៃមេរៀន និងកំណត់ចំណុចស្នូល', 'estimated_minutes' => 20],
                ['title' => 'អានយ៉ាងលម្អិត និងកត់ត្រាកំណត់ចំណាំសង្ខេប', 'estimated_minutes' => 40],
                ['title' => 'អនុវត្តលំហាត់ជាក់ស្តែង ឬអនុវត្តគំរូសាកល្បង', 'estimated_minutes' => 35],
                ['title' => 'ធ្វើស្វ័យតេស្ត និងពិនិត្យចំណុចដែលនៅខ្វះខាត', 'estimated_minutes' => 20],
            ] : [
                ['title' => 'Scan syllabus overview & identify key core concepts', 'estimated_minutes' => 20],
                ['title' => 'Deep read material & write structured summary notes', 'estimated_minutes' => 40],
                ['title' => 'Complete hands-on practice problems or flashcards', 'estimated_minutes' => 35],
                ['title' => 'Self-quiz to test retention & review difficult areas', 'estimated_minutes' => 20],
            ];
            $summary = $isKhmer ? 'វិធីសាស្ត្រសិក្សាផ្អែកលើ Active Recall និងការអនុវត្ត។' : 'Study workflow optimized for high retention and active recall.';
        } else {
            // General adaptive decomposition: concise for a simple action, fuller for an open-ended task.
            $detectedCategory = $detectedCategory ?: 'Work';
            $tags = ['action-plan'];
            if ($isSimpleAction) {
                $subtasks = $isKhmer ? [
                    ['title' => "ប្រមូលព័ត៌មាន ឬឯកសារដែលត្រូវការសម្រាប់ {$title}", 'estimated_minutes' => 5],
                    ['title' => "អនុវត្ត {$title} និងកត់ត្រាលទ្ធផល", 'estimated_minutes' => 15],
                    ['title' => 'ផ្ទៀងផ្ទាត់ confirmation និងកំណត់ follow-up ប្រសិនបើចាំបាច់', 'estimated_minutes' => 5],
                ] : [
                    ['title' => "Gather the exact information or materials needed for {$title}", 'estimated_minutes' => 5],
                    ['title' => "Complete {$title} and record the result", 'estimated_minutes' => 15],
                    ['title' => 'Verify confirmation and schedule a follow-up only if needed', 'estimated_minutes' => 5],
                ];
                $summary = $isKhmer ? 'ផែនការខ្លីសម្រាប់សកម្មភាពតែមួយ ដោយគ្មានជំហានបន្ថែមមិនចាំបាច់។' : 'A concise plan for a single action without unnecessary filler.';
            } else {
                $subtasks = $isKhmer ? [
                    ['title' => "កំណត់ definition of done និងវិសាលភាពសម្រាប់ {$title}", 'estimated_minutes' => 15],
                    ['title' => 'ប្រមូល prerequisites, inputs និងconstraints ដែលចាំបាច់', 'estimated_minutes' => 20],
                    ['title' => "បង្កើតលទ្ធផលដំបូងដែលអាចប្រើបានសម្រាប់ {$title}", 'estimated_minutes' => 40],
                    ['title' => 'ពិនិត្យលទ្ធផលជាមួយលក្ខខណ្ឌជោគជ័យ និងកែចំណុចខ្វះខាត', 'estimated_minutes' => 20],
                    ['title' => 'ប្រគល់លទ្ធផល កត់ត្រាសេចក្តីសម្រេច និងកំណត់ជំហានបន្ទាប់', 'estimated_minutes' => 10],
                ] : [
                    ['title' => "Define the scope and definition of done for {$title}", 'estimated_minutes' => 15],
                    ['title' => 'Gather the required inputs, prerequisites, and constraints', 'estimated_minutes' => 20],
                    ['title' => "Produce the first usable result for {$title}", 'estimated_minutes' => 40],
                    ['title' => 'Review the result against success criteria and close quality gaps', 'estimated_minutes' => 20],
                    ['title' => 'Deliver the result, record decisions, and identify the next action', 'estimated_minutes' => 10],
                ];
                $summary = $isKhmer ? 'ផែនការដែលផ្តោតលើលទ្ធផលជាក់លាក់ ការផ្ទៀងផ្ទាត់ និងការប្រគល់។' : 'A result-focused plan with explicit preparation, verification, and delivery.';
            }
        }

        $formattedSubtasks = [];
        $totalMinutes = 0;
        foreach ($subtasks as $i => $item) {
            $formattedSubtasks[] = [
                'id' => 'ai_'.($i + 1).'_'.substr(md5($title.$i.uniqid((string) mt_rand(), true)), 0, 8),
                'title' => $item['title'],
                'completed' => false,
                'estimated_minutes' => $item['estimated_minutes'],
            ];
            $totalMinutes += $item['estimated_minutes'];
        }

        return [
            'success' => true,
            'source' => 'smart_heuristic',
            'plan_type' => $resolvedPlanType,
            'outcome' => $this->breakdownOutcome($title, $resolvedPlanType, $isKhmer),
            'subtasks' => $formattedSubtasks,
            'suggested_priority' => $priority,
            'suggested_category' => $detectedCategory,
            'estimated_minutes' => $totalMinutes,
            'suggested_tags' => $tags,
            'summary' => $summary,
        ];
    }

    /**
     * Normalize model output so every plan has safe, consistent, useful fields.
     */
    protected function normalizeBreakdownResult(
        array $result,
        string $title,
        ?string $category,
        string $lang,
        string $requestedPlanType,
        string $source,
        ?string $model = null,
    ): ?array {
        $subtasks = [];

        foreach (array_slice($result['subtasks'] ?? [], 0, 7) as $index => $subtask) {
            $stepTitle = trim(strip_tags((string) ($subtask['title'] ?? '')));
            if ($stepTitle === '') {
                continue;
            }

            $subtasks[] = [
                'id' => 'ai_'.($index + 1).'_'.substr(md5($title.$stepTitle.uniqid((string) mt_rand(), true)), 0, 8),
                'title' => mb_substr($stepTitle, 0, 255),
                'completed' => false,
                'estimated_minutes' => max(5, min(240, (int) ($subtask['estimated_minutes'] ?? 20))),
            ];
        }

        if (count($subtasks) < 3) {
            return null;
        }

        $allowedTypes = ['task', 'learning', 'project', 'personal'];
        $planType = in_array($requestedPlanType, $allowedTypes, true)
            ? $requestedPlanType
            : (in_array($result['plan_type'] ?? null, $allowedTypes, true)
                ? $result['plan_type']
                : $this->resolvePlanType($title, null, $requestedPlanType));
        $allowedCategories = ['Work', 'Personal', 'Urgent', 'Design', 'Dev', 'Study', 'Finance'];
        $suggestedCategory = $category ?: ($planType === 'learning'
            ? 'Study'
            : (in_array($result['suggested_category'] ?? null, $allowedCategories, true)
                ? $result['suggested_category']
                : $this->detectCategory($title)));
        $suggestedPriority = in_array($result['suggested_priority'] ?? null, ['low', 'medium', 'high'], true)
            ? $result['suggested_priority']
            : 'medium';
        $isKhmer = $lang === 'km';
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
            'plan_type' => $planType,
            'outcome' => mb_substr(trim(strip_tags((string) ($result['outcome'] ?? ''))), 0, 500) ?: $this->breakdownOutcome($title, $planType, $isKhmer),
            'subtasks' => $subtasks,
            'suggested_priority' => $suggestedPriority,
            'suggested_category' => $suggestedCategory,
            'estimated_minutes' => array_sum(array_column($subtasks, 'estimated_minutes')),
            'suggested_tags' => $tags,
            'summary' => mb_substr(trim(strip_tags((string) ($result['summary'] ?? ''))), 0, 1000) ?: ($isKhmer
                ? 'អនុវត្តមួយជំហានម្តងៗ ហើយពិនិត្យលទ្ធផលមុនបន្តទៅជំហានបន្ទាប់។'
                : 'Complete one step at a time and verify its result before moving forward.'),
        ];
    }

    protected function resolvePlanType(string $title, ?string $description, string $requestedPlanType): string
    {
        if (in_array($requestedPlanType, ['task', 'learning', 'project', 'personal'], true)) {
            return $requestedPlanType;
        }

        $text = mb_strtolower($title.' '.($description ?? ''));

        if (preg_match('/(learn|study|course|lesson|exam|practice|tutorial|understand|រៀន|សិក្សា|ប្រឡង)/u', $text)) {
            return 'learning';
        }

        if (preg_match('/(project|build|launch|develop|design|website|application|គម្រោង|បង្កើត|រចនា)/u', $text)) {
            return 'project';
        }

        if (preg_match('/(personal|habit|health|fitness|home|family|goal|ផ្ទាល់ខ្លួន|សុខភាព|គោលដៅ)/u', $text)) {
            return 'personal';
        }

        return 'task';
    }

    protected function breakdownOutcome(string $title, string $planType, bool $isKhmer): string
    {
        if ($isKhmer) {
            return match ($planType) {
                'learning' => "យល់ដឹង និងអាចអនុវត្ត {$title} តាមរយៈការសិក្សា និងការអនុវត្តជាក់ស្តែង។",
                'project' => "បង្កើត និងប្រគល់លទ្ធផលដែលអាចប្រើបានសម្រាប់ {$title}។",
                'personal' => "សម្រេចបានវឌ្ឍនភាពដែលអាចវាស់វែងបានលើ {$title}។",
                default => "បញ្ចប់ {$title} ជាមួយលទ្ធផលដែលបានត្រួតពិនិត្យច្បាស់លាស់។",
            };
        }

        return match ($planType) {
            'learning' => "Understand and apply {$title} through focused study and hands-on practice.",
            'project' => "Build and deliver a reviewed, usable result for {$title}.",
            'personal' => "Make measurable, sustainable progress on {$title}.",
            default => "Complete {$title} with a clear, verified result.",
        };
    }
}
