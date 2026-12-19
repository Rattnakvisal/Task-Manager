# Vercel: website and Android API

The website and Android app share one Laravel backend and database at
`https://taskflow-ai-kh.vercel.app`. Android uses `/api/mobile`; website JavaScript
uses the session-authenticated `/api/*` endpoints. The app has no server-address form.

Vercel's GitHub integration deploys pushes to `master` in
`rattnakvisals-projects/taskflow-ai-kh`. Other branches are excluded in
`vercel.json`. GitHub Actions runs tests in parallel with deployment. A failed
test does not prevent publication or roll back a release. Run the pull request
checks before merging. No Vercel token or project IDs are required in Actions.

Before live verification, Actions checks the production URL and master setting.
Run `node tools/check-vercel.mjs --local` to compare the ignored local link
with the pinned project and team fingerprints. After an intentional transfer,
review the target and regenerate both SHA-256 fingerprints from the exact IDs.

If legacy Actions secrets are retained, each ID is
checked independently: `VERCEL_PROJECT_ID` must equal `projectId` and
`VERCEL_ORG_ID` must equal `orgId` in the verified local link. An optional
`VERCEL_TOKEN` enables a read-only lookup by project name and team slug.
A 401 indicates a rejected token. For 403/404 check team access and project
existence first. A failed preflight cannot stop Vercel's independent build.

On `master`, Actions waits up to five minutes for `/api/mobile/ping` to report
the pushed commit before checking the live website and API. Keep Vercel's
system environment variables enabled so Laravel can read `VERCEL_GIT_COMMIT_SHA`.
A manual workflow run repeats verification only. If it times out, check the
linked repository, production branch and Vercel build logs for that commit.

```powershell
node tools/check-deployment.mjs https://your-preview.vercel.app
node tools/check-deployment.mjs
```

These checks read the website and assets, confirm unauthenticated API responses,
and submit empty login and password reset requests to verify validation. They do not create users
or tasks. A protected preview needs Vercel access before the checks can pass.

Profile photos require the avatar migration on the target database before
deploying the backend that exposes `POST` and `DELETE /api/mobile/profile/avatar`:

```powershell
php artisan migrate --force --path=database/migrations/2026_12_04_000004_add_avatar_to_user_profiles_table.php
```

Use the intended server's database configuration for this command. Photos are
stored in `user_profiles.avatar_data`, so Mobile and Web share the same photo
without relying on Vercel's temporary filesystem. The deployment checks expect
both avatar endpoints to return `401` without a token; `404` means that deployment
does not expose the photo routes. After release, verify upload, replacement, and
removal with a signed-in account on Mobile and Web.

`api/index.php` is the only PHP function entry point. It loads
`bootstrap/vercel-request.php` so Symfony preserves `/api` instead of inferring it
as the application's base path. Keep that bootstrap file outside `api/` so it
does not become another serverless function. Static files are served before the
Laravel catch-all; PHP source and local Vite development markers are not public.

The Android client defaults to the stable production HTTPS URL. Old saved LAN
addresses are removed at startup. The compatibility route for older deployments
stays on the same HTTPS origin and is only selected after a successful health
check. New deployments use the canonical `/api/mobile` path automatically.

Set `APP_KEY`, database credentials and optional `GEMINI_API_KEY` in Vercel's
environment settings. If `GEMINI_MODEL` already overrides the repository default,
set it to `gemini-4-carbon` to use the updated Nova default. Carbon requires a
paid Gemini API project. Keep `VERCEL_RUNTIME_MIGRATE=false`; run reviewed migrations
as a release step against the intended database. Do not run migrations during
requests or use an ephemeral SQLite database for production data.

`CACHE_STORE=database` keeps rate-limit counters and cached FCM OAuth tokens
shared across function instances. The `cache` and `cache_locks` tables must be
present (created by the standard cache migration). Do not switch production to
`array` or `file`: those stores cannot share state between Vercel workers.
Do not flush the application cache during ordinary releases; that also resets
rate limits and locks. Use `php artisan optimize:clear --except=cache` to clear
only compiled Laravel files on persistent servers.

Vite's hashed `/build/assets/*` files have a one-year immutable cache policy.
Stable image filenames and build manifests revalidate on each use. Dynamic
HTML and API responses use `no-store, private`. Both Vercel static routes and
the PHP asset fallback follow this policy. Redeploy to apply these settings.

For Android push, set `FIREBASE_CREDENTIALS_JSON` to the Firebase service-account
JSON as a sensitive server-side environment variable. Use the project configured
in `mobile/android/app/google-services.json`. Set `CRON_SECRET` in Vercel so its
daily reminder request is authorized. The reminder schedule in `vercel.json` is
08:00 in Phnom Penh. Redeploy after updating environment variables.

For OTP emails (forgot password, profile edits, email/password updates) via Resend,
set `MAIL_MAILER=resend`, `RESEND_API_KEY`, `MAIL_FROM_ADDRESS`, and `MAIL_FROM_NAME`
in Vercel's environment settings. After verifying a domain in Resend, update
`MAIL_FROM_ADDRESS` to your verified sender (e.g. `noreply@yourdomain.com`).
The test sender `onboarding@resend.dev` can only deliver to the Resend
account's own email address. Route checks do not test delivery.
Run the OTP table migration (`2026_12_08_000001_create_otp_codes_table.php`)
against the production database before enabling OTP flows.

Release the OTP backend before distributing an Android build that uses it:

```powershell
php artisan migrate --force --path=database/migrations/2026_12_08_000001_create_otp_codes_table.php
```

Use the target database configuration, deploy, then run `node tools/check-deployment.mjs`.
The check requires unauthenticated OTP send/verify and email/password update
requests to return `401`. A `404` means the deployed backend is missing the
account-security routes; rebuilding Android alone will not fix it. With a signed-in
account, verify code delivery and complete an update after the route checks pass.

After deployment, allow Android notifications when prompted. Send a test alert
from the website while the same account's Android app is in the background. Open
the notification bell in Work-Mind to confirm the alert is in the history. For
local Laravel reminders, run `php artisan schedule:work`.

`.vercelignore` excludes Flutter sources/builds, dependencies supplied by the
remote build, local PHP caches and Vite development files. GitHub's verification
workflow runs the backend suite, website build and Android regression tests.
