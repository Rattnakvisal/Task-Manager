<?php

namespace App\Services\Ai\Concerns;

use App\Models\AiChatMessage;
use App\Models\Task;
use App\Models\User;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Str;

trait ChatsWithWorkspace
{
    /**
     * Interactive Chatbot: Handles user conversation, action execution, and task queries.
     */
    public function chat(User $user, string $message, string $lang = 'en'): array
    {
        $message = trim($message);
        $isKhmer = ($lang === 'km');

        // 1. Persist user message
        $userMsg = AiChatMessage::create([
            'user_id' => $user->id,
            'role' => 'user',
            'message' => $message,
        ]);

        // 2. Fetch user tasks context (select only needed fields to conserve memory)
        $tasks = $user->tasks()
            ->select(['id', 'user_id', 'title', 'status', 'priority', 'category', 'due_date', 'end_date', 'subtasks', 'is_pinned'])
            ->get();
        $total = $tasks->count();
        $completed = $tasks->where('status', 'completed')->count();
        $inProgress = $tasks->where('status', 'in_progress')->values();
        $pending = $tasks->where('status', 'pending')->values();
        $overdue = $tasks->filter->is_overdue->values();
        $highPriority = $tasks->where('priority', 'high')->where('status', '!=', 'completed')->values();
        $dueToday = $tasks->filter(fn ($t) => $t->due_date && $t->due_date->isToday() && $t->status !== 'completed')->values();

        $actionType = null;
        $actionData = null;
        $reply = null;
        $responseSource = 'local';
        $responseModel = null;

        // 3. Direct Intent: Task Creation
        // e.g. "create task: Review financial report #Finance !high by tomorrow"
        // or Khmer: "ជួយបង្កើត task ...", "បង្កើត task ...", "ដាក់ task ..."
        if (preg_match('/^(?:create\s+task|add\s+task|new\s+task|task|create|បង្កើតកិច្ចការ|បន្ថែម|ជួយបង្កើត(?:\s*task)?|ដាក់\s*task|បង្កើត\s*task)(?:\s*[:៖\-]\s*|\s+)(.+)$/iu', $message, $m) ||
            preg_match('/^(?:please\s+)?(?:create|add)\s+(?:a\s+)?(?:new\s+)?task\s+(?:called\s+|to\s+|for\s+)?(.+)$/i', $message, $m) ||
            preg_match('/^(?:ជួយបង្កើត|ចង់បង្កើត|បង្កើតកិច្ចការ|បង្កើត\s*task)(?:\s+មួយ)?(?:\s+ឈ្មោះ|\s+គឺ|\s*[:៖])?\s*(.+)$/iu', $message, $m)) {
            $taskInput = trim($m[1]);
            if (! empty($taskInput)) {
                $parsed = $this->parseNlp($taskInput);
                $taskTitle = mb_substr($parsed['title'], 0, 255);
                if ($taskTitle === '') {
                    $taskTitle = 'New Task';
                }

                try {
                    $breakdownResult = $this->breakdown(
                        $taskTitle,
                        null,
                        $parsed['category'] ?? 'Work',
                        $lang,
                        'auto',
                        $user,
                    );
                    $draftAttributes = [
                        'title' => $taskTitle,
                        'priority' => $parsed['priority'] ?? 'medium',
                        'category' => $parsed['category'] ?? 'Work',
                        'due_date' => $parsed['due_date'] ?? null,
                        'tags' => $parsed['tags'] ?? [],
                        'status' => 'pending',
                        'description' => 'Created via Nova in WorkMind.',
                    ];

                    $actionType = 'task_draft';
                    $actionData = $this->taskDraftActionData($draftAttributes, $breakdownResult);
                    $reply = $this->taskDraftReply($actionData, $isKhmer);
                } catch (\Throwable $e) {
                    Log::error('Failed to create task via direct chat regex: '.$e->getMessage());
                    $reply = $isKhmer
                        ? '⚠️ សូមអភ័យទោស ខ្ញុំមិនអាចបង្កើតកិច្ចការនេះបានទេដោយសារមានបញ្ហាបច្ចេកទេស។'
                        : '⚠️ Sorry, I could not create this task due to a technical error.';
                }
            }
        }

        // 3.5 Direct Intent: Complete / Mark Task Done
        // e.g. "complete task 5", "done task: Fix login bug", "finish task 12", "បញ្ចប់កិច្ចការ 5"
        if (! $reply && (
            preg_match('/^(?:complete|done|finish|mark\s+as\s+completed|mark\s+as\s+done|បញ្ចប់កិច្ចការ|បញ្ចប់|រួចរាល់|បានបញ្ចប់)(?:\s+task)?(?:\s*[:៖\-#]\s*|\s+)(.+)$/iu', $message, $m) ||
            preg_match('/^(?:task|កិច្ចការ)\s*#?(\d+)\s*(?:done|completed|finished|រួចរាល់|បានបញ្ចប់)$/iu', $message, $m)
        )) {
            $identifier = trim($m[1]);
            $taskToComplete = null;
            $activeTasks = $tasks->where('status', '!=', 'completed')->values();

            if (is_numeric($identifier)) {
                $matchingTask = $tasks->firstWhere('id', (int) $identifier);
                if (! $matchingTask) {
                    $reply = $isKhmer
                        ? "ខ្ញុំរកមិនឃើញកិច្ចការលេខ #{$identifier} ទេ។"
                        : "I couldn't find task #{$identifier}.";
                } elseif ($matchingTask->status === 'completed') {
                    $reply = $isKhmer
                        ? "កិច្ចការលេខ #{$identifier} **{$matchingTask->title}** បានបញ្ចប់រួចហើយ។"
                        : "Task #{$identifier} **{$matchingTask->title}** is already completed.";
                } else {
                    $taskToComplete = $matchingTask;
                }
            } else {
                $normalizedIdentifier = Str::lower($identifier);
                $exactMatches = $activeTasks->filter(
                    fn (Task $task) => Str::lower(trim($task->title)) === $normalizedIdentifier
                )->values();
                $matches = $exactMatches->isNotEmpty()
                    ? $exactMatches
                    : $activeTasks->filter(
                        fn (Task $task) => Str::contains(Str::lower($task->title), $normalizedIdentifier)
                    )->values();

                if ($matches->count() === 1) {
                    $taskToComplete = $matches->first();
                } elseif ($matches->count() > 1) {
                    $actionType = 'task_disambiguation';
                    $actionData = [
                        'candidates' => $matches->take(5)->map(fn (Task $task) => [
                            'id' => $task->id,
                            'title' => $task->title,
                        ])->all(),
                    ];
                    $candidateList = $matches->take(5)
                        ->map(fn (Task $task) => "#{$task->id} — {$task->title}")
                        ->implode("\n");
                    $reply = $isKhmer
                        ? "ខ្ញុំរកឃើញកិច្ចការច្រើនដែលត្រូវនឹងពាក្យនេះ។ សូមបញ្ជាក់លេខកិច្ចការ៖\n\n{$candidateList}"
                        : "I found more than one matching task. Please complete it by task number:\n\n{$candidateList}";
                } else {
                    $reply = $isKhmer
                        ? "ខ្ញុំរកមិនឃើញកិច្ចការដែលមិនទាន់បានបញ្ចប់ឈ្មោះ **{$identifier}** ទេ។"
                        : "I couldn't find an incomplete task matching **{$identifier}**.";
                }
            }

            if ($taskToComplete) {
                try {
                    $taskToComplete->update(['status' => 'completed']);
                    $actionType = 'task_completed';
                    $actionData = [
                        'task_id' => $taskToComplete->id,
                        'title' => $taskToComplete->title,
                        'priority' => $taskToComplete->priority,
                        'category' => $taskToComplete->category,
                        'status' => 'completed',
                        'task_url' => route('tasks.show', $taskToComplete, false),
                    ];

                    $reply = $isKhmer
                        ? "🎉 **អបអរសាទរ!** កិច្ចការ **{$taskToComplete->title}** ត្រូវបានសម្គាល់ថាបានបញ្ចប់រួចរាល់ (Completed)!"
                        : "🎉 **Awesome job!** Task **{$taskToComplete->title}** has been marked as completed!";
                } catch (\Throwable $e) {
                    Log::error('Failed to mark task complete in chat: '.$e->getMessage());
                }
            }
        }

        // 4. Direct Intent: Task Breakdown / Checklist
        if (! $reply && preg_match('/^(?:breakdown|break\s+down|checklist\s+for|how\s+to|បំបែក|របៀបធ្វើ)(?:\s*[:៖\-]\s*|\s+)(.+)$/iu', $message, $m)) {
            $topic = trim($m[1]);
            $breakdownResult = $this->breakdown($topic, null, null, $lang, 'auto', $user);
            $subtasks = $breakdownResult['subtasks'] ?? [];

            $actionType = 'task_breakdown';
            $actionData = [
                'subtasks' => $subtasks,
                'summary' => $breakdownResult['summary'] ?? null,
            ];

            if ($isKhmer) {
                $reply = "📋 **ផែនការបំបែកកិច្ចការ៖ {$topic}**\n\n";
                foreach ($subtasks as $idx => $subtask) {
                    $reply .= ($idx + 1).". **{$subtask['title']}** (".($subtask['estimated_minutes'] ?? 20)." នាទី)\n";
                }
            } else {
                $reply = "📋 **Actionable Breakdown for: {$topic}**\n\n";
                foreach ($subtasks as $idx => $subtask) {
                    $reply .= ($idx + 1).". **{$subtask['title']}** (".($subtask['estimated_minutes'] ?? 20)." mins)\n";
                }
            }

            if (! empty($breakdownResult['summary'])) {
                $reply .= "\n💡 *{$breakdownResult['summary']}*";
            }
        }

        // 5. Direct Intent: Overdue Tasks Query
        if (! $reply && preg_match('/\b(overdue|late|behind|ហួសកាលកំណត់|ហួសពេល)\b/iu', $message)) {
            $actionType = 'overdue_summary';
            $actionData = [
                'count' => $overdue->count(),
                'tasks' => $overdue->map(fn ($task) => [
                    'id' => $task->id,
                    'title' => $task->title,
                    'priority' => $task->priority,
                ])->take(5)->all(),
            ];

            if ($overdue->isEmpty()) {
                $reply = $isKhmer
                    ? '🎉 **អស្ចារ្យណាស់!** អ្នកមិនមានកិច្ចការណាដែលហួសកាលកំណត់នៅពេលនេះទេ។'
                    : "🎉 **You're all caught up!** You don't have any overdue tasks right now.";
            } elseif ($isKhmer) {
                $reply = "⚠️ **អ្នកមាន {$overdue->count()} កិច្ចការហួសកាលកំណត់៖**\n\n";
                foreach ($overdue->take(5) as $idx => $task) {
                    $due = $task->due_date?->format('M d') ?? 'កន្លងមក';
                    $reply .= ($idx + 1).". **{$task->title}** (ផុតកាលកំណត់៖ {$due})\n";
                }
            } else {
                $reply = "⚠️ **You have {$overdue->count()} overdue task".($overdue->count() > 1 ? 's' : '').":**\n\n";
                foreach ($overdue->take(5) as $idx => $task) {
                    $due = $task->due_date?->format('M d') ?? 'Past';
                    $reply .= ($idx + 1).". **{$task->title}** (Due: {$due})\n";
                }
            }
        }

        // 6. Direct Intent: Standup / Daily Briefing
        if (! $reply && preg_match('/\b(standup|briefing|summary|status|today|progress|សង្ខេប|របាយការណ៍|ថ្ងៃនេះ)\b/iu', $message)) {
            $brief = $this->generateStandupBrief($tasks, $lang);
            $actionType = 'standup_summary';
            $actionData = ['brief' => $brief];

            if ($isKhmer) {
                $reply = "☀️ **សង្ខេបការងារប្រចាំថ្ងៃ (AI Standup)**\n\n"
                    ."**{$brief['headline']}**\n\n"
                    ."{$brief['summary']}\n\n"
                    ."• ហួសកាលកំណត់៖ **{$brief['overdue_count']}**\n"
                    ."• អាទិភាពខ្ពស់៖ **{$brief['urgent_count']}**\n"
                    ."• ដល់កំណត់ថ្ងៃនេះ៖ **{$brief['due_today_count']}**\n\n"
                    ."🎯 **អនុសាសន៍**៖ {$brief['action_recommendation']}";
            } else {
                $reply = "☀️ **Daily AI Standup Briefing**\n\n"
                    ."**{$brief['headline']}**\n\n"
                    ."{$brief['summary']}\n\n"
                    ."• Overdue: **{$brief['overdue_count']}**\n"
                    ."• High Priority: **{$brief['urgent_count']}**\n"
                    ."• Due Today: **{$brief['due_today_count']}**\n\n"
                    ."🎯 **Action Recommendation**: {$brief['action_recommendation']}";
            }
        }

        // 7. General conversation and autonomous task creation via Gemini
        if (! $reply) {
            $apiKey = config('services.gemini.key');
            if (! empty($apiKey)) {
                $geminiResult = $this->callGeminiForChat($apiKey, $message, $user, $tasks, $lang, $userMsg->id);
                if (! empty($geminiResult)) {
                    $responseSource = 'gemini';
                    $responseModel = $geminiResult['model'] ?? null;
                    if (($geminiResult['type'] ?? '') === 'task_created') {
                        $rawTaskArgs = is_array($geminiResult['task_args'] ?? null) ? $geminiResult['task_args'] : [];
                        $taskArgs = $this->normalizeTaskToolArguments(
                            $rawTaskArgs,
                            $message,
                        );
                        $breakdownResult = $this->normalizeBreakdownResult(
                            $rawTaskArgs,
                            $taskArgs['title'],
                            $taskArgs['category'],
                            $lang,
                            'auto',
                            'gemini',
                            $responseModel,
                        ) ?? $this->smartHeuristicBreakdown(
                            $taskArgs['title'],
                            $taskArgs['description'],
                            $taskArgs['category'],
                            $lang,
                        );

                        try {
                            $draftAttributes = [
                                'title' => $taskArgs['title'],
                                'priority' => $taskArgs['priority'],
                                'category' => $taskArgs['category'],
                                'due_date' => $taskArgs['due_date'],
                                'tags' => $taskArgs['tags'],
                                'status' => 'pending',
                                'description' => $taskArgs['description'],
                            ];

                            $actionType = 'task_draft';
                            $actionData = $this->taskDraftActionData($draftAttributes, $breakdownResult);
                            $reply = $this->taskDraftReply($actionData, $isKhmer);
                        } catch (\Throwable $e) {
                            Log::error('Failed to create task from Gemini tool call: '.$e->getMessage());
                            $reply = $isKhmer
                                ? '⚠️ សូមអភ័យទោស ខ្ញុំមិនអាចបង្កើតកិច្ចការនេះបានទេដោយសារមានបញ្ហាបច្ចេកទេស។'
                                : '⚠️ Sorry, I could not create this task due to a technical error.';
                        }
                    } elseif (($geminiResult['type'] ?? '') === 'chat') {
                        $reply = $geminiResult['reply'] ?? null;
                    }
                }
            }

            // Fallback to heuristic chat if Gemini is offline or unavailable
            if (! $reply) {
                $reply = $this->smartHeuristicChat($message, $user, $tasks, $lang);
                $responseSource = 'heuristic';
                $responseModel = null;
            }
        }

        // 8. Persist assistant reply
        $botMsg = AiChatMessage::create([
            'user_id' => $user->id,
            'role' => 'assistant',
            'message' => $reply,
            'action_type' => $actionType,
            'action_data' => $actionData,
        ]);

        // 9. Prune older chat messages to prevent unbounded database bloat (keeps latest 100 messages)
        $this->pruneOldChatMessages($user, 100);

        return [
            'success' => true,
            'message' => $reply,
            'action_type' => $actionType,
            'action_data' => $actionData,
            'message_id' => $botMsg->id,
            'created_at' => $botMsg->created_at->format('h:i A'),
            'meta' => [
                'source' => $responseSource,
                'model' => $responseModel,
            ],
        ];
    }

    /**
     * Domain-aware smart heuristic chat when offline or without API key.
     */
    protected function smartHeuristicChat(string $message, User $user, Collection $tasks, string $lang): string
    {
        $isKhmer = ($lang === 'km');
        $lower = mb_strtolower($message);

        // Greetings
        if (preg_match('/^(hi|hello|hey|good\s+morning|good\s+afternoon|good\s+evening|សួស្តី|ជម្រាបសួរ)/iu', $lower)) {
            if ($isKhmer) {
                return "👋 សួស្តី **{$user->name}**! ខ្ញុំជា **Nova** ជំនួយការ AI របស់អ្នកនៅក្នុង WorkMind។\n\nខ្ញុំអាចជួយអ្នករៀន រៀបចំការងារ គ្រប់គ្រងគោលដៅ និងរៀបចំផែនការផ្ទាល់ខ្លួន។\n\nតើខ្ញុំអាចជួយអ្វីដល់អ្នកនៅថ្ងៃនេះ?";
            }

            return "👋 Hello **{$user->name}**! I'm **Nova**, your AI assistant in WorkMind for learning, work, personal planning, and task management.\n\nWhat would you like to learn, solve, or organize today?";
        }

        // About Gemini / Model Info
        if (preg_match('/(it\s+spec|it\s+info|stack|architecture|gemini|system\s+spec|model\s+spec|model|tech\s+stack|បច្ចេកវិទ្យា|ម៉ូដែល)/iu', $lower)) {
            if ($isKhmer) {
                return '✨ ខ្ញុំជា **Nova** ជំនួយការ AI នៅក្នុង WorkMind ដែលដំណើរការដោយ **Google Gemini**។ ខ្ញុំអាចជួយអ្នករៀន ធ្វើការ រៀបចំផែនការ និងគ្រប់គ្រងកិច្ចការប្រចាំថ្ងៃ។';
            }

            return "✨ I'm **Nova**, the AI assistant in WorkMind, powered by **Google Gemini**. I can help you learn, solve technical problems, plan work and personal goals, and turn your plans into tasks.\n\nFor example, ask me to explain a topic, create a learning roadmap, draft a work plan, or organize your week.";
        }

        // IT learning and technical support when the Gemini API is unavailable
        if (preg_match('/(programming|coding|network|database|cyber|cloud|docker|laravel|javascript|php|python|api|devops|linux|រៀន|កូដ|បច្ចេកវិទ្យា)/iu', $lower)) {
            if ($isKhmer) {
                return "💻 **ជំនួយផ្នែក IT**\n\nខ្ញុំអាចពន្យល់មូលដ្ឋាន បង្កើតផែនការសិក្សា ជួយរកកំហុសកូដ និងបំបែកគម្រោងជាជំហានអនុវត្ត។ សូមប្រាប់ប្រធានបទ កម្រិតបទពិសោធន៍ និងគោលដៅរបស់អ្នក ដើម្បីឱ្យខ្ញុំរៀបចំការណែនាំឱ្យសមស្រប។";
            }

            return "💻 **IT learning and technical help**\n\nI can explain fundamentals, build a learning roadmap, troubleshoot code, and turn a technical project into practical steps. Tell me the topic, your experience level, and what you want to build so I can tailor the guidance.";
        }

        // Bug / Issue triage
        if (preg_match('/(bug|error|exception|crash|500|404|fix\s+bug|debug|បញ្ហា)/iu', $lower)) {
            if ($isKhmer) {
                return "🐛 ខ្ញុំអាចជួយអ្នករៀបចំកិច្ចការសម្រាប់ដោះស្រាយបញ្ហានេះបាន! អ្នកអាចបង្កើតកិច្ចការដោយសរសេរ៖\n`create task: ដោះស្រាយបញ្ហា error !high`";
            }

            return "🐛 I can help you track and organize this fix! You can quickly add it by typing:\n`create task: Fix issue and test resolution !high`";
        }

        // Productivity tips / Pomodoro
        if (preg_match('/(tip|advice|focus|productivity|pomodoro|procrastin|time|វិធី|គន្លឹះ|ផ្តោត|ពេលវេលា)/iu', $lower)) {
            if ($isKhmer) {
                return "💡 **គន្លឹះបង្កើនផលិតភាពការងារ៖**\n\n"
                    ."1. 🍅 **Pomodoro**៖ ផ្តោតលើការងារ ២៥ នាទី រួចសម្រាក ៥ នាទី។\n"
                    ."2. 🐸 **Eat The Frog**៖ បញ្ចប់កិច្ចការដែលសំខាន់បំផុតមុនគេនៅពេលព្រឹក។\n"
                    ."3. ⚡ **ក្បួន ២ នាទី**៖ ប្រសិនបើកិច្ចការចំណាយពេលតិចជាង ២ នាទី ចូរធ្វើវាភ្លាមៗ។\n\n"
                    .'តើអ្នកចង់ឱ្យខ្ញុំជួយរៀបចំកិច្ចការបន្ទាប់របស់អ្នកដែរឬទេ?';
            }

            return "💡 **Top 3 Productivity Tips:**\n\n"
                ."1. 🍅 **Pomodoro**: Focus deeply for 25 minutes, then take a short 5-minute break.\n"
                ."2. 🐸 **Eat That Frog**: Tackle your highest priority task first thing in the morning.\n"
                ."3. ⚡ **2-Minute Rule**: If a task takes less than 2 minutes, complete it right away.\n\n"
                .'Would you like me to help you organize your next task?';
        }

        // Help / capabilities
        if (preg_match('/(help|command|what\s+can\s+you\s+do|feature|ជួយ|សមត្ថភាព)/iu', $lower)) {
            if ($isKhmer) {
                return "🤖 **ខ្ញុំអាចជួយអ្នកលើការងារដូចជា៖**\n\n"
                    ."• `create task: <ឈ្មោះកិច្ចការ> [!high/medium/low]` ដើម្បីបង្កើតកិច្ចការថ្មី\n"
                    ."• `breakdown: <កិច្ចការ>` ដើម្បីបំបែកជាជំហានតូចៗ\n"
                    ."• `overdue` ដើម្បីពិនិត្យកិច្ចការហួសកំណត់\n"
                    ."• `standup` ដើម្បីសង្ខេបការងារប្រចាំថ្ងៃ\n\n"
                    .'តើអ្នកចង់ចាប់ផ្តើមជាមួយអ្វីដែរ?';
            }

            return "🤖 **Here is how I can help:**\n\n"
                ."• **Learn IT:** explanations, examples, roadmaps, coding, debugging, cloud, databases, networking, and cybersecurity\n"
                ."• **Work:** planning, writing, summaries, analysis, meeting preparation, and technical problem-solving\n"
                ."• **Personal:** routines, study plans, decisions, schedules, and goal breakdowns\n"
                ."• **Tasks:** `create task: ...`, `breakdown: ...`, `overdue`, or `standup`\n\n"
                .'Tell me what you want to learn, solve, or organize.';
        }

        // Thank you
        if (preg_match('/(thank|thanks|អរគុណ)/iu', $lower)) {
            return $isKhmer
                ? '😊 មិនអីទេ! ខ្ញុំរីករាយជានិច្ចក្នុងការជួយអ្នក។'
                : "😊 You're very welcome! Let me know if you need anything else.";
        }

        // Default clean fallback
        if ($isKhmer) {
            return '🤖 ខ្ញុំបានទទួលសាររបស់អ្នក! អ្នកអាចសួរខ្ញុំឱ្យបង្កើតកិច្ចការ (`create task: ...`), បំបែកជំហាន (`breakdown: ...`), ឬពិនិត្យកាលវិភាគ (`standup` ឬ `overdue`)។ តើខ្ញុំអាចជួយអ្វីបាន?';
        }

        return '🤖 I can help with IT learning, work, personal planning, general questions, and your tasks. Try asking a specific question, or use `create task: ...`, `breakdown: ...`, `standup`, or `overdue`.';
    }
}
