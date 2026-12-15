@extends('layouts.app')

@section('title', 'My Profile - WorkMind')

@section('content')
    @php
        $initials = collect(preg_split('/\s+/', trim($user->name)))
            ->filter()
            ->take(2)
            ->map(fn ($part) => mb_strtoupper(mb_substr($part, 0, 1)))
            ->implode('');
        $skillsValue = old('skills', implode(', ', $profile->skills ?? []));
        $interestsValue = old('interests', implode(', ', $profile->interests ?? []));
        $visibleSections = old('profile_sections', $selectedSections);
        $visibleSections = is_array($visibleSections) ? $visibleSections : [];
        $locationSummary = collect([$profile->city, $profile->country])->filter()->implode(', ');
        $workSummary = collect([$profile->job_title, $profile->company])->filter()->implode(' @ ');
        $studySummary = collect([
            $profile->education_level ? ucfirst(str_replace('_', ' ', $profile->education_level)) : null,
            $profile->institution,
        ])->filter()->implode(' · ');
    @endphp

    <div class="mx-auto max-w-[1450px] space-y-0" data-profile-page>
        {{-- Cover --}}
        <section class="profile-cover relative min-h-56 overflow-hidden rounded-t-3xl bg-gradient-to-r from-blue-700 via-indigo-600 to-violet-600 px-6 pb-20 pt-8 text-white sm:px-10">
            <div class="pointer-events-none absolute -left-16 -top-24 h-72 w-72 rounded-full bg-white/10"></div>
            <div class="pointer-events-none absolute left-1/3 top-0 h-full w-40 -skew-x-12 bg-white/5"></div>
            <div class="pointer-events-none absolute right-12 -top-32 h-80 w-80 rounded-full border-[55px] border-white/5"></div>
            <div class="relative flex items-start justify-between gap-4">
                <div>
                    <span class="inline-flex items-center gap-2 rounded-full border border-white/20 bg-white/10 px-3 py-1.5 text-xs font-bold backdrop-blur-sm">
                        <span class="h-2 w-2 rounded-full bg-cyan-300"></span>
                        <span data-i18n="prof_badge">WorkMind Profile</span>
                    </span>
                    <h1 class="mt-4 text-2xl font-extrabold sm:text-3xl" data-i18n="prof_hero_title">Your personal workspace identity</h1>
                    <p class="mt-2 max-w-xl text-sm leading-6 text-blue-100" data-i18n="prof_hero_desc">Connect your personal, work, study, and other information so WorkMind and Nova can support you better.</p>
                </div>
                <span class="hidden rounded-xl border border-white/20 bg-white/10 px-3 py-2 text-xs font-semibold backdrop-blur-sm sm:inline-flex" data-i18n="prof_private_badge">Private to your account</span>
            </div>
        </section>

        <div class="relative -mt-12 grid gap-6 px-4 pb-8 sm:px-7 xl:grid-cols-[290px_minmax(0,1fr)]">
            {{-- Profile summary --}}
            <aside class="self-start overflow-hidden rounded-2xl border border-slate-200 bg-white shadow-xl shadow-slate-950/5 dark:border-slate-800 dark:bg-slate-900">
                <div class="p-5 text-center">
                    <div class="relative mx-auto h-24 w-24">
                        <label for="profile-avatar-input" class="group relative flex h-24 w-24 cursor-pointer items-center justify-center overflow-hidden rounded-full border-4 border-white bg-gradient-to-br from-blue-100 to-indigo-200 text-2xl font-extrabold text-blue-700 shadow-lg transition hover:ring-4 hover:ring-blue-500/20 dark:border-slate-900 dark:from-blue-950 dark:to-indigo-900 dark:text-blue-300" title="Change profile photo">
                            @if ($profile->avatar_data)
                                <img src="{{ $profile->avatar_data }}" alt="{{ $user->name }}" class="h-full w-full object-cover" data-profile-avatar-preview>
                            @else
                                <span data-profile-avatar-initials>{{ $initials ?: 'WM' }}</span>
                                <img src="" alt="{{ $user->name }}" class="hidden h-full w-full object-cover" data-profile-avatar-preview>
                            @endif
                            <span class="pointer-events-none absolute inset-0 flex items-center justify-center bg-slate-950/35 text-[11px] font-bold text-white opacity-0 transition group-hover:opacity-100">Change</span>
                        </label>
                        <label for="profile-avatar-input" class="absolute bottom-0 right-0 flex h-8 w-8 cursor-pointer items-center justify-center rounded-full border-2 border-white bg-blue-600 text-white shadow-md transition hover:bg-blue-700 dark:border-slate-900" title="Upload profile photo" aria-label="Upload profile photo">
                            <svg viewBox="0 0 24 24" class="h-3.5 w-3.5" fill="none" stroke="currentColor" stroke-width="2.2"><path d="M23 19a2 2 0 0 1-2 2H3a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2h4l2-3h6l2 3h4a2 2 0 0 1 2 2z"/><circle cx="12" cy="13" r="4"/></svg>
                        </label>
                    </div>
                    <h2 class="mt-3 text-base font-extrabold text-slate-950 dark:text-white">{{ $user->name }}</h2>
                    <p class="mt-1 text-xs text-slate-500 dark:text-slate-400">{{ $profile->headline ?: 'Add a professional headline' }}</p>
                    <p class="mt-1 truncate text-[11px] text-slate-400">{{ $user->email }}</p>

                    <div class="mt-3 flex flex-wrap items-center justify-center gap-2">
                        <form method="POST" action="{{ route('profile.avatar.update') }}" enctype="multipart/form-data" data-profile-avatar-form>
                            @csrf
                            <input id="profile-avatar-input" type="file" name="avatar" accept="image/jpeg,image/png,image/webp,image/gif" class="sr-only" data-profile-avatar-input>
                            <input type="hidden" name="avatar_data" value="" data-profile-avatar-data>
                            <label for="profile-avatar-input" class="inline-flex cursor-pointer items-center gap-1.5 rounded-full border border-slate-200 bg-slate-50 px-3 py-1.5 text-[11px] font-bold text-slate-700 transition hover:border-blue-400 hover:bg-blue-50 hover:text-blue-700 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-200 dark:hover:border-blue-600 dark:hover:text-blue-300">
                                <svg viewBox="0 0 24 24" class="h-3.5 w-3.5" fill="none" stroke="currentColor" stroke-width="2"><path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4"/><polyline points="17 8 12 3 7 8"/><line x1="12" y1="3" x2="12" y2="15"/></svg>
                                <span data-i18n="{{ $profile->avatar_data ? 'prof_change_photo' : 'prof_upload_photo' }}">{{ $profile->avatar_data ? 'Change photo' : 'Upload photo' }}</span>
                            </label>
                        </form>
                        @if ($profile->avatar_data)
                            <form method="POST" action="{{ route('profile.avatar.destroy') }}">
                                @csrf
                                @method('DELETE')
                                <button type="submit" class="inline-flex items-center gap-1 rounded-full border border-rose-200 bg-rose-50 px-2.5 py-1.5 text-[11px] font-bold text-rose-600 transition hover:bg-rose-100 dark:border-rose-900/60 dark:bg-rose-950/40 dark:text-rose-300">
                                    <span data-i18n="prof_remove_photo">Remove</span>
                                </button>
                            </form>
                        @endif
                    </div>
                </div>

                <div class="grid grid-cols-2 border-y border-slate-100 dark:border-slate-800">
                    <div class="border-r border-slate-100 px-3 py-3 text-center dark:border-slate-800">
                        <p class="text-lg font-extrabold text-slate-900 dark:text-white">{{ $totalTasks }}</p>
                        <p class="text-[10px] font-semibold uppercase tracking-wide text-slate-400" data-i18n="prof_tasks_count">Tasks</p>
                    </div>
                    <div class="px-3 py-3 text-center">
                        <p class="text-lg font-extrabold text-emerald-600">{{ $completedTasks }}</p>
                        <p class="text-[10px] font-semibold uppercase tracking-wide text-slate-400" data-i18n="completed">Completed</p>
                    </div>
                </div>

                <div class="space-y-3 p-5">
                    <div class="flex items-center justify-between text-xs">
                        <span class="font-bold text-slate-600 dark:text-slate-300" data-i18n="ob_profile_completion">Profile completion</span>
                        <span class="font-extrabold text-blue-600 dark:text-blue-400">{{ $profileCompletion }}%</span>
                    </div>
                    <div class="h-2 overflow-hidden rounded-full bg-slate-100 dark:bg-slate-800">
                        <div class="h-full rounded-full bg-gradient-to-r from-blue-500 to-indigo-500 transition-all" style="width: {{ $profileCompletion }}%"></div>
                    </div>
                    <p class="text-[10.5px] leading-5 text-slate-400" data-i18n="prof_completion_hint">A complete profile gives Nova better context for work, learning, and personal guidance.</p>
                </div>

                @if ($locationSummary || $workSummary || $studySummary || ! empty($profile->skills))
                    <div class="space-y-2.5 border-t border-slate-100 px-5 py-4 text-xs dark:border-slate-800">
                        <p class="text-[10px] font-extrabold uppercase tracking-wider text-slate-400" data-i18n="prof_snapshot">Profile Snapshot</p>
                        @if ($locationSummary)
                            <div class="flex items-start justify-between gap-2">
                                <span class="font-semibold text-slate-400" data-i18n="prof_location">Location</span>
                                <span class="text-right font-bold text-slate-700 dark:text-slate-200">{{ $locationSummary }}</span>
                            </div>
                        @endif
                        @if ($workSummary && in_array('work', $visibleSections, true))
                            <div class="flex items-start justify-between gap-2">
                                <span class="font-semibold text-slate-400" data-i18n="ob_area_work">Work</span>
                                <span class="text-right font-bold text-slate-700 dark:text-slate-200">{{ $workSummary }}</span>
                            </div>
                        @endif
                        @if ($studySummary && in_array('study', $visibleSections, true))
                            <div class="flex items-start justify-between gap-2">
                                <span class="font-semibold text-slate-400" data-i18n="ob_area_study">Study</span>
                                <span class="text-right font-bold text-slate-700 dark:text-slate-200">{{ $studySummary }}</span>
                            </div>
                        @endif
                        @if (! empty($profile->skills) && in_array('other', $visibleSections, true))
                            <div class="pt-1">
                                <p class="mb-1.5 font-semibold text-slate-400" data-i18n="ob_skills">Skills</p>
                                <div class="flex flex-wrap gap-1.5">
                                    @foreach (array_slice($profile->skills, 0, 6) as $skill)
                                        <span class="rounded-full bg-blue-50 px-2.5 py-0.5 text-[10.5px] font-bold text-blue-700 dark:bg-blue-950/60 dark:text-blue-300">{{ $skill }}</span>
                                    @endforeach
                                </div>
                            </div>
                        @endif
                    </div>
                @endif
            </aside>

            {{-- Settings card --}}
            <section class="overflow-hidden rounded-2xl border border-slate-200 bg-white shadow-xl shadow-slate-950/5 dark:border-slate-800 dark:bg-slate-900">
                <div class="border-b border-slate-200 px-4 pt-3 dark:border-slate-800 sm:px-6">
                    <div class="no-scrollbar flex gap-1 overflow-x-auto" role="tablist" aria-label="Profile sections">
                        @foreach ([
                            'personal' => ['user', 'prof_tab_personal', 'Personal'],
                            'work' => ['project', 'ob_area_work', 'Work'],
                            'study' => ['clipboard', 'ob_area_study', 'Study'],
                            'other' => ['sparkles', 'prof_tab_other', 'Other'],
                            'security' => ['shield', 'prof_tab_security', 'Security'],
                        ] as $tab => [$icon, $i18nKey, $label])
                            @php
                                $isOptionalTab = in_array($tab, ['work', 'study', 'other'], true);
                            @endphp
                            <button type="button" role="tab" data-profile-tab="{{ $tab }}" @if ($isOptionalTab) data-profile-optional-tab @endif aria-controls="profile-panel-{{ $tab }}" aria-selected="{{ $tab === 'personal' ? 'true' : 'false' }}"
                                class="profile-tab {{ $isOptionalTab && !in_array($tab, $visibleSections, true) ? 'hidden' : 'inline-flex' }} shrink-0 items-center gap-2 border-b-2 px-4 py-3 text-xs font-bold transition {{ $tab === 'personal' ? 'border-blue-600 text-blue-600 dark:text-blue-400' : 'border-transparent text-slate-400 hover:text-slate-700 dark:hover:text-slate-200' }}">
                                <x-icon :name="$icon" class="h-3.5 w-3.5" />
                                <span data-i18n="{{ $i18nKey }}">{{ $label }}</span>
                            </button>
                        @endforeach
                    </div>
                </div>

                <form method="POST" action="{{ route('profile.update') }}" class="p-5 sm:p-7" data-profile-form data-otp-send-url="{{ route('profile.otp.send', [], false) }}" data-otp-verify-url="{{ route('profile.otp.verify', [], false) }}">
                    @csrf
                    @method('PUT')
                    <input type="hidden" name="section" value="personal" data-profile-section>
                    <input type="hidden" name="otp_verification_token" value="" data-profile-otp-token>

                    @if ($errors->any())
                        <div class="mb-5 rounded-2xl border border-rose-200 bg-rose-50 p-4 text-xs text-rose-700 dark:border-rose-900 dark:bg-rose-950/40 dark:text-rose-300" role="alert">
                            <p class="font-extrabold" data-i18n="ob_review_errors">Please review the highlighted information.</p>
                            <ul class="mt-1.5 list-inside list-disc space-y-0.5">
                                @foreach ($errors->all() as $error)
                                    <li>{{ $error }}</li>
                                @endforeach
                            </ul>
                        </div>
                    @endif

                    <div id="profile-panel-personal" data-profile-panel="personal" role="tabpanel" class="space-y-5">
                        <div>
                            <h3 class="text-lg font-extrabold text-slate-950 dark:text-white" data-i18n="prof_personal_title">Personal information</h3>
                            <p class="mt-1 text-xs leading-5 text-slate-500" data-i18n="prof_personal_desc">Add your basic information, then choose one or more profile areas. Only your selected areas will appear above.</p>
                        </div>
                        <fieldset>
                            <legend class="profile-label"><span data-i18n="prof_use_for">What will you use WorkMind for?</span> <b>*</b></legend>
                            <p class="mb-3 text-[11px] leading-5 text-slate-400" data-i18n="prof_areas_hint">Select one, two, or all three, then save Personal information to update the tabs above.</p>
                            <div class="grid gap-3 sm:grid-cols-3">
                                @foreach ([
                                    'work' => ['project', 'ob_area_work', 'Work', 'prof_area_work_desc', 'Career, company, and professional goals'],
                                    'study' => ['clipboard', 'ob_area_study', 'Study', 'prof_area_study_desc', 'Education, courses, and learning goals'],
                                    'other' => ['sparkles', 'prof_tab_other', 'Other', 'prof_area_other_desc', 'Skills, interests, and portfolio'],
                                ] as $area => [$icon, $labelKey, $label, $descKey, $description])
                                    <label class="profile-area-option cursor-pointer">
                                        <input type="checkbox" name="profile_sections[]" value="{{ $area }}" data-profile-section-choice class="peer sr-only" @checked(in_array($area, $visibleSections, true))>
                                        <span class="flex h-full gap-3 rounded-xl border border-slate-200 bg-slate-50 p-3.5 transition hover:border-blue-300 hover:bg-blue-50/60 peer-checked:border-blue-500 peer-checked:bg-blue-50 peer-checked:ring-2 peer-checked:ring-blue-500/10 dark:border-slate-700 dark:bg-slate-800/60 dark:hover:border-blue-700 dark:hover:bg-blue-950/30 dark:peer-checked:border-blue-500 dark:peer-checked:bg-blue-950/40">
                                            <span class="flex h-9 w-9 shrink-0 items-center justify-center rounded-lg bg-white text-slate-500 shadow-sm peer-checked:text-blue-600 dark:bg-slate-900 dark:text-slate-400">
                                                <x-icon :name="$icon" class="h-4 w-4" />
                                            </span>
                                            <span>
                                                <span class="block text-xs font-extrabold text-slate-800 dark:text-white" data-i18n="{{ $labelKey }}">{{ $label }}</span>
                                                <span class="mt-1 block text-[10px] leading-4 text-slate-400" data-i18n="{{ $descKey }}">{{ $description }}</span>
                                            </span>
                                        </span>
                                    </label>
                                @endforeach
                            </div>
                            @error('profile_sections')
                                <p class="mt-2 text-xs font-semibold text-rose-500">{{ $message }}</p>
                            @enderror
                        </fieldset>
                        <div class="grid gap-4 md:grid-cols-2">
                            <label class="block md:col-span-2">
                                <span class="profile-label"><span data-i18n="ob_full_name">Full name</span> <b>*</b></span>
                                <input type="text" name="name" value="{{ old('name', $user->name) }}" maxlength="100" required class="profile-input">
                            </label>
                            <label class="block">
                                <span class="profile-label" data-i18n="prof_email">Email address</span>
                                <input type="email" value="{{ $user->email }}" disabled class="profile-input opacity-70">
                                <span class="mt-1 flex items-center justify-between gap-2 text-[10px] text-slate-400">
                                    <span data-i18n="prof_email_locked">Your sign-in email can be changed in Security with OTP.</span>
                                    <button type="button" data-open-security-tab class="font-bold text-blue-600 hover:underline dark:text-blue-400" data-i18n="prof_change_in_security">Change</button>
                                </span>
                            </label>
                            <label class="block">
                                <span class="profile-label" data-i18n="prof_headline">Professional headline</span>
                                <input type="text" name="headline" value="{{ old('headline', $profile->headline) }}" maxlength="160" placeholder="e.g. Designer, student, or business owner" class="profile-input">
                            </label>
                            <label class="block md:col-span-2">
                                <span class="profile-label" data-i18n="prof_about">About you</span>
                                <textarea name="bio" rows="4" maxlength="1500" placeholder="Share a short introduction, your goals, and what matters to you..." class="profile-input resize-none">{{ old('bio', $profile->bio) }}</textarea>
                            </label>
                            <label class="block">
                                <span class="profile-label" data-i18n="ob_city">City</span>
                                <input type="text" name="city" value="{{ old('city', $profile->city) }}" maxlength="100" placeholder="Phnom Penh" class="profile-input">
                            </label>
                            <label class="block">
                                <span class="profile-label" data-i18n="ob_country">Country</span>
                                <input type="text" name="country" value="{{ old('country', $profile->country) }}" maxlength="100" placeholder="Cambodia" class="profile-input">
                            </label>
                        </div>
                    </div>

                    <div id="profile-panel-work" data-profile-panel="work" role="tabpanel" class="hidden space-y-5">
                        <div>
                            <h3 class="text-lg font-extrabold text-slate-950 dark:text-white" data-i18n="ob_work_info">Work information</h3>
                            <p class="mt-1 text-xs leading-5 text-slate-500" data-i18n="prof_work_desc">Connect your current role and professional direction with Nova’s work guidance.</p>
                        </div>
                        <div class="grid gap-4 md:grid-cols-2">
                            <label class="block">
                                <span class="profile-label" data-i18n="ob_work_status">Work status</span>
                                <select name="work_status" class="profile-input profile-select">
                                    <option value="" data-i18n="ob_select_status">Select status</option>
                                    <option value="employed" @selected(old('work_status', $profile->work_status) === 'employed')>Employed</option>
                                    <option value="self_employed" @selected(old('work_status', $profile->work_status) === 'self_employed')>Self-employed</option>
                                    <option value="freelancer" @selected(old('work_status', $profile->work_status) === 'freelancer')>Freelancer</option>
                                    <option value="looking_for_work" @selected(old('work_status', $profile->work_status) === 'looking_for_work')>Looking for work</option>
                                    <option value="not_working" @selected(old('work_status', $profile->work_status) === 'not_working')>Not currently working</option>
                                </select>
                            </label>
                            <label class="block">
                                <span class="profile-label" data-i18n="ob_job_title">Job title or role</span>
                                <input type="text" name="job_title" value="{{ old('job_title', $profile->job_title) }}" maxlength="120" placeholder="e.g. Project Manager" class="profile-input">
                            </label>
                            <label class="block">
                                <span class="profile-label" data-i18n="ob_company">Company or organization</span>
                                <input type="text" name="company" value="{{ old('company', $profile->company) }}" maxlength="120" placeholder="Organization name" class="profile-input">
                            </label>
                            <label class="block">
                                <span class="profile-label" data-i18n="ob_industry">Industry</span>
                                <input type="text" name="industry" value="{{ old('industry', $profile->industry) }}" maxlength="120" placeholder="e.g. Education, Finance, Technology" class="profile-input">
                            </label>
                        </div>
                    </div>

                    <div id="profile-panel-study" data-profile-panel="study" role="tabpanel" class="hidden space-y-5">
                        <div>
                            <h3 class="text-lg font-extrabold text-slate-950 dark:text-white" data-i18n="ob_study_info">Study information</h3>
                            <p class="mt-1 text-xs leading-5 text-slate-500" data-i18n="prof_study_desc">Help Nova tailor learning plans, examples, and explanations to your education.</p>
                        </div>
                        <div class="grid gap-4 md:grid-cols-2">
                            <label class="block">
                                <span class="profile-label" data-i18n="ob_study_status">Study status</span>
                                <select name="study_status" class="profile-input profile-select">
                                    <option value="" data-i18n="ob_select_status">Select status</option>
                                    <option value="student" @selected(old('study_status', $profile->study_status) === 'student')>Currently studying</option>
                                    <option value="self_learning" @selected(old('study_status', $profile->study_status) === 'self_learning')>Self-learning</option>
                                    <option value="graduated" @selected(old('study_status', $profile->study_status) === 'graduated')>Graduated</option>
                                    <option value="not_studying" @selected(old('study_status', $profile->study_status) === 'not_studying')>Not currently studying</option>
                                </select>
                            </label>
                            <label class="block">
                                <span class="profile-label" data-i18n="ob_education_level">Education level</span>
                                <select name="education_level" class="profile-input profile-select">
                                    <option value="" data-i18n="ob_select_level">Select level</option>
                                    @foreach (['high_school' => 'High school', 'associate' => 'Associate', 'bachelor' => 'Bachelor', 'master' => 'Master', 'doctorate' => 'Doctorate', 'professional' => 'Professional training', 'other' => 'Other'] as $value => $label)
                                        <option value="{{ $value }}" @selected(old('education_level', $profile->education_level) === $value)>{{ $label }}</option>
                                    @endforeach
                                </select>
                            </label>
                            <label class="block">
                                <span class="profile-label" data-i18n="ob_institution">School or institution</span>
                                <input type="text" name="institution" value="{{ old('institution', $profile->institution) }}" maxlength="160" placeholder="Institution name" class="profile-input">
                            </label>
                            <label class="block">
                                <span class="profile-label" data-i18n="ob_field_of_study">Field of study</span>
                                <input type="text" name="field_of_study" value="{{ old('field_of_study', $profile->field_of_study) }}" maxlength="160" placeholder="e.g. Business Administration" class="profile-input">
                            </label>
                        </div>
                    </div>

                    <div id="profile-panel-other" data-profile-panel="other" role="tabpanel" class="hidden space-y-5">
                        <div>
                            <h3 class="text-lg font-extrabold text-slate-950 dark:text-white" data-i18n="prof_other_title">Skills and other information</h3>
                            <p class="mt-1 text-xs leading-5 text-slate-500" data-i18n="prof_other_desc">Add skills and interests separated by commas. These help connect your work, study, and personal goals.</p>
                        </div>
                        <div class="grid gap-4 md:grid-cols-2">
                            <div class="block md:col-span-2">
                                <label class="block">
                                    <span class="profile-label" data-i18n="ob_skills">Skills</span>
                                    <textarea name="skills" rows="3" maxlength="1000" placeholder="Communication, Laravel, English, Project Management" class="profile-input resize-none">{{ $skillsValue }}</textarea>
                                </label>
                                <div class="mt-2 flex flex-wrap gap-1.5">
                                    @foreach (['Laravel', 'Flutter', 'PostgreSQL', 'REST API', 'Git & CI/CD', 'UI/UX', 'English'] as $chip)
                                        <button type="button" data-profile-chip="skills" data-chip-value="{{ $chip }}" class="rounded-full border border-slate-200 bg-slate-50 px-2.5 py-1 text-[10.5px] font-bold text-slate-600 transition hover:border-blue-400 hover:text-blue-600 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300">+ {{ $chip }}</button>
                                    @endforeach
                                </div>
                            </div>
                            <div class="block md:col-span-2">
                                <label class="block">
                                    <span class="profile-label" data-i18n="ob_interests">Interests</span>
                                    <textarea name="interests" rows="3" maxlength="1000" placeholder="Technology, Business, Design, Personal Growth" class="profile-input resize-none">{{ $interestsValue }}</textarea>
                                </label>
                                <div class="mt-2 flex flex-wrap gap-1.5">
                                    @foreach (['AI & Tech', 'Productivity', 'Business', 'Design', 'Languages', 'Finance'] as $chip)
                                        <button type="button" data-profile-chip="interests" data-chip-value="{{ $chip }}" class="rounded-full border border-slate-200 bg-slate-50 px-2.5 py-1 text-[10.5px] font-bold text-slate-600 transition hover:border-violet-400 hover:text-violet-600 dark:border-slate-700 dark:bg-slate-800 dark:text-slate-300">+ {{ $chip }}</button>
                                    @endforeach
                                </div>
                            </div>
                            <label class="block md:col-span-2">
                                <span class="profile-label" data-i18n="ob_website">Website or portfolio</span>
                                <input type="url" name="website" value="{{ old('website', $profile->website) }}" maxlength="255" placeholder="https://your-website.com" class="profile-input">
                            </label>
                        </div>
                    </div>

                    <div class="mt-7 flex flex-col-reverse items-stretch justify-between gap-3 border-t border-slate-100 pt-5 dark:border-slate-800 sm:flex-row sm:items-center">
                        <p class="text-[10.5px] text-slate-400" data-i18n="prof_save_note">Only the section currently selected above will be saved. Saving requires email OTP verification.</p>
                        <button type="submit" class="inline-flex h-11 items-center justify-center gap-2 rounded-xl bg-blue-600 px-6 text-xs font-extrabold text-white shadow-lg shadow-blue-600/20 transition hover:bg-blue-700">
                            <svg viewBox="0 0 24 24" class="h-4 w-4" fill="none" stroke="currentColor" stroke-width="2"><path d="M19 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h11l5 5v11a2 2 0 0 1-2 2Z"/><path d="M17 21v-8H7v8M7 3v5h8"/></svg>
                            <span data-profile-save-text>Save personal information</span>
                        </button>
                    </div>
                </form>

                <div id="profile-panel-security" data-profile-panel="security" role="tabpanel" class="hidden space-y-6 p-5 sm:p-7">
                    <div>
                        <h3 class="text-lg font-extrabold text-slate-950 dark:text-white" data-i18n="prof_security_title">Account Security & OTP Verification</h3>
                        <p class="mt-1 text-xs leading-5 text-slate-500" data-i18n="prof_security_desc">Update your sign-in email or password. Every sensitive change is verified with a 6-digit email OTP.</p>
                    </div>

                    @if ($errors->any())
                        <div class="rounded-2xl border border-rose-200 bg-rose-50 p-4 text-xs text-rose-700 dark:border-rose-900 dark:bg-rose-950/40 dark:text-rose-300" role="alert">
                            <p class="font-extrabold" data-i18n="ob_review_errors">Please review the highlighted information.</p>
                            <ul class="mt-1.5 list-inside list-disc space-y-0.5">
                                @foreach ($errors->all() as $error)
                                    <li>{{ $error }}</li>
                                @endforeach
                            </ul>
                        </div>
                    @endif

                    <div class="grid gap-6 lg:grid-cols-2">
                        <form method="POST" action="{{ route('profile.email.update', [], false) }}"
                            class="space-y-4 rounded-2xl border border-slate-200 bg-slate-50/70 p-5 dark:border-slate-800 dark:bg-slate-800/40"
                            data-security-email-form
                            data-otp-send-url="{{ route('profile.otp.send', [], false) }}"
                            data-otp-verify-url="{{ route('profile.otp.verify', [], false) }}">
                            @csrf
                            @method('PUT')
                            <input type="hidden" name="otp_verification_token" value="" data-security-otp-token>

                            <div>
                                <h4 class="text-sm font-extrabold text-slate-900 dark:text-white" data-i18n="prof_change_email_title">Change email address</h4>
                                <p class="mt-1 text-[11px] leading-5 text-slate-500 dark:text-slate-400" data-i18n="prof_change_email_desc">An OTP code will be sent to your new email address to confirm ownership.</p>
                            </div>

                            <label class="block">
                                <span class="profile-label" data-i18n="prof_current_email">Current email</span>
                                <input type="email" value="{{ $user->email }}" disabled class="profile-input opacity-70">
                            </label>

                            <label class="block">
                                <span class="profile-label"><span data-i18n="prof_new_email">New email address</span> <b>*</b></span>
                                <input type="email" name="new_email" value="{{ old('new_email') }}" autocomplete="email" placeholder="new-email@example.com" required class="profile-input">
                            </label>

                            <label class="block">
                                <span class="profile-label"><span data-i18n="prof_current_password">Current password</span> <b>*</b></span>
                                <input type="password" name="current_password" autocomplete="current-password" required class="profile-input">
                            </label>

                            <button type="submit" class="inline-flex h-10 w-full items-center justify-center gap-2 rounded-xl bg-blue-600 px-4 text-xs font-extrabold text-white shadow-sm transition hover:bg-blue-700" data-i18n="prof_verify_update_email">
                                Verify OTP & Update Email
                            </button>
                        </form>

                        <form method="POST" action="{{ route('profile.password.update', [], false) }}"
                            class="space-y-4 rounded-2xl border border-slate-200 bg-slate-50/70 p-5 dark:border-slate-800 dark:bg-slate-800/40"
                            data-security-password-form
                            data-otp-send-url="{{ route('profile.otp.send', [], false) }}"
                            data-otp-verify-url="{{ route('profile.otp.verify', [], false) }}">
                            @csrf
                            @method('PUT')
                            <input type="hidden" name="otp_verification_token" value="" data-security-otp-token>

                            <div>
                                <h4 class="text-sm font-extrabold text-slate-900 dark:text-white" data-i18n="prof_change_password_title">Change password</h4>
                                <p class="mt-1 text-[11px] leading-5 text-slate-500 dark:text-slate-400" data-i18n="prof_change_password_desc">Verify a 6-digit OTP sent to your email before updating your password.</p>
                            </div>

                            <label class="block">
                                <span class="profile-label"><span data-i18n="prof_current_password">Current password</span> <b>*</b></span>
                                <input type="password" name="current_password" autocomplete="current-password" required class="profile-input">
                            </label>

                            <label class="block">
                                <span class="profile-label"><span data-i18n="prof_new_password">New password</span> <b>*</b></span>
                                <input type="password" name="password" autocomplete="new-password"
                                    minlength="8" pattern="(?=.*[a-z])(?=.*[A-Z])(?=.*[0-9])(?=.*[^A-Za-z0-9]).{8,}"
                                    title="Use at least 8 characters with uppercase, lowercase, a number, and a symbol."
                                    required class="profile-input">
                            </label>

                            <label class="block">
                                <span class="profile-label"><span data-i18n="prof_confirm_password">Confirm new password</span> <b>*</b></span>
                                <input type="password" name="password_confirmation" autocomplete="new-password" minlength="8" required class="profile-input">
                            </label>

                            <p class="text-[10.5px] leading-4 text-slate-400" data-i18n="prof_password_hint">Use 8+ characters with uppercase, lowercase, a number, and a symbol.</p>

                            <button type="submit" class="inline-flex h-10 w-full items-center justify-center gap-2 rounded-xl bg-indigo-600 px-4 text-xs font-extrabold text-white shadow-sm transition hover:bg-indigo-700" data-i18n="prof_verify_update_password">
                                Verify OTP & Update Password
                            </button>
                        </form>
                    </div>
                </div>
            </section>
        </div>
    </div>
@endsection
