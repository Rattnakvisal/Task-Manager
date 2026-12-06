<?php

namespace App\Services;

use App\Models\FocusSession;
use App\Models\User;
use App\Models\UserActivityDay;
use Carbon\Carbon;
use Carbon\CarbonInterface;
use Illuminate\Database\QueryException;
use Illuminate\Support\Facades\DB;

class WorkspaceSyncService
{
    /**
     * Record a productive calendar day for the given user without failing on concurrent inserts.
     */
    public function recordActivityDay(int|User $user, CarbonInterface|string|null $date = null, string $source = 'activity'): void
    {
        $userId = $user instanceof User ? $user->id : $user;
        if (! $userId) {
            return;
        }

        $today = Carbon::today()->toDateString();
        $dateString = $this->normalizeDate($date, $today);
        if ($dateString === null || $dateString > $today) {
            return;
        }

        // firstOrCreate handles only duplicate inserts and uses a savepoint
        // inside transactions, keeping PostgreSQL focus transactions usable.
        $activity = UserActivityDay::query()->firstOrCreate([
            'user_id' => $userId,
            'activity_date' => $dateString,
        ], ['sources' => [$source]]);

        $sources = is_array($activity->sources) ? $activity->sources : [];
        if (! in_array($source, $sources, true)) {
            $sources[] = $source;
            $activity->update(['sources' => array_values($sources)]);
        }
    }

    /**
     * Merge local client active dates (such as mobile StreakManager history) with server history.
     *
     * @param  array<int, string>  $clientDates
     */
    public function mergeActivityDates(User $user, array $clientDates, string $source = 'mobile_sync'): void
    {
        $today = Carbon::today()->toDateString();

        foreach ($clientDates as $raw) {
            if (! is_string($raw)) {
                continue;
            }
            $normalized = $this->normalizeDate($raw, $today);
            if ($normalized !== null && $normalized <= $today) {
                $this->recordActivityDay($user, $normalized, $source);
            }
        }
    }

    /**
     * Record a focus session idempotently (safe against retries from Web/Mobile).
     *
     * @param  array<string, mixed>  $attributes
     */
    public function recordFocusSession(User $user, array $attributes): FocusSession
    {
        $clientSessionId = isset($attributes['client_session_id']) && is_string($attributes['client_session_id'])
            ? trim($attributes['client_session_id'])
            : null;
        if ($clientSessionId === '') {
            $clientSessionId = null;
        }

        if ($clientSessionId !== null) {
            $existing = $user->focusSessions()
                ->where('client_session_id', $clientSessionId)
                ->first();
            if ($existing) {
                return $existing;
            }
        }

        $completedAt = isset($attributes['completed_at'])
            ? Carbon::parse($attributes['completed_at'])->setTimezone(config('app.timezone'))
            : now();
        if ($completedAt->isFuture()) {
            $completedAt = now();
        }

        $taskId = $attributes['task_id'] ?? null;
        if ($taskId !== null) {
            $ownsTask = $user->tasks()->whereKey($taskId)->exists();
            if (! $ownsTask) {
                $taskId = null;
            }
        }

        $mode = in_array($attributes['mode'] ?? null, ['work', 'flow', 'short_break', 'long_break'], true)
            ? $attributes['mode']
            : 'work';

        try {
            $session = DB::transaction(function () use ($user, $taskId, $mode, $attributes, $completedAt, $clientSessionId) {
                $created = FocusSession::create([
                    'user_id' => $user->id,
                    'task_id' => $taskId,
                    'mode' => $mode,
                    'duration_seconds' => max(1, (int) ($attributes['duration_seconds'] ?? 0)),
                    'completed_at' => $completedAt,
                    'notes' => is_array($attributes['notes'] ?? null) ? array_values($attributes['notes']) : null,
                    'source' => in_array($attributes['source'] ?? null, ['web', 'mobile'], true)
                        ? $attributes['source']
                        : 'web',
                    'client_session_id' => $clientSessionId,
                ]);

                if (in_array($mode, ['work', 'flow'], true)) {
                    $this->recordActivityDay($user, $completedAt->toDateString(), 'focus_completed');
                }

                return $created;
            });
        } catch (QueryException $e) {
            if ($clientSessionId !== null) {
                $existing = $user->focusSessions()
                    ->where('client_session_id', $clientSessionId)
                    ->first();
                if ($existing) {
                    return $existing;
                }
            }

            throw $e;
        }

        return $session;
    }

    /**
     * Build the full synced focus + streak summary for a user.
     *
     * @return array<string, mixed>
     */
    public function summary(User $user): array
    {
        $profile = $user->profile;
        $today = Carbon::today();
        $todayKey = $today->toDateString();

        $activeDates = $this->resolvedActiveDates($user, $todayKey);
        $streakStats = $this->calculateStreak($activeDates, $today);

        $focusQuery = $user->focusSessions()->whereIn('mode', ['work', 'flow']);
        $todayFocusSessions = (clone $focusQuery)->whereDate('completed_at', $todayKey)->get();
        $allFocusSessions = $user->focusSessions()->with('task:id,title,category,priority,status')->latest('completed_at')->limit(15)->get();

        $todayFocusCount = $todayFocusSessions->count();
        $todayFocusSeconds = (int) $todayFocusSessions->sum('duration_seconds');
        $totalFocusSessions = (int) (clone $focusQuery)->count();
        $totalFocusSeconds = (int) (clone $focusQuery)->sum('duration_seconds');

        return [
            'streak' => [
                'current_streak' => $streakStats['current_streak'],
                'longest_streak' => $streakStats['longest_streak'],
                'total_active_days' => $streakStats['total_active_days'],
                'last_active_date' => $streakStats['last_active_date'],
                'active_today' => in_array($todayKey, $activeDates, true),
                'active_dates' => $activeDates,
                'weekly_status' => $this->weeklyStatus($activeDates, $today),
            ],
            'focus' => [
                'daily_target' => (int) ($profile?->daily_focus_target ?? 4),
                'today_sessions' => $todayFocusCount,
                'today_minutes' => (int) round($todayFocusSeconds / 60),
                'today_seconds' => $todayFocusSeconds,
                'total_sessions' => $totalFocusSessions,
                'total_minutes' => (int) round($totalFocusSeconds / 60),
                'recent_sessions' => $allFocusSessions->map(fn (FocusSession $session) => [
                    'id' => $session->id,
                    'task_id' => $session->task_id,
                    'task_title' => $session->task?->title,
                    'mode' => $session->mode,
                    'duration_seconds' => $session->duration_seconds,
                    'duration_minutes' => max(1, (int) round($session->duration_seconds / 60)),
                    'source' => $session->source,
                    'notes' => $session->notes ?? [],
                    'completed_at' => $session->completed_at?->toIso8601String(),
                ])->values()->all(),
            ],
            'preferences' => $this->preferencesPayload($user),
        ];
    }

    /**
     * @return array<string, mixed>
     */
    public function preferencesPayload(User $user): array
    {
        $profile = $user->profile;

        return [
            'language' => in_array($profile?->preferred_language, ['en', 'km'], true)
                ? $profile->preferred_language
                : 'en',
            'theme' => in_array($profile?->preferred_theme, ['system', 'light', 'dark'], true)
                ? $profile->preferred_theme
                : 'system',
            'daily_focus_target' => (int) ($profile?->daily_focus_target ?? 4),
        ];
    }

    /**
     * @param  array<string, mixed>  $validated
     * @return array<string, mixed>
     */
    public function updatePreferences(User $user, array $validated): array
    {
        $updates = [];

        if (isset($validated['language'])) {
            $updates['preferred_language'] = $validated['language'];
        }
        if (isset($validated['theme'])) {
            $updates['preferred_theme'] = $validated['theme'];
        }
        if (isset($validated['daily_focus_target'])) {
            $updates['daily_focus_target'] = (int) $validated['daily_focus_target'];
        }

        $profile = $user->profile()->first();
        if (! $profile) {
            $profile = $user->profile()->create($updates);
        } elseif (! empty($updates)) {
            $profile->update($updates);
        }

        $user->unsetRelation('profile');

        return $this->preferencesPayload($user->fresh('profile'));
    }

    /**
     * Combine explicit user_activity_days with historical completed tasks & focus sessions.
     *
     * @return array<int, string>
     */
    private function resolvedActiveDates(User $user, string $todayKey): array
    {
        $dates = $user->activityDays()
            ->pluck('activity_date')
            ->map(fn ($d) => $d instanceof CarbonInterface ? $d->toDateString() : substr((string) $d, 0, 10));

        $taskCompletionDates = $user->tasks()
            ->where('status', 'completed')
            ->whereNotNull('completed_at')
            ->pluck('completed_at')
            ->map(fn ($d) => Carbon::parse($d)->toDateString());

        $focusDates = $user->focusSessions()
            ->whereIn('mode', ['work', 'flow'])
            ->pluck('completed_at')
            ->map(fn ($d) => Carbon::parse($d)->toDateString());

        return $dates
            ->merge($taskCompletionDates)
            ->merge($focusDates)
            ->filter(fn (string $date) => preg_match('/^\d{4}-\d{2}-\d{2}$/', $date) === 1 && $date <= $todayKey)
            ->unique()
            ->sort()
            ->values()
            ->all();
    }

    /**
     * @param  array<int, string>  $activeDates
     * @return array{current_streak: int, longest_streak: int, total_active_days: int, last_active_date: ?string}
     */
    private function calculateStreak(array $activeDates, Carbon $today): array
    {
        $lookup = array_flip($activeDates);
        $todayKey = $today->toDateString();
        $yesterdayKey = $today->copy()->subDay()->toDateString();

        $hasToday = isset($lookup[$todayKey]);
        $hasYesterday = isset($lookup[$yesterdayKey]);

        $current = 0;
        if ($hasToday || $hasYesterday) {
            $cursor = $hasToday ? $today->copy() : $today->copy()->subDay();
            while (isset($lookup[$cursor->toDateString()])) {
                $current++;
                $cursor->subDay();
            }
        }

        $longest = 0;
        $run = 0;
        $previous = null;
        foreach ($activeDates as $dateKey) {
            $day = Carbon::parse($dateKey)->startOfDay();
            if ($previous !== null && $previous->copy()->addDay()->isSameDay($day)) {
                $run++;
            } else {
                $run = 1;
            }
            $longest = max($longest, $run);
            $previous = $day;
        }

        return [
            'current_streak' => $current,
            'longest_streak' => $longest,
            'total_active_days' => count($activeDates),
            'last_active_date' => empty($activeDates) ? null : end($activeDates),
        ];
    }

    /**
     * @param  array<int, string>  $activeDates
     * @return array<int, array<string, mixed>>
     */
    private function weeklyStatus(array $activeDates, Carbon $today): array
    {
        $lookup = array_flip($activeDates);
        $monday = $today->copy()->startOfWeek(Carbon::MONDAY);
        $labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
        $days = [];

        for ($i = 0; $i < 7; $i++) {
            $day = $monday->copy()->addDays($i);
            $key = $day->toDateString();
            $days[] = [
                'day_label' => $labels[$i],
                'day_number' => $day->day,
                'date' => $key,
                'is_completed' => isset($lookup[$key]),
                'is_today' => $day->isSameDay($today),
                'is_future' => $day->gt($today),
            ];
        }

        return $days;
    }

    private function normalizeDate(CarbonInterface|string|null $date, string $fallback): ?string
    {
        if ($date === null) {
            return $fallback;
        }

        if ($date instanceof CarbonInterface) {
            return $date->toDateString();
        }

        $trimmed = trim($date);
        if (preg_match('/^\d{4}-\d{2}-\d{2}$/', $trimmed) !== 1) {
            return null;
        }

        try {
            $parsed = Carbon::createFromFormat('Y-m-d', $trimmed);

            return $parsed && $parsed->format('Y-m-d') === $trimmed ? $trimmed : null;
        } catch (\Throwable) {
            return null;
        }
    }
}
