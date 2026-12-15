<div align="center">

# WorkMind

**AI-Assisted Task Management Workspace for Web & Android**

Built with Laravel 13, Blade, Tailwind CSS v4, Vite 8, and a companion Flutter Material 3 Android app — with bilingual English/Khmer support, Nova AI Copilot, OTP account security, and automated CI/CD to Vercel.

[![Laravel](https://img.shields.io/badge/Laravel-13-FF2D20?style=flat-square&logo=laravel&logoColor=white)](https://laravel.com)
[![PHP](https://img.shields.io/badge/PHP-8.3%2B-777BB4?style=flat-square&logo=php&logoColor=white)](https://www.php.net)
[![Tailwind CSS](https://img.shields.io/badge/Tailwind_CSS-v4-06B6D4?style=flat-square&logo=tailwindcss&logoColor=white)](https://tailwindcss.com)
[![Flutter](https://img.shields.io/badge/Flutter-Material_3-02569B?style=flat-square&logo=flutter&logoColor=white)](mobile/README.md)
[![Deploy](https://img.shields.io/badge/Hosted_on-Vercel-000000?style=flat-square&logo=vercel&logoColor=white)](https://taskflow-ai-kh.vercel.app)

[Live App](https://taskflow-ai-kh.vercel.app) · [Android Guide](mobile/README.md) · [Project Structure](docs/project-structure.md) · [Vercel Deployment](docs/vercel-deployment.md)

</div>

---

## Overview

**WorkMind** gives every user a private, responsive workspace for organizing daily work across Web and Android. Tasks, checklists, schedules, preferences, and AI conversations sync through a shared Laravel backend using session auth on Web and Laravel Sanctum tokens on Android (`/api/mobile`).

---

## Features

### Task Workspace
- **Private user workspaces** with onboarding flow, profile management, and per-user preferences.
- **Multiple task views**: Dashboard overview, My Tasks (Kanban, list, and grid), All Tasks, Today, Overdue, Completed (with reopen), Calendar, and Priority views.
- **Rich task management**: Checklists, due/end dates, priorities, statuses, pinning, search, custom filters, and pagination.
- **Bilingual & adaptive UI**: English and Khmer (`en` / `km`) localization with responsive layouts and light/dark themes.

### Nova AI Copilot
- **Conversational assistant** with persisted chat history on Web and Android.
- **Smart task workflows**: Natural-language task creation, automatic idempotent **Magic Breakdown** checklists, safe completion, and daily standups in English or Khmer.
- **Resilient AI fallback**: Powered by Google Gemini (`GEMINI_API_KEY`) with automatic fallback models and a local domain-aware heuristic engine when Gemini is unavailable.

### Security & Notifications
- **OTP verification & password reset** delivered via Resend API (`ResendApiTransport`) with cooldown protection and dedicated account security screens on Web and Android.
- **Push notifications & reminders**: Firebase Cloud Messaging (FCM HTTP v1) for Android push alerts and scheduled task reminders (`/api/cron/task-reminders`).

### Companion Android App
- Lives in [`mobile/`](mobile/README.md), built with Flutter (Material 3) and Sanctum token auth.
- On Windows, run `.\run_mobile.bat` to start or reuse the configured Android emulator and launch the app. See the [Android run guide](mobile/README.md#run-android) for setup and troubleshooting.

---

## Tech Stack

| Layer | Technology |
| --- | --- |
| **Backend** | Laravel 13, PHP 8.3+ (8.4 recommended), Laravel Sanctum |
| **Frontend (Web)** | Blade, Tailwind CSS v4, Vite 8, Vanilla JS (feature-modular) |
| **Mobile** | Flutter (Material 3, Android) |
| **Database** | SQLite (local default), PostgreSQL / Supabase (production) |
| **AI & Messaging** | Google Gemini API, Resend API (OTP email), Firebase FCM HTTP v1 |
| **Testing & Style** | Pest 5, PHPUnit 13, Laravel Pint, Flutter Test & Analyzer |
| **Hosting & CI/CD** | Vercel (`vercel-php@0.8.0`), GitHub Actions (`.github/workflows/verify.yml`) |

---

## Web Routes

All task pages require sign-in and are scoped strictly to the authenticated user.

| URL | Purpose |
| --- | --- |
| `/dashboard` | Task overview, statistics, and recent work (`/` redirects here) |
| `/tasks` | My Tasks workspace with Kanban, list, and grid views |
| `/all-tasks` | Search and filter all tasks across statuses and priorities |
| `/tasks/today` | Tasks due today, including completed tasks |
| `/tasks/overdue` | Unfinished tasks due before today |
| `/tasks/completed` | Completed tasks with an option to reopen |
| `/tasks/create` | Standalone task creation form |
| `/tasks/{task}` | Task details, checklist, completion, and pin actions |
| `/tasks/{task}/edit` | Edit task details |
| `/calendar` | Scheduled tasks calendar view |
| `/priority` | Tasks grouped by priority |
| `/profile` | Profile settings and OTP-protected account security |

---

## Requirements

- **PHP 8.4+** (minimum `^8.3`) with `pdo_sqlite` and `sqlite3` extensions (or `pdo_pgsql` for PostgreSQL)
- **Composer**
- **Node.js 20.19+** or **Node.js 22.12+** with npm
- *(Optional, for Android)* **Flutter SDK** and Android Emulator / ADB

---

## Quick Start

### Automated Setup (Recommended)

```bash
composer run setup
composer run dev
```

`composer run setup` installs PHP/JS dependencies, creates `.env`, generates `APP_KEY`, prepares `database/database.sqlite`, runs migrations, and builds frontend assets.

`composer run dev` starts Laravel (`http://127.0.0.1:8001`), the queue listener, and Vite together. Open `http://127.0.0.1:8001`, register an account, and start managing tasks.

### Manual Setup

```bash
composer install
cp .env.example .env          # On Windows CMD: copy .env.example .env
php artisan key:generate
php artisan migrate
npm install
npm run build
php artisan serve --host=127.0.0.1 --port=8001
```

---

## Configuration & Integrations

### Database
SQLite (`database/database.sqlite`) is enabled by default for local development. To use PostgreSQL or MySQL, update the `DB_*` variables in `.env` and run `php artisan migrate`.

### Nova AI (Google Gemini)
Set `GEMINI_API_KEY` in `.env` to enable Gemini-backed responses on Web and Android.
- `GEMINI_MODEL` defaults to `gemini-4-carbon`, with fallback support when the primary model is unavailable.
- Without a Gemini key, core task commands and planning still work via the built-in local heuristic fallback.
- `APP_TIMEZONE` defaults to `Asia/Phnom_Penh` so relative dates like "today" and "tomorrow" resolve consistently.

### OTP Email (Resend) & Push Alerts (Firebase FCM)
- **Resend**: Set `MAIL_MAILER=resend` and `RESEND_API_KEY` in `.env` for OTP verification and password-reset emails.
- **Firebase FCM**: Provide `FIREBASE_CREDENTIALS` (file path), `FIREBASE_CREDENTIALS_JSON`, or `FIREBASE_PROJECT_ID` / `FIREBASE_CLIENT_EMAIL` / `FIREBASE_PRIVATE_KEY` for Android push notifications.

---

## Testing & Code Quality

```bash
# Run Laravel automated tests (Pest)
composer test

# Check PHP formatting (Laravel Pint)
./vendor/bin/pint --test

# Verify production frontend build
npm run build

# Run Flutter checks (from mobile/)
cd mobile && flutter analyze --no-fatal-infos && flutter test
```

---

## Deployment & CI/CD

This repository includes an automated GitHub Actions pipeline in [`.github/workflows/verify.yml`](.github/workflows/verify.yml):

1. **`website` job**: Installs PHP/Node dependencies, builds Vite assets, and runs the Pest test suite.
2. **`android` job**: Runs `flutter analyze` and `flutter test` for `mobile/`.
3. **`deploy` job**: Automatically deploys to Vercel Production on `push` to `master` (or manual `workflow_dispatch`) only after the `website` job passes.

Required GitHub Actions Secrets:
- `VERCEL_TOKEN`
- `VERCEL_ORG_ID`
- `VERCEL_PROJECT_ID`

### Cache Maintenance
- **Local dev** uses `CACHE_STORE=file`. Keep config/routes uncached while running `composer run dev`. To clear compiled files without wiping cache/rate limits:
  ```bash
  php artisan optimize:clear --except=cache
  ```
- **Persistent servers** should run `php artisan migrate --force` and `php artisan optimize` on each release.
- **Vercel serverless** uses `CACHE_STORE=database` and `/tmp` compiled paths configured in `vercel.json`. See [`docs/vercel-deployment.md`](docs/vercel-deployment.md) for full release steps.

### Production Checklist
- Set `APP_ENV=production`, `APP_DEBUG=false`, `APP_URL`, and `SESSION_SECURE_COOKIE=true`.
- Store `APP_KEY`, database passwords, `GEMINI_API_KEY`, `RESEND_API_KEY`, `CRON_SECRET`, and Firebase credentials only in encrypted hosting environment variables — never commit `.env` or secrets.
- Run `php artisan migrate --force` and `npm run build`.
- Point the web server document root to `public/`.

---

## Project Structure

```text
├── api/                    # Vercel PHP serverless entry point
├── app/                    # Models, feature-grouped Controllers, Services (Nova, OTP, Security), Mail
├── database/               # Migrations, factories, and seeders
├── docs/                   # Khmer project structure guide & Vercel deployment docs
├── mobile/                 # Flutter Material 3 Android app & widget tests
├── public/                 # Public web entry point and compiled Vite assets
├── resources/              # Blade views, Tailwind CSS modules, JS features & en/km localization
├── routes/                 # Web, mobile API (/api/mobile), and cron routes
├── tests/                  # Pest feature & unit tests
└── .github/workflows/      # CI/CD verification and Vercel auto-deployment
```

For a deeper walkthrough of controllers, Nova services, Blade partials, and frontend modules, see the [Khmer project structure guide](docs/project-structure.md).

---

## License

This purchase grants the usage rights stated on the product's Gumroad page. Third-party packages remain subject to their own licenses.
