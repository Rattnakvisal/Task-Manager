<?php

namespace App\Services;

use App\Models\User;
use App\Models\UserProfile;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\DB;
use InvalidArgumentException;

class WorkspaceOnboardingService
{
    public const PROFILE_SECTIONS = ['work', 'study', 'other'];

    public const WORK_STATUSES = [
        'not_working',
        'employed',
        'self_employed',
        'freelancer',
        'looking_for_work',
    ];

    public const STUDY_STATUSES = [
        'not_studying',
        'student',
        'self_learning',
        'graduated',
    ];

    public const EDUCATION_LEVELS = [
        'high_school',
        'associate',
        'bachelor',
        'master',
        'doctorate',
        'professional',
        'other',
    ];

    public const OCCUPATIONS = [
        'student',
        'software_it',
        'education',
        'business',
        'design_creative',
        'marketing_sales',
        'finance',
        'healthcare',
        'engineering',
        'government_ngo',
        'freelancer',
        'other',
    ];

    public const EXPERIENCE_LEVELS = ['beginner', 'intermediate', 'advanced'];

    public const LEARNING_INTERESTS = [
        'technology',
        'languages',
        'business',
        'design_creative',
        'finance',
        'marketing_sales',
        'leadership',
        'health_wellness',
        'academic',
        'life_skills',
        'other',
    ];

    public const ASSISTANCE_AREAS = [
        'learning',
        'work',
        'personal',
        'career',
        'technical',
        'writing_translation',
        'planning',
        'creativity',
    ];

    public function onboardingRules(bool $allowListArrays = false): array
    {
        return [
            'name' => ['required', 'string', 'max:100'],
            'headline' => ['nullable', 'string', 'max:160'],
            'bio' => ['nullable', 'string', 'max:1500'],
            'city' => ['nullable', 'string', 'max:100'],
            'country' => ['nullable', 'string', 'max:100'],
            'profile_sections' => ['required', 'array', 'min:1', 'max:3'],
            'profile_sections.*' => ['required', 'string', 'distinct', 'in:'.implode(',', self::PROFILE_SECTIONS)],
            'work_status' => ['nullable', 'string', 'in:'.implode(',', self::WORK_STATUSES)],
            'job_title' => ['nullable', 'string', 'max:120'],
            'company' => ['nullable', 'string', 'max:120'],
            'industry' => ['nullable', 'string', 'max:120'],
            'study_status' => ['nullable', 'string', 'in:'.implode(',', self::STUDY_STATUSES)],
            'education_level' => ['nullable', 'string', 'in:'.implode(',', self::EDUCATION_LEVELS)],
            'institution' => ['nullable', 'string', 'max:160'],
            'field_of_study' => ['nullable', 'string', 'max:160'],
            'skills' => $this->listFieldRules($allowListArrays),
            'interests' => $this->listFieldRules($allowListArrays),
            'website' => ['nullable', 'url:http,https', 'max:255'],
            'occupation' => ['required', 'string', 'in:'.implode(',', self::OCCUPATIONS)],
            'experience_level' => ['required', 'string', 'in:'.implode(',', self::EXPERIENCE_LEVELS)],
            'learning_interests' => ['required', 'array', 'min:1', 'max:11'],
            'learning_interests.*' => ['string', 'distinct', 'in:'.implode(',', self::LEARNING_INTERESTS)],
            'assistance_areas' => ['required', 'array', 'min:1', 'max:8'],
            'assistance_areas.*' => ['string', 'distinct', 'in:'.implode(',', self::ASSISTANCE_AREAS)],
            'other_needs' => ['nullable', 'string', 'max:1000'],
        ];
    }

    public function mobileProfileUpdateRules(): array
    {
        return [
            'name' => ['required', 'string', 'max:100'],
            'headline' => ['sometimes', 'nullable', 'string', 'max:160'],
            'bio' => ['sometimes', 'nullable', 'string', 'max:1500'],
            'city' => ['sometimes', 'nullable', 'string', 'max:100'],
            'country' => ['sometimes', 'nullable', 'string', 'max:100'],
            'profile_sections' => ['sometimes', 'array', 'min:1', 'max:3'],
            'profile_sections.*' => ['required', 'string', 'distinct', 'in:'.implode(',', self::PROFILE_SECTIONS)],
            'work_status' => ['sometimes', 'nullable', 'string', 'in:'.implode(',', self::WORK_STATUSES)],
            'job_title' => ['sometimes', 'nullable', 'string', 'max:120'],
            'company' => ['sometimes', 'nullable', 'string', 'max:120'],
            'industry' => ['sometimes', 'nullable', 'string', 'max:120'],
            'study_status' => ['sometimes', 'nullable', 'string', 'in:'.implode(',', self::STUDY_STATUSES)],
            'education_level' => ['sometimes', 'nullable', 'string', 'in:'.implode(',', self::EDUCATION_LEVELS)],
            'institution' => ['sometimes', 'nullable', 'string', 'max:160'],
            'field_of_study' => ['sometimes', 'nullable', 'string', 'max:160'],
            'skills' => ['sometimes', ...$this->listFieldRules(true)],
            'interests' => ['sometimes', ...$this->listFieldRules(true)],
            'website' => ['sometimes', 'nullable', 'url:http,https', 'max:255'],
            'occupation' => ['sometimes', 'string', 'in:'.implode(',', self::OCCUPATIONS)],
            'experience_level' => ['sometimes', 'string', 'in:'.implode(',', self::EXPERIENCE_LEVELS)],
            'learning_interests' => ['sometimes', 'array', 'min:1', 'max:11'],
            'learning_interests.*' => ['string', 'distinct', 'in:'.implode(',', self::LEARNING_INTERESTS)],
            'assistance_areas' => ['sometimes', 'array', 'min:1', 'max:8'],
            'assistance_areas.*' => ['string', 'distinct', 'in:'.implode(',', self::ASSISTANCE_AREAS)],
            'other_needs' => ['sometimes', 'nullable', 'string', 'max:1000'],
        ];
    }

    public function completeOnboarding(User $user, array $validated): User
    {
        $profileData = collect($validated)->only([
            'headline', 'bio', 'city', 'country', 'profile_sections', 'work_status',
            'job_title', 'company', 'industry', 'study_status', 'education_level',
            'institution', 'field_of_study', 'website',
        ])->all();
        $profileData['skills'] = $this->parseList($validated['skills'] ?? null);
        $profileData['interests'] = $this->parseList($validated['interests'] ?? null);
        $profileData['onboarding_completed_at'] = now();

        $preferenceData = collect($validated)->only([
            'occupation', 'experience_level', 'learning_interests', 'assistance_areas', 'other_needs',
        ])->all();
        $preferenceData['work_skills'] = [];

        return DB::transaction(function () use ($user, $validated, $profileData, $preferenceData) {
            $user->update(['name' => $validated['name']]);
            $user->profile()->updateOrCreate(
                ['user_id' => $user->id],
                $profileData,
            );
            $user->aiPreference()->updateOrCreate(
                ['user_id' => $user->id],
                $preferenceData,
            );

            return $user->fresh(['profile', 'aiPreference']);
        });
    }

    public function updateMobileProfile(User $user, array $validated): User
    {
        $profileFields = [
            'headline', 'bio', 'city', 'country', 'profile_sections', 'work_status',
            'job_title', 'company', 'industry', 'study_status', 'education_level',
            'institution', 'field_of_study', 'website',
        ];
        $profileData = collect($validated)->only($profileFields)->all();
        if (array_key_exists('skills', $validated)) {
            $profileData['skills'] = $this->parseList($validated['skills']);
        }
        if (array_key_exists('interests', $validated)) {
            $profileData['interests'] = $this->parseList($validated['interests']);
        }

        $preferenceData = collect($validated)->only([
            'occupation', 'experience_level', 'learning_interests', 'assistance_areas', 'other_needs',
        ])->all();

        return DB::transaction(function () use ($user, $validated, $profileData, $preferenceData) {
            $user->update(['name' => $validated['name']]);

            if ($profileData !== []) {
                if (! $user->profile?->onboarding_completed_at && array_key_exists('profile_sections', $profileData)) {
                    $profileData['onboarding_completed_at'] = now();
                }
                $user->profile()->updateOrCreate(
                    ['user_id' => $user->id],
                    $profileData,
                );
            }

            if ($preferenceData !== []) {
                $existing = $user->aiPreference;
                $merged = array_merge([
                    'occupation' => $existing?->occupation ?? 'other',
                    'experience_level' => $existing?->experience_level ?? 'beginner',
                    'learning_interests' => $existing?->learning_interests ?? ['technology'],
                    'work_skills' => $existing?->work_skills ?? [],
                    'assistance_areas' => $existing?->assistance_areas ?? ['planning'],
                    'other_needs' => $existing?->other_needs,
                ], $preferenceData);

                $user->aiPreference()->updateOrCreate(
                    ['user_id' => $user->id],
                    $merged,
                );
            }

            return $user->fresh(['profile', 'aiPreference']);
        });
    }

    public function storeAvatar(User $user, UploadedFile|string $input): User
    {
        $dataUri = $this->normalizeAvatarDataUri($input);

        return DB::transaction(function () use ($user, $dataUri) {
            $attributes = ['avatar_data' => $dataUri];
            if (! $user->profile()->exists()) {
                $attributes['onboarding_completed_at'] = now();
            }
            $user->profile()->updateOrCreate(
                ['user_id' => $user->id],
                $attributes,
            );

            return $user->fresh(['profile', 'aiPreference']);
        });
    }

    public function removeAvatar(User $user): User
    {
        return DB::transaction(function () use ($user) {
            $user->profile()->updateOrCreate(
                ['user_id' => $user->id],
                ['avatar_data' => null],
            );

            return $user->fresh(['profile', 'aiPreference']);
        });
    }

    public function parseList(mixed $value): array
    {
        if ($value === null || $value === '') {
            return [];
        }

        $items = is_array($value)
            ? $value
            : (preg_split('/[,\n]+/', (string) $value) ?: []);

        return collect($items)
            ->map(fn ($item) => trim((string) $item))
            ->filter()
            ->unique(fn ($item) => mb_strtolower($item))
            ->take(20)
            ->values()
            ->all();
    }

    public function selectedSections(?UserProfile $profile): array
    {
        if (! $profile) {
            return [];
        }

        if (is_array($profile->profile_sections)) {
            return array_values(array_intersect(self::PROFILE_SECTIONS, $profile->profile_sections));
        }

        return collect([
            'work' => [$profile->work_status, $profile->job_title, $profile->company, $profile->industry],
            'study' => [$profile->study_status, $profile->education_level, $profile->institution, $profile->field_of_study],
            'other' => [$profile->skills, $profile->interests, $profile->website],
        ])->filter(fn ($fields) => collect($fields)->contains(fn ($value) => ! empty($value)))
            ->keys()
            ->all();
    }

    public function profileCompletion(User $user, ?UserProfile $profile): int
    {
        $selectedSections = $this->selectedSections($profile);
        $profileFields = [
            $user->name,
            $profile?->headline,
            $profile?->bio,
            $profile?->city,
            $profile?->country,
        ];
        if (in_array('work', $selectedSections, true)) {
            array_push($profileFields, $profile?->work_status, $profile?->job_title, $profile?->company, $profile?->industry);
        }
        if (in_array('study', $selectedSections, true)) {
            array_push($profileFields, $profile?->study_status, $profile?->education_level, $profile?->institution, $profile?->field_of_study);
        }
        if (in_array('other', $selectedSections, true)) {
            array_push($profileFields, $profile?->skills, $profile?->interests, $profile?->website);
        }

        $completedFields = collect($profileFields)->filter(fn ($value) => ! empty($value))->count();

        return (int) round(($completedFields / count($profileFields)) * 100);
    }

    public function serializeMobileUser(User $user): array
    {
        $user->loadMissing(['profile', 'aiPreference']);
        $profile = $user->profile;
        $preference = $user->aiPreference;
        $selectedSections = $this->selectedSections($profile);
        $syncSummary = app(WorkspaceSyncService::class)->summary($user);

        return [
            'id' => $user->id,
            'name' => $user->name,
            'email' => $user->email,
            'onboarding_completed' => $profile ? $profile->onboarding_completed_at !== null : true,
            'onboarding_completed_at' => $profile?->onboarding_completed_at?->toIso8601String(),
            'preferences' => $syncSummary['preferences'],
            'sync_summary' => [
                'streak' => $syncSummary['streak'],
                'focus' => [
                    'daily_target' => $syncSummary['focus']['daily_target'],
                    'today_sessions' => $syncSummary['focus']['today_sessions'],
                    'today_minutes' => $syncSummary['focus']['today_minutes'],
                    'total_sessions' => $syncSummary['focus']['total_sessions'],
                    'total_minutes' => $syncSummary['focus']['total_minutes'],
                ],
            ],
            'profile' => [
                'headline' => $profile?->headline,
                'bio' => $profile?->bio,
                'city' => $profile?->city,
                'country' => $profile?->country,
                'profile_sections' => $selectedSections,
                'work_status' => $profile?->work_status,
                'job_title' => $profile?->job_title,
                'company' => $profile?->company,
                'industry' => $profile?->industry,
                'study_status' => $profile?->study_status,
                'education_level' => $profile?->education_level,
                'institution' => $profile?->institution,
                'field_of_study' => $profile?->field_of_study,
                'skills' => $profile?->skills ?? [],
                'interests' => $profile?->interests ?? [],
                'website' => $profile?->website,
                'avatar_url' => $profile?->avatar_data,
                'completion_percentage' => $this->profileCompletion($user, $profile),
            ],
            'ai_preference' => $preference ? [
                'occupation' => $preference->occupation,
                'experience_level' => $preference->experience_level,
                'learning_interests' => $preference->learning_interests ?? [],
                'assistance_areas' => $preference->assistance_areas ?? [],
                'other_needs' => $preference->other_needs,
            ] : null,
        ];
    }

    private function listFieldRules(bool $allowListArrays): array
    {
        if (! $allowListArrays) {
            return ['nullable', 'string', 'max:1000'];
        }

        return [
            'nullable',
            function (string $attribute, mixed $value, \Closure $fail) {
                if (is_string($value)) {
                    if (mb_strlen($value) > 1000) {
                        $fail("The {$attribute} must not be greater than 1000 characters.");
                    }

                    return;
                }

                if (! is_array($value)) {
                    $fail("The {$attribute} must be a list or comma-separated text.");

                    return;
                }

                if (count($value) > 20) {
                    $fail("The {$attribute} must not have more than 20 items.");

                    return;
                }

                foreach ($value as $item) {
                    if (! is_string($item) || mb_strlen(trim($item)) > 80) {
                        $fail("Each item in {$attribute} must be text up to 80 characters.");

                        return;
                    }
                }
            },
        ];
    }

    private function normalizeAvatarDataUri(UploadedFile|string $input): string
    {
        if ($input instanceof UploadedFile) {
            if (! $input->isValid()) {
                throw new InvalidArgumentException('The uploaded profile photo is invalid.');
            }
            $rawBytes = @file_get_contents($input->getRealPath());
            if ($rawBytes === false || $rawBytes === '') {
                throw new InvalidArgumentException('Could not read the uploaded image.');
            }
        } else {
            $trimmed = trim($input);
            if (! preg_match('/^data:image\/(jpeg|jpg|png|webp|gif);base64,([A-Za-z0-9+\/\r\n=]+)$/i', $trimmed, $matches)) {
                throw new InvalidArgumentException('Profile photo must be a valid JPEG, PNG, WebP, or GIF image.');
            }
            $rawBytes = base64_decode($matches[2], true);
            if ($rawBytes === false || $rawBytes === '') {
                throw new InvalidArgumentException('Profile photo image data could not be decoded.');
            }
        }

        if (strlen($rawBytes) > 4 * 1024 * 1024) {
            throw new InvalidArgumentException('Profile photo must be smaller than 4 MB.');
        }

        $imageInfo = @getimagesizefromstring($rawBytes);
        if ($imageInfo === false) {
            throw new InvalidArgumentException('Uploaded file is not a supported raster image.');
        }

        [$srcWidth, $srcHeight, $imageType] = $imageInfo;
        $allowedTypes = [
            IMAGETYPE_JPEG => 'image/jpeg',
            IMAGETYPE_PNG => 'image/png',
            IMAGETYPE_GIF => 'image/gif',
        ];
        if (defined('IMAGETYPE_WEBP')) {
            $allowedTypes[IMAGETYPE_WEBP] = 'image/webp';
        }
        if (! isset($allowedTypes[$imageType]) || $srcWidth < 1 || $srcHeight < 1) {
            throw new InvalidArgumentException('Only JPEG, PNG, WebP, and GIF images are allowed.');
        }

        $detectedMime = $allowedTypes[$imageType];

        if (function_exists('imagecreatefromstring')) {
            $source = @imagecreatefromstring($rawBytes);
            if ($source !== false) {
                $targetSize = 320;
                $cropEdge = min($srcWidth, $srcHeight);
                $srcX = (int) floor(($srcWidth - $cropEdge) / 2);
                $srcY = (int) floor(($srcHeight - $cropEdge) / 2);
                $destSize = min($targetSize, $cropEdge);

                $canvas = imagecreatetruecolor($destSize, $destSize);
                if ($canvas !== false) {
                    $preserveAlpha = in_array($imageType, [IMAGETYPE_PNG, IMAGETYPE_GIF], true)
                        || (defined('IMAGETYPE_WEBP') && $imageType === IMAGETYPE_WEBP);

                    if ($preserveAlpha) {
                        imagealphablending($canvas, false);
                        imagesavealpha($canvas, true);
                        $transparent = imagecolorallocatealpha($canvas, 0, 0, 0, 127);
                        imagefill($canvas, 0, 0, $transparent);
                    }

                    imagecopyresampled(
                        $canvas,
                        $source,
                        0,
                        0,
                        $srcX,
                        $srcY,
                        $destSize,
                        $destSize,
                        $cropEdge,
                        $cropEdge,
                    );

                    ob_start();
                    if ($preserveAlpha && function_exists('imagewebp')) {
                        imagewebp($canvas, null, 82);
                        $encodedMime = 'image/webp';
                    } elseif ($preserveAlpha) {
                        imagepng($canvas, null, 6);
                        $encodedMime = 'image/png';
                    } else {
                        imagejpeg($canvas, null, 84);
                        $encodedMime = 'image/jpeg';
                    }
                    $encodedBytes = ob_get_clean();

                    if (is_string($encodedBytes) && $encodedBytes !== '') {
                        return 'data:'.$encodedMime.';base64,'.base64_encode($encodedBytes);
                    }
                }
            }
        }

        if (strlen($rawBytes) > 512 * 1024) {
            throw new InvalidArgumentException('Profile photo is too large. Please choose a smaller image.');
        }

        return 'data:'.$detectedMime.';base64,'.base64_encode($rawBytes);
    }
}
