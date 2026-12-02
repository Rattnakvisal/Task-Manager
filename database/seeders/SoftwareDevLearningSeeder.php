<?php

namespace Database\Seeders;

use App\Models\Task;
use App\Models\User;
use Illuminate\Database\Seeder;

class SoftwareDevLearningSeeder extends Seeder
{
    /**
     * Seed 5 structured IT Software Development learning tasks idempotently.
     */
    public function run(): void
    {
        $users = User::query()->get();
        if ($users->isEmpty()) {
            return;
        }

        $today = now();
        $learningTasks = [
            [
                'title' => 'Clean Architecture & SOLID Principles in Practice',
                'description' => 'Master separation of concerns, dependency inversion, and maintainable service layers across Laravel and Flutter applications.',
                'priority' => 'high',
                'status' => 'in_progress',
                'category' => 'Study',
                'due_date' => $today->copy()->toDateString(),
                'end_date' => $today->copy()->addDays(3)->toDateString(),
                'is_pinned' => true,
                'tags' => ['software-dev', 'architecture', 'solid'],
                'subtasks' => [
                    ['id' => 'sd-1-1', 'title' => 'Review the 5 SOLID principles with real OOP examples', 'completed' => true],
                    ['id' => 'sd-1-2', 'title' => 'Extract business logic from controllers into dedicated Service classes', 'completed' => false],
                    ['id' => 'sd-1-3', 'title' => 'Refactor duplicated validation rules into a shared action', 'completed' => false],
                    ['id' => 'sd-1-4', 'title' => 'Document layer boundaries and data flow diagram', 'completed' => false],
                ],
            ],
            [
                'title' => 'RESTful API Design, Authentication & Security (Laravel Sanctum)',
                'description' => 'Learn HTTP API best practices, stateless token authentication, role/ownership authorization guards, rate limiting, and validation security.',
                'priority' => 'high',
                'status' => 'pending',
                'category' => 'Dev',
                'due_date' => $today->copy()->addDay()->toDateString(),
                'end_date' => $today->copy()->addDays(5)->toDateString(),
                'is_pinned' => true,
                'tags' => ['software-dev', 'api', 'security'],
                'subtasks' => [
                    ['id' => 'sd-2-1', 'title' => 'Study REST resource naming, status codes, and idempotency', 'completed' => false],
                    ['id' => 'sd-2-2', 'title' => 'Implement Sanctum token expiration and per-device revocation', 'completed' => false],
                    ['id' => 'sd-2-3', 'title' => 'Enforce ownership checks and throttle middleware on API endpoints', 'completed' => false],
                    ['id' => 'sd-2-4', 'title' => 'Verify happy-path and 401/403/422 edge cases with API tests', 'completed' => false],
                ],
            ],
            [
                'title' => 'PostgreSQL Database Modeling, Indexing & Query Tuning',
                'description' => 'Strengthen backend data skills by designing normalized schemas, writing fast joins, preventing N+1 queries, and tuning PostgreSQL indexes.',
                'priority' => 'medium',
                'status' => 'in_progress',
                'category' => 'Study',
                'due_date' => $today->copy()->addDays(2)->toDateString(),
                'end_date' => $today->copy()->addDays(7)->toDateString(),
                'is_pinned' => false,
                'tags' => ['software-dev', 'database', 'postgresql'],
                'subtasks' => [
                    ['id' => 'sd-3-1', 'title' => 'Design normalized 3NF tables with foreign keys and cascading rules', 'completed' => true],
                    ['id' => 'sd-3-2', 'title' => 'Inspect slow queries using EXPLAIN ANALYZE', 'completed' => false],
                    ['id' => 'sd-3-3', 'title' => 'Add composite indexes for user_id, status, and due_date filters', 'completed' => false],
                    ['id' => 'sd-3-4', 'title' => 'Eliminate N+1 queries with Eloquent eager loading', 'completed' => false],
                ],
            ],
            [
                'title' => 'Automated Testing & Test-Driven Development (TDD)',
                'description' => 'Build confidence in refactoring and releases through Pest PHP feature tests, mocked external services, and Flutter widget/state tests.',
                'priority' => 'medium',
                'status' => 'pending',
                'category' => 'Dev',
                'due_date' => $today->copy()->addDays(4)->toDateString(),
                'end_date' => $today->copy()->addDays(10)->toDateString(),
                'is_pinned' => false,
                'tags' => ['software-dev', 'testing', 'tdd'],
                'subtasks' => [
                    ['id' => 'sd-4-1', 'title' => 'Practice the Red-Green-Refactor cycle on a small feature', 'completed' => false],
                    ['id' => 'sd-4-2', 'title' => 'Write Pest integration tests using Http::fake() for external APIs', 'completed' => false],
                    ['id' => 'sd-4-3', 'title' => 'Create Flutter widget tests with MockClient and MemoryStore', 'completed' => false],
                    ['id' => 'sd-4-4', 'title' => 'Run full regression checks and inspect failure edge cases', 'completed' => false],
                ],
            ],
            [
                'title' => 'Git Workflows, Docker Containers & CI/CD Pipelines',
                'description' => 'Learn production software delivery habits: clean commit history, pull request code reviews, Dockerizing environments, and automated CI checks.',
                'priority' => 'low',
                'status' => 'pending',
                'category' => 'Study',
                'due_date' => $today->copy()->addDays(6)->toDateString(),
                'end_date' => $today->copy()->addDays(14)->toDateString(),
                'is_pinned' => false,
                'tags' => ['software-dev', 'git', 'devops'],
                'subtasks' => [
                    ['id' => 'sd-5-1', 'title' => 'Practice feature branching, interactive rebase, and clean PR diffs', 'completed' => false],
                    ['id' => 'sd-5-2', 'title' => 'Write a multi-service Docker Compose setup for PHP and Postgres', 'completed' => false],
                    ['id' => 'sd-5-3', 'title' => 'Configure GitHub Actions to run Pint lint, Pest, and Flutter tests', 'completed' => false],
                    ['id' => 'sd-5-4', 'title' => 'Verify safe environment secrets and production deployment checklist', 'completed' => false],
                ],
            ],
        ];

        foreach ($users as $user) {
            foreach ($learningTasks as $taskData) {
                Task::firstOrCreate(
                    [
                        'user_id' => $user->id,
                        'title' => $taskData['title'],
                    ],
                    $taskData
                );
            }
        }
    }
}
