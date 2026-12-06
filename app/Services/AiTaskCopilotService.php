<?php

namespace App\Services;

use App\Services\Ai\Concerns\CallsGemini;
use App\Services\Ai\Concerns\ChatsWithWorkspace;
use App\Services\Ai\Concerns\EnhancesTasks;
use App\Services\Ai\Concerns\GeneratesStandupBriefs;
use App\Services\Ai\Concerns\GeneratesTaskPlans;
use App\Services\Ai\Concerns\ManagesChatHistory;
use App\Services\Ai\Concerns\ManagesTaskDrafts;
use App\Services\Ai\Concerns\ParsesTaskInput;
use App\Services\Ai\Concerns\RequestsGeminiChat;
use App\Services\Ai\Concerns\RequestsGeminiPlans;

class AiTaskCopilotService
{
    use CallsGemini;
    use ChatsWithWorkspace;
    use EnhancesTasks;
    use GeneratesStandupBriefs;
    use GeneratesTaskPlans;
    use ManagesChatHistory;
    use ManagesTaskDrafts;
    use ParsesTaskInput;
    use RequestsGeminiChat;
    use RequestsGeminiPlans;

    private const DEFAULT_GEMINI_MODEL = 'gemini-4-carbon';

    private const WORKMIND_CONTEXT = <<<'TEXT'
WorkMind is a private task workspace shared by the Laravel website and Flutter Android app.
Tasks have categories, tags, priorities, due dates, end dates, and checklists. On Web, Projects & Categories groups tasks by category. Calendar shows scheduled tasks, Priority groups them by urgency, and Analytics shows progress. Focus tracks focus sessions and streaks.
Nova helps plan work, enhance tasks, generate Magic Breakdown checklists, and produce a daily standup. For requests to draft a task, WorkMind saves the draft as a task only after the user confirms it.
For WorkMind-specific answers, rely on these facts and the supplied workspace data. If details about another project, a screen, source code, or runtime behavior are missing, ask for the missing detail instead of inventing it.
TEXT;
}
