# WorkMind

A responsive task management application built with Laravel, Blade, Tailwind CSS, and SQLite. Each user has a private workspace for creating, organizing, filtering, and completing tasks.

The Flutter Android app lives in [`mobile/`](mobile/README.md), with a new Material 3 interface and Sanctum token authentication through `/api/mobile`.

On Windows, run `.\run_mobile.bat` to start or reuse the configured Android emulator and launch the app. See the [Android run guide](mobile/README.md#run-android) for setup and troubleshooting.

Architecture and code directory guide: [`docs/project-structure.md`](docs/project-structure.md).

## Features

- User registration, sign-in, and sign-out
- Private tasks scoped to the signed-in user
- Dashboard statistics and recent work
- Calendar and priority views
- Today, overdue, and completed task pages with search, priority filters, and pagination
- Task detail pages with checklist, completion, and pin actions
- Search and filtering by status or priority
- Due dates, end dates, and task statuses
- Responsive interface
- Nova AI chat with task creation, automatic Magic Breakdown checklists, safe completion, daily standups, and persisted history
- AI task enhancement and idempotent checklist breakdowns in English or Khmer
- Personalized AI assistance with a local heuristic fallback when Gemini is unavailable

## Task pages

| URL | Purpose |
| --- | --- |
| `/dashboard` | Task overview (`/` redirects here) |
| `/tasks` | My Tasks board with Kanban, list, and grid views |
| `/all-tasks` | Search and filter all your tasks |
| `/tasks/today` | Tasks due today, including completed tasks |
| `/tasks/overdue` | Unfinished tasks due before today |
| `/tasks/completed` | Completed tasks, with an option to reopen them |
| `/tasks/create` | Create a task using a standalone form |
| `/tasks/{task}` | Task details and checklist |
| `/tasks/{task}/edit` | Edit a task |
| `/calendar` | Scheduled tasks |
| `/priority` | Tasks grouped by priority |

All task pages require sign-in and show only the signed-in user's tasks. The old `/completed` web route has been replaced by `/tasks/completed`. Sidebar placeholders for Projects, Team, Analytics, and Settings have been removed.

## Requirements

- PHP 8.4 or newer for development and the test suite
- Composer
- Node.js 20.19+ on the 20.x line, or Node.js 22.12+ with npm
- The PHP SQLite extensions (`pdo_sqlite` and `sqlite3`)

## Installation

Run these commands from the project directory:

```bash
composer run setup
composer run dev
```

The setup command installs dependencies, creates `.env`, generates the application key, prepares the SQLite database, runs migrations, and builds the frontend assets.

Open `http://127.0.0.1:8001`, create an account, and start adding tasks.

## Manual installation

If the automatic setup command is unavailable, run:

```bash
composer install
cp .env.example .env
php artisan key:generate
php artisan migrate
npm install
npm run build
php artisan serve --port=8001
```

On Windows Command Prompt, replace `cp .env.example .env` with `copy .env.example .env`.

## Development

```bash
composer run dev
```

This starts Laravel, the queue worker, and Vite together. To run the automated checks:

```bash
composer test
vendor/bin/pint --test
npm run build
```

## Database

SQLite is configured by default. Laravel creates `database/database.sqlite` during setup. To use MySQL or PostgreSQL, update the `DB_*` values in `.env`, create the database, and run `php artisan migrate`.

## Cache maintenance

Local development uses `CACHE_STORE=file`. After changing `.env`, routes, or
templates, clear Laravel's compiled files while keeping application cache,
rate limits, and locks intact:

```bash
php artisan optimize:clear --except=cache
```

On a persistent production server, run migrations and build the website, then
run `php artisan optimize` to cache configuration, routes, events, and views.
Rebuild those caches after each release or environment change. Keep local
configuration and routes uncached while using `composer run dev`.

Vercel uses `CACHE_STORE=database` so rate limits and FCM OAuth tokens survive
between requests and function instances. Its runtime bootstrap files and Blade
views use writable `/tmp` paths; do not upload local compiled caches. See the
[deployment guide](docs/vercel-deployment.md) for the release steps.

Dynamic pages and API responses use `no-store, private` to keep task and account
state fresh. Vite assets with content hashes can be cached for one year;
images and manifests with stable filenames must revalidate after deployment.

## AI configuration

Set `GEMINI_API_KEY` in `.env` to enable Gemini-backed answers on Web and Android. `GEMINI_MODEL` defaults to `gemini-4-carbon`, which requires a paid Gemini API project. Nova tries Gemini 3.8 Flash and 3.5 Flash-Lite when the primary model is unavailable. Without a working Gemini model, task commands and planning continue through the local fallback.

Nova receives a guide to WorkMind's features and a limited snapshot of the signed-in user's tasks and preferences. It can use categories, dates, statuses, and checklist progress to answer workspace questions.

The application timezone defaults to `Asia/Phnom_Penh` so phrases such as “today” and “tomorrow” resolve consistently. Override `APP_TIMEZONE` when deploying for another locale.

## Production checklist

For the shared website and Android deployment, see [Vercel deployment](docs/vercel-deployment.md).

- Set `APP_ENV=production` and `APP_DEBUG=false`.
- Set `APP_URL` to the public application URL.
- Use a production database and secure credentials.
- Configure `APP_KEY`, database credentials, and `GEMINI_API_KEY` in the hosting provider's encrypted environment-variable settings. Never commit them to `vercel.json` or another tracked file.
- Run `php artisan migrate --force` and `npm run build`.
- Point the web server document root to the `public` directory.
- Never upload or share the local `.env` file.

## Project structure

- `app/` — application models, controllers, middleware, and providers
- `database/` — migrations, factories, and seeders
- `resources/` — Blade templates, CSS, and JavaScript
- `routes/` — web and API route definitions
- `tests/` — automated application tests
- `public/` — public web entry point and compiled assets
- `mobile/lib/src/features/` — Flutter screens and private UI helpers grouped by feature

For the task controllers, Nova service concerns, Blade partials, and frontend modules, see the [Khmer project structure guide](docs/project-structure.md).

## License

This purchase grants the usage rights stated on the product's Gumroad page. Third-party packages remain subject to their own licenses.
