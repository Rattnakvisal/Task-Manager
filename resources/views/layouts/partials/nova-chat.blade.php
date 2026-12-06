    {{-- =============================================================
        AI TASK COPILOT CHATBOT (DRAWER & FLOATING LAUNCHER)
    ============================================================== --}}

    {{-- 1. Floating Launcher Button (FAB) --}}
    <div id="ai-chatbot-launcher" class="fixed bottom-4 right-4 sm:bottom-6 sm:right-6 z-40">
        <button
            type="button"
            id="ai-chatbot-launcher-btn"
            data-icon-tone="violet"
            class="gemini-fab-btn group relative flex h-14 w-14 items-center justify-center rounded-2xl bg-white dark:bg-slate-900 text-slate-800 dark:text-white shadow-xl shadow-slate-900/10 border border-slate-200/90 dark:border-slate-800 transition-all duration-300 hover:scale-110 hover:shadow-2xl hover:border-indigo-400 dark:hover:border-indigo-500 focus:outline-none"
            aria-label="Open Nova AI"
            title="Open Nova AI (Shift + A)"
        >
            {{-- Online status dot --}}
            <span class="absolute -top-1 -right-1 flex h-3.5 w-3.5 z-20">
                <span class="absolute inline-flex h-full w-full animate-ping rounded-full bg-emerald-400 opacity-75"></span>
                <span class="relative inline-flex h-3.5 w-3.5 rounded-full border-2 border-white dark:border-slate-900 bg-emerald-500"></span>
            </span>

            {{-- NIU Lottie Animation Logo Container --}}
            <div class="pointer-events-none relative z-10 flex h-11 w-11 items-center justify-center overflow-hidden rounded-xl p-0.5 group-hover:scale-110 transition-transform duration-300" data-lottie="niu"></div>
        </button>
    </div>

    {{-- 2. Clean & Minimalist Chatbot Drawer --}}
    <div
        id="ai-chatbot-drawer"
        class="ai-chat-drawer fixed inset-x-2 bottom-2 sm:inset-x-auto sm:bottom-6 sm:right-6 z-50 hidden flex-col overflow-hidden rounded-3xl border border-slate-200/90 bg-white shadow-2xl ring-1 ring-slate-900/5 sm:w-[420px] w-auto h-[86dvh] sm:h-[620px] max-h-[calc(100dvh-1rem)] dark:border-slate-800 dark:bg-slate-900 dark:ring-white/10 dark:shadow-slate-950/70"
        role="dialog"
        aria-labelledby="ai-chat-title"
    >
        {{-- Drawer Header (Clean & Simple) --}}
        <div class="relative flex items-center justify-between border-b border-slate-100 bg-white px-4 py-3.5 text-slate-800 shadow-2xs dark:border-slate-800 dark:bg-slate-900 dark:text-white">
            <div class="flex items-center gap-3">
                {{-- Bot Avatar with animated niu.json logo --}}
                <div class="relative flex h-9 w-9 shrink-0 items-center justify-center rounded-2xl bg-indigo-50 dark:bg-indigo-950/60 border border-indigo-100 dark:border-indigo-900/50 overflow-hidden p-0.5 shadow-2xs">
                    <div class="h-8 w-8 flex items-center justify-center pointer-events-none" data-lottie="niu"></div>
                </div>
                <div>
                    <h3 id="ai-chat-title" class="text-sm font-bold text-slate-900 dark:text-white leading-tight">Nova</h3>
                    <div class="flex items-center gap-1.5 mt-0.5">
                        <span class="h-1.5 w-1.5 rounded-full bg-emerald-500"></span>
                        <span class="text-[11px] text-slate-500 dark:text-slate-400 font-medium" data-i18n="ai_chatbot_status">Online Assistant</span>
                    </div>
                </div>
            </div>

            {{-- Header Actions --}}
            <div class="flex items-center gap-1">
                {{-- AI personalization profile button --}}
                <button
                    type="button"
                    id="ai-profile-open-btn"
                    class="flex h-8 w-8 items-center justify-center rounded-xl text-slate-400 hover:text-indigo-600 hover:bg-indigo-50 dark:hover:bg-indigo-950/40 dark:hover:text-indigo-400 transition"
                    title="Personalize Nova"
                    aria-label="Personalize Nova"
                >
                    <svg viewBox="0 0 24 24" class="h-4 w-4" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                        <path d="M20 21a8 8 0 0 0-16 0"></path>
                        <circle cx="12" cy="7" r="4"></circle>
                        <path d="M19 8v6M22 11h-6"></path>
                    </svg>
                </button>

                {{-- Clear chat history button --}}
                <button
                    type="button"
                    id="ai-chat-clear-btn"
                    class="flex h-8 w-8 items-center justify-center rounded-xl text-slate-400 hover:text-rose-600 hover:bg-rose-50 dark:hover:bg-rose-950/40 dark:hover:text-rose-400 transition"
                    title="Clear Chat History"
                    aria-label="Clear chat history"
                >
                    <x-icon name="trash" class="h-3.5 w-3.5" />
                </button>

                {{-- Close / Minimize button --}}
                <button
                    type="button"
                    id="ai-chat-close-btn"
                    class="flex h-8 w-8 items-center justify-center rounded-xl text-slate-400 hover:text-slate-700 hover:bg-slate-100 dark:hover:bg-slate-800 dark:hover:text-slate-200 transition"
                    title="Close"
                    aria-label="Close chat"
                >
                    <svg viewBox="0 0 24 24" class="h-4 w-4" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                        <line x1="18" y1="6" x2="6" y2="18"></line>
                        <line x1="6" y1="6" x2="18" y2="18"></line>
                    </svg>
                </button>
            </div>
        </div>

        {{-- AI Personalization Form --}}
        <div id="ai-profile-panel" class="hidden flex-1 overflow-y-auto bg-slate-50/70 p-4 dark:bg-slate-950/40">
            <div class="mb-4">
                <div class="flex items-start gap-3">
                    <div class="flex h-10 w-10 shrink-0 items-center justify-center rounded-2xl bg-indigo-100 text-lg dark:bg-indigo-950/70">✨</div>
                    <div>
                        <h4 class="text-sm font-extrabold text-slate-900 dark:text-white" data-i18n="ai_profile_title">Personalize your AI</h4>
                        <p class="mt-1 text-[11px] leading-relaxed text-slate-500 dark:text-slate-400" data-i18n="ai_profile_desc">Tell Nova what you learn, what you do, and what kind of help you need.</p>
                    </div>
                </div>
            </div>

            <form id="ai-profile-form" class="space-y-4">
                <div class="grid grid-cols-2 gap-3">
                    <label class="block">
                        <span class="mb-1.5 block text-[11px] font-bold text-slate-700 dark:text-slate-300" data-i18n="ai_profile_occupation">Your work / role</span>
                        <select name="occupation" required class="h-10 w-full rounded-xl border border-slate-200 bg-white px-2.5 text-[11px] text-slate-700 outline-none focus:border-indigo-500 focus:ring-2 focus:ring-indigo-100 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-200 dark:focus:ring-indigo-900/30">
                            <option value="">ជ្រើសរើស / Select</option>
                            <option value="student">Student / សិស្ស-និស្សិត</option>
                            <option value="software_it">Software & IT</option>
                            <option value="education">Education / អប់រំ</option>
                            <option value="business">Business / អាជីវកម្ម</option>
                            <option value="design_creative">Design & Creative</option>
                            <option value="marketing_sales">Marketing & Sales</option>
                            <option value="finance">Finance / ហិរញ្ញវត្ថុ</option>
                            <option value="healthcare">Healthcare / សុខាភិបាល</option>
                            <option value="engineering">Engineering / វិស្វកម្ម</option>
                            <option value="government_ngo">Government / NGO</option>
                            <option value="freelancer">Freelancer</option>
                            <option value="other">Other / ផ្សេងៗ</option>
                        </select>
                    </label>
                    <label class="block">
                        <span class="mb-1.5 block text-[11px] font-bold text-slate-700 dark:text-slate-300" data-i18n="ai_profile_level">Experience level</span>
                        <select name="experience_level" required class="h-10 w-full rounded-xl border border-slate-200 bg-white px-2.5 text-[11px] text-slate-700 outline-none focus:border-indigo-500 focus:ring-2 focus:ring-indigo-100 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-200 dark:focus:ring-indigo-900/30">
                            <option value="beginner">Beginner / ដំបូង</option>
                            <option value="intermediate">Intermediate / មធ្យម</option>
                            <option value="advanced">Advanced / ខ្ពស់</option>
                        </select>
                    </label>
                </div>

                <fieldset>
                    <legend class="mb-2 text-[11px] font-bold text-slate-700 dark:text-slate-300" data-i18n="ai_profile_learning">What do you want to learn?</legend>
                    <div class="grid grid-cols-2 gap-1.5">
                        @foreach ([
                            'technology' => '💻 Technology & IT',
                            'languages' => '🌐 Languages / ភាសា',
                            'business' => '💼 Business',
                            'design_creative' => '🎨 Design & Creative',
                            'finance' => '💰 Finance',
                            'marketing_sales' => '📣 Marketing & Sales',
                            'leadership' => '🧭 Leadership',
                            'health_wellness' => '🌿 Health & Wellness',
                            'academic' => '📚 Academic / សិក្សា',
                            'life_skills' => '🛠️ Life Skills',
                            'other' => '✨ Other / ផ្សេងៗ',
                        ] as $value => $label)
                            <label class="flex cursor-pointer items-center gap-2 rounded-xl border border-slate-200 bg-white px-2.5 py-2 text-[10.5px] font-medium text-slate-600 transition hover:border-indigo-300 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300">
                                <input type="checkbox" name="learning_interests[]" value="{{ $value }}" class="h-3.5 w-3.5 rounded border-slate-300 text-indigo-600 focus:ring-indigo-500">
                                <span>{{ $label }}</span>
                            </label>
                        @endforeach
                    </div>
                </fieldset>

                <fieldset>
                    <legend class="mb-2 text-[11px] font-bold text-slate-700 dark:text-slate-300" data-i18n="ai_profile_work_skills">Skills used or needed at work</legend>
                    <div class="flex flex-wrap gap-1.5">
                        @foreach ([
                            'communication' => 'Communication',
                            'management' => 'Management',
                            'problem_solving' => 'Problem Solving',
                            'writing' => 'Writing',
                            'data_analysis' => 'Data Analysis',
                            'digital_tools' => 'Digital Tools',
                            'customer_service' => 'Customer Service',
                            'project_management' => 'Project Management',
                            'other' => 'Other',
                        ] as $value => $label)
                            <label class="cursor-pointer">
                                <input type="checkbox" name="work_skills[]" value="{{ $value }}" class="peer sr-only">
                                <span class="inline-flex rounded-full border border-slate-200 bg-white px-2.5 py-1.5 text-[10px] font-semibold text-slate-600 transition peer-checked:border-indigo-500 peer-checked:bg-indigo-50 peer-checked:text-indigo-700 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300 dark:peer-checked:border-indigo-500 dark:peer-checked:bg-indigo-950/50 dark:peer-checked:text-indigo-300">{{ $label }}</span>
                            </label>
                        @endforeach
                    </div>
                </fieldset>

                <fieldset>
                    <legend class="mb-2 text-[11px] font-bold text-slate-700 dark:text-slate-300" data-i18n="ai_profile_help">What should Nova help you with?</legend>
                    <div class="grid grid-cols-2 gap-1.5">
                        @foreach ([
                            'learning' => '📖 Learning / រៀន',
                            'work' => '💼 Work / ការងារ',
                            'personal' => '🌱 Personal / ផ្ទាល់ខ្លួន',
                            'career' => '🚀 Career',
                            'technical' => '💻 Technical',
                            'writing_translation' => '✍️ Writing & Translation',
                            'planning' => '🗓️ Planning & Decisions',
                            'creativity' => '💡 Creativity',
                        ] as $value => $label)
                            <label class="flex cursor-pointer items-center gap-2 rounded-xl border border-slate-200 bg-white px-2.5 py-2 text-[10.5px] font-medium text-slate-600 transition hover:border-indigo-300 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300">
                                <input type="checkbox" name="assistance_areas[]" value="{{ $value }}" class="h-3.5 w-3.5 rounded border-slate-300 text-indigo-600 focus:ring-indigo-500">
                                <span>{{ $label }}</span>
                            </label>
                        @endforeach
                    </div>
                </fieldset>

                <label class="block">
                    <span class="mb-1.5 block text-[11px] font-bold text-slate-700 dark:text-slate-300" data-i18n="ai_profile_other">Other goals or needs (optional)</span>
                    <textarea name="other_needs" rows="3" maxlength="1000" data-i18n-placeholder="ai_profile_other_placeholder" placeholder="Example: Help me improve English for customer meetings..." class="w-full resize-none rounded-xl border border-slate-200 bg-white px-3 py-2.5 text-[11px] leading-relaxed text-slate-700 outline-none placeholder:text-slate-400 focus:border-indigo-500 focus:ring-2 focus:ring-indigo-100 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-200 dark:focus:ring-indigo-900/30"></textarea>
                </label>

                <p id="ai-profile-error" class="hidden rounded-xl bg-rose-50 px-3 py-2 text-[10.5px] font-medium text-rose-700 dark:bg-rose-950/40 dark:text-rose-300"></p>

                <div class="sticky bottom-0 flex items-center justify-end gap-2 border-t border-slate-200 bg-slate-50/95 pt-3 dark:border-slate-800 dark:bg-slate-950/95">
                    <button type="button" id="ai-profile-cancel-btn" class="rounded-xl px-3 py-2 text-[11px] font-bold text-slate-500 transition hover:bg-slate-200/70 hover:text-slate-700 dark:hover:bg-slate-800 dark:hover:text-slate-200" data-i18n="cancel">Cancel</button>
                    <button type="submit" id="ai-profile-save-btn" class="inline-flex items-center gap-1.5 rounded-xl bg-indigo-600 px-4 py-2 text-[11px] font-bold text-white shadow-sm transition hover:bg-indigo-700 disabled:opacity-60">
                        <span>✨</span> <span data-i18n="ai_profile_save">Save personalization</span>
                    </button>
                </div>
            </form>
        </div>

        {{-- Messages Stream Container --}}
        <div id="ai-chat-messages" class="ai-chat-scrollbar flex-1 space-y-3.5 overflow-y-auto p-4 text-xs">
            {{-- Chat history loading skeleton --}}
            <div id="ai-chat-history-skeleton" class="hidden space-y-4" role="status" aria-label="Loading conversation">
                <span class="sr-only">Loading conversation...</span>
                <div class="flex justify-end">
                    <div class="w-[68%] space-y-2 rounded-2xl rounded-tr-sm border border-slate-100 bg-white p-3 dark:border-slate-800 dark:bg-slate-900">
                        <span class="skeleton-block block h-2.5 w-full rounded-full"></span>
                        <span class="skeleton-block ml-auto block h-2.5 w-3/5 rounded-full"></span>
                    </div>
                </div>
                @for ($i = 0; $i < 3; $i++)
                    <div class="flex items-start gap-2.5">
                        <span class="skeleton-block h-8 w-8 shrink-0 rounded-2xl"></span>
                        <div class="w-[78%] space-y-2 rounded-2xl rounded-tl-sm border border-slate-100 bg-white p-3 dark:border-slate-800 dark:bg-slate-900">
                            <span class="skeleton-block block h-2.5 w-1/3 rounded-full"></span>
                            <span class="skeleton-block block h-2.5 w-full rounded-full"></span>
                            <span class="skeleton-block block h-2.5 w-4/5 rounded-full"></span>
                        </div>
                    </div>
                @endfor
            </div>

            {{-- Welcome Card (Clean, Simple & Friendly) --}}
            <div id="ai-chat-welcome" class="flex flex-col items-center justify-center text-center py-6 px-3">
                {{-- Centerpiece Animated niu.json Mascot --}}
                <div class="relative mb-3 flex h-20 w-20 items-center justify-center rounded-3xl bg-indigo-50/80 dark:bg-indigo-950/40 border border-indigo-100 dark:border-indigo-900/50 p-1 shadow-sm">
                    <div class="relative z-10 flex h-16 w-16 items-center justify-center overflow-hidden pointer-events-none" data-lottie="niu"></div>
                </div>

                <h4 class="text-base font-bold text-slate-900 dark:text-white" data-i18n="ai_welcome_title">
                    How can I help you today?
                </h4>
                <p class="mt-1 text-xs leading-relaxed text-slate-500 dark:text-slate-400 max-w-xs" data-i18n="ai_welcome_desc">
                    Ask me about IT, learning, work, personal planning, or your tasks.
                </p>

                {{-- Clean Suggestion Pills --}}
                <div class="mt-5 flex flex-wrap justify-center gap-2 max-w-xs">
                    <button type="button" id="ai-profile-welcome-btn" class="inline-flex items-center gap-1.5 rounded-full border border-indigo-200 bg-indigo-50 px-3 py-1.5 text-xs font-semibold text-indigo-700 shadow-2xs transition hover:border-indigo-400 hover:bg-indigo-100 dark:border-indigo-800 dark:bg-indigo-950/50 dark:text-indigo-300">
                        <span>✨</span> <span data-i18n="ai_profile_button">Personalize Nova</span>
                    </button>
                    <button type="button" class="ai-suggestion-chip inline-flex items-center gap-1.5 rounded-full border border-slate-200 bg-white px-3 py-1.5 text-xs font-medium text-slate-700 shadow-2xs transition hover:border-indigo-400 hover:text-indigo-600 hover:scale-102 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300 dark:hover:border-indigo-500 dark:hover:text-indigo-400" data-prompt="Teach me an IT topic for a beginner: " data-prompt-km="បង្រៀនខ្ញុំអំពីប្រធានបទ IT សម្រាប់អ្នកចាប់ផ្តើម៖ ">
                        <span>💻</span> <span data-i18n="ai_learn_it">Learn IT</span>
                    </button>
                    <button type="button" class="ai-suggestion-chip inline-flex items-center gap-1.5 rounded-full border border-slate-200 bg-white px-3 py-1.5 text-xs font-medium text-slate-700 shadow-2xs transition hover:border-indigo-400 hover:text-indigo-600 hover:scale-102 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300 dark:hover:border-indigo-500 dark:hover:text-indigo-400" data-prompt="Help me plan this work goal: " data-prompt-km="ជួយខ្ញុំរៀបចំផែនការគោលដៅការងារនេះ៖ ">
                        <span>💼</span> <span data-i18n="ai_work_help">Work Help</span>
                    </button>
                    <button type="button" class="ai-suggestion-chip inline-flex items-center gap-1.5 rounded-full border border-slate-200 bg-white px-3 py-1.5 text-xs font-medium text-slate-700 shadow-2xs transition hover:border-indigo-400 hover:text-indigo-600 hover:scale-102 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300 dark:hover:border-indigo-500 dark:hover:text-indigo-400" data-prompt="Help me organize this personal goal: " data-prompt-km="ជួយខ្ញុំរៀបចំគោលដៅផ្ទាល់ខ្លួននេះ៖ ">
                        <span>🌱</span> <span data-i18n="ai_personal_plan">Personal Plan</span>
                    </button>
                    <button type="button" class="ai-suggestion-chip inline-flex items-center gap-1.5 rounded-full border border-slate-200 bg-white px-3 py-1.5 text-xs font-medium text-slate-700 shadow-2xs transition hover:border-indigo-400 hover:text-indigo-600 hover:scale-102 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300 dark:hover:border-indigo-500 dark:hover:text-indigo-400" data-prompt="create task: " data-prompt-km="បង្កើតកិច្ចការ៖ ">
                        <span>➕</span> <span data-i18n="ai_new_task">New Task</span>
                    </button>
                </div>
            </div>

            {{-- Dynamic Message Bubbles rendered by JavaScript --}}
            <div id="ai-chat-thread" class="space-y-3"></div>

            {{-- Typing Indicator with Animated niu.json Logo --}}
            <div id="ai-chat-typing" class="hidden items-center gap-2.5 pt-1 text-slate-400">
                <div class="relative flex h-7 w-7 shrink-0 items-center justify-center rounded-xl overflow-hidden bg-indigo-50 dark:bg-indigo-950/60 border border-indigo-200/60 dark:border-indigo-800/60 p-0.5" data-lottie="niu"></div>
                <div class="flex items-center gap-1.5 rounded-2xl rounded-tl-xs bg-slate-100 px-3.5 py-2 text-slate-600 dark:bg-slate-800 dark:text-slate-300 border border-slate-200/60 dark:border-slate-700/60">
                    <span class="text-[11px] font-semibold mr-1 text-indigo-600 dark:text-indigo-400" data-i18n="ai_thinking">Nova is thinking</span>
                    <span class="typing-dot"></span>
                    <span class="typing-dot"></span>
                    <span class="typing-dot"></span>
                </div>
            </div>
        </div>

        {{-- Quick suggestion pills strip above input --}}
        <div id="ai-chat-tools" class="ai-prompts-bar no-scrollbar flex items-center gap-1.5 overflow-x-auto border-t border-slate-100 bg-slate-50/70 px-3 py-2 dark:border-slate-800 dark:bg-slate-900/60">
            <button type="button" class="ai-quick-btn shrink-0 inline-flex items-center gap-1 rounded-full border border-slate-200/80 bg-white px-2.5 py-1 text-[11px] font-medium text-slate-600 transition hover:border-indigo-300 hover:text-indigo-600 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300 dark:hover:border-indigo-500" data-prompt="standup">
                <span>☀️</span> <span data-i18n="ai_standup">Standup</span>
            </button>
            <button type="button" class="ai-quick-btn shrink-0 inline-flex items-center gap-1 rounded-full border border-slate-200/80 bg-white px-2.5 py-1 text-[11px] font-medium text-slate-600 transition hover:border-indigo-300 hover:text-indigo-600 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300 dark:hover:border-indigo-500" data-prompt="overdue">
                <span>⚠️</span> <span data-i18n="ai_overdue">Overdue</span>
            </button>
            <button type="button" class="ai-quick-btn shrink-0 inline-flex items-center gap-1 rounded-full border border-slate-200/80 bg-white px-2.5 py-1 text-[11px] font-medium text-slate-600 transition hover:border-indigo-300 hover:text-indigo-600 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300 dark:hover:border-indigo-500" data-prompt="Teach me an IT topic: " data-prompt-km="បង្រៀនខ្ញុំអំពីប្រធានបទ IT៖ ">
                <span>💻</span> <span data-i18n="ai_learn_it">Learn IT</span>
            </button>
            <button type="button" class="ai-quick-btn shrink-0 inline-flex items-center gap-1 rounded-full border border-slate-200/80 bg-white px-2.5 py-1 text-[11px] font-medium text-slate-600 transition hover:border-indigo-300 hover:text-indigo-600 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300 dark:hover:border-indigo-500" data-prompt="Help me with this work task: " data-prompt-km="ជួយខ្ញុំជាមួយការងារនេះ៖ ">
                <span>💼</span> <span data-i18n="ai_work_help">Work Help</span>
            </button>
            <button type="button" class="ai-quick-btn shrink-0 inline-flex items-center gap-1 rounded-full border border-slate-200/80 bg-white px-2.5 py-1 text-[11px] font-medium text-slate-600 transition hover:border-indigo-300 hover:text-indigo-600 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300 dark:hover:border-indigo-500" data-prompt="Help me organize this personal goal: " data-prompt-km="ជួយខ្ញុំរៀបចំគោលដៅផ្ទាល់ខ្លួននេះ៖ ">
                <span>🌱</span> <span data-i18n="ai_personal_plan">Personal Plan</span>
            </button>
            <button type="button" class="ai-quick-btn shrink-0 inline-flex items-center gap-1 rounded-full border border-slate-200/80 bg-white px-2.5 py-1 text-[11px] font-medium text-slate-600 transition hover:border-indigo-300 hover:text-indigo-600 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300 dark:hover:border-indigo-500" data-prompt="create task: " data-prompt-km="បង្កើតកិច្ចការ៖ ">
                <span>➕</span> <span data-i18n="ai_new_task">New Task</span>
            </button>
            <button type="button" class="ai-quick-btn shrink-0 inline-flex items-center gap-1 rounded-full border border-slate-200/80 bg-white px-2.5 py-1 text-[11px] font-medium text-slate-600 transition hover:border-indigo-300 hover:text-indigo-600 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300 dark:hover:border-indigo-500" data-prompt="breakdown: " data-prompt-km="បំបែក៖ ">
                <span>📋</span> <span data-i18n="ai_breakdown">Breakdown</span>
            </button>
        </div>

        {{-- Input Footer Form --}}
        <div id="ai-chat-composer" class="border-t border-slate-100 bg-white p-3 dark:border-slate-800 dark:bg-slate-900">
            <form id="ai-chat-form" class="flex items-center gap-2">
                <div class="relative flex-1 flex items-center">
                    <input
                        type="text"
                        id="ai-chat-input"
                        placeholder="Ask Nova about work, learning, life, or anything else..."
                        data-i18n-placeholder="ai_ask_placeholder"
                        class="h-10 w-full rounded-2xl border border-slate-200 bg-slate-50/80 pl-3.5 pr-8 text-[16px] sm:text-xs text-slate-800 outline-none transition placeholder:text-slate-400 focus:border-indigo-500 focus:bg-white focus:ring-2 focus:ring-indigo-100 dark:border-slate-700 dark:bg-slate-800 dark:text-white dark:focus:ring-indigo-900/30"
                        autocomplete="off"
                    >
                    <span class="pointer-events-none absolute right-3 text-slate-400">
                        <kbd class="text-[9.5px] font-sans text-slate-400 border border-slate-200 rounded px-1 py-0.5 dark:border-slate-700">↵</kbd>
                    </span>
                </div>
                <button
                    type="submit"
                    id="ai-chat-send-btn"
                    class="inline-flex h-10 w-10 shrink-0 items-center justify-center rounded-2xl bg-indigo-600 text-white shadow-sm transition hover:bg-indigo-700 active:scale-95 disabled:opacity-50"
                    aria-label="Send message"
                >
                    <svg viewBox="0 0 24 24" class="h-4 w-4" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round">
                        <line x1="22" y1="2" x2="11" y2="13"></line>
                        <polygon points="22 2 15 22 11 13 2 9 22 2"></polygon>
                    </svg>
                </button>
            </form>
            <div class="mt-2 flex items-center justify-between px-1 text-[10px] text-slate-400">
                <span>Shift+A to toggle</span>
                <span class="font-medium text-slate-500 dark:text-slate-400">Nova • Powered by Gemini</span>
            </div>
        </div>
    </div>
