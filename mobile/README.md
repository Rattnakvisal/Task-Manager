# Work-Mind for Android

The Android app name is **Work-Mind**. The purple W logo is shared by the launcher, sign-in, and onboarding screens. Editable artwork: [`docs/branding/work-mind.svg`](../docs/branding/work-mind.svg). Regenerate the PNG and Android adaptive icons with `python tools/generate-work-mind-logo.py` from the repository root (requires Pillow). Reinstall the Android build to refresh the launcher name and icon.

Flutter app with a new Material 3 interface, connected to the existing Laravel database through `/api/mobile`.

Signed-out users start with the onboarding walkthrough, including returning users. `Get Started` or `Skip` opens registration, `Sign In` opens sign-in, and Android Back returns to onboarding. A valid saved session opens the dashboard directly; signing out returns to onboarding.

Every signed-out app launch starts at onboarding, even after a previous visit or an expired session. Local credentials are read before choosing the screen, so guests do not briefly see the Home workspace. Saved-session verification continues to use the Home loading state.

The three onboarding pages introduce tasks, priorities and dates, and progress. They support swiping, page indicators, Android Back, reduced motion, and larger text on small screens. Previews: [Plan](previews/onboarding-1.png), [Priorities](previews/onboarding-2.png), [Progress](previews/onboarding-3.png). Regenerate with `flutter test tool/render_onboarding.dart --dart-define=FLUTTER_SDK=C:/flutter`.

Included: sign in/register/sign out, secure token storage and session restoration, dashboard progress, task create/edit/delete/complete, subtasks, tags, pinning, search, status/priority filters, a monthly calendar, account information, and in-app reminders for tasks ending today/tomorrow.

Phone-size previews with sample tasks: [Home](previews/home.png), [Tasks](previews/tasks.png), [Calendar](previews/calendar.png), [Profile](previews/profile.png). Regenerate with `flutter test tool/render_previews.dart --dart-define=FLUTTER_SDK=C:/flutter` (use your Flutter SDK path).

Code folders and naming: [Project structure](../docs/project-structure.md).

Screens and their UI helpers live together in `lib/src/features/` (`home`, `tasks`, `focus`, `profile`, `auth`, `onboarding`, `nova`, `notifications`, `analytics`). Import the main screen file; files marked `part of` belong to that screen's library. Shared state, services, models, theme and widgets remain in their named folders under `lib/src/`.

## Profile and account

The Profile page shows the signed-in account, completed/active tasks and today's focus minutes. Edit profile saves the display name through authenticated `PATCH /api/mobile/profile`; the sign-in email stays read-only. Validation and network errors keep the entered name available for retry.

Cloud Sync refreshes tasks with loading, success, error and retry states. The last refresh time reflects this session. Focus preferences opens the existing Focus tools; App tour reopens onboarding. Sign Out revokes this device's token and blocks duplicate requests.

Tap the profile photo to choose an image from Gallery, take a photo, or remove
the current photo. Authenticated `POST /api/mobile/profile/avatar` accepts
`avatar_data` as a raster image data URI (or an `avatar` file); `DELETE` removes
the photo. The response updates the header and profile screens immediately, and
Web uses the same stored photo.

Deploy the updated Laravel backend and apply the avatar migration before using
profile photos. A `404` from `/api/mobile/profile/avatar` means the connected
backend is missing these routes. Follow the [release instructions](../docs/vercel-deployment.md)
and run `node tools/check-deployment.mjs` from the repository root after deploying.
The Profile page exposes implemented actions; subscription checkout, biometric
locking and feedback submission are not implemented.

Render the updated sample Profile preview with `flutter test tool/render_previews.dart --dart-define=FLUTTER_SDK=C:/flutter --dart-define=PROFILE_ONLY=true`.

## Run Laravel

From the repository root:

```powershell
composer install
php artisan migrate
php artisan serve --host=0.0.0.0 --port=8001
```

Use the existing Laravel `.env` database configuration. Review the configured database before migrating. The new migration adds `personal_access_tokens`; it does not replace task data. Never expose the development server directly to the internet.

The mobile API requires the token-table migration on the intended Laravel server before signing in from Android. To apply only the new token table migration, use `php artisan migrate --path=database/migrations/2026_10_14_000001_create_personal_access_tokens_table.php` after the existing application migrations have been applied.

## Run Android

Requires Flutter 3.47.1 / Dart 3.13.1 or compatible, Android Studio/SDK, and Java supported by Gradle 9.3.1.

Use Android Emulator 37.3.10 or newer on this Intel hybrid CPU Windows machine. That release fixes CPU power-throttling/ANR storms and Windows startup hangs; see the [official emulator release notes](https://developer.android.com/studio/releases/emulator).

From the repository root on this Windows machine:

```powershell
.\run_mobile.bat
```

The launcher selects the existing `Pixel_9a`, reuses a running instance, or cold-boots it without loading/saving snapshots. It waits for Android boot completion and the package manager before running Flutter, uses a project-local Java temporary directory, and prevents duplicate launches from this entrypoint. Emulator logs are in `mobile/.dart_tool/emulator*.log`. Gradle is limited to a 2GB heap and two workers to leave room for the emulator.

`Pixel_9a` uses the installed Android 17 (API 37.0) image. Its repaired configuration uses cold boot, host GPU acceleration, four cores and 4GB guest RAM. A reversible Android display override uses 720x1616 at 280 dpi to reduce rendering work; the original physical display configuration and saved data are retained. Restore the original display with `adb -s emulator-5554 shell wm size reset` and `adb -s emulator-5554 shell wm density reset`. The launcher never creates a device or wipes its data. To select another existing AVD, pass its name:

```powershell
.\run_mobile.bat -AvdName Your_AVD_Name
.\run_mobile.bat -CheckOnly
```

For VS Code, select `Pixel_9a` in the Flutter device selector before F5. Stop an existing Flutter run in its terminal before starting another. If ADB remains offline, cold-boot that AVD from Device Manager and retry; the launcher does not wipe device data or terminate other Flutter projects. The first build/first boot can take several minutes. API/network failures are separate from emulator startup failures.

```powershell
cd mobile
flutter pub get
flutter run -d <android-device-id>
```

The app automatically connects to `https://taskflow-ai-kh.vercel.app/api/mobile`, matching `env.APP_URL` in the root `vercel.json`. This stable production domain follows the current Vercel production deployment, so daily production deployments do not require a new APK or another server address. Both debug and release builds use it by default.

There is no server-address form. Old saved LAN/USB addresses are removed during startup, and connection failures keep using the configured service. The app does not scan the local network or switch accounts to another server.

The deployed backend must include `routes/mobile.php` and its `/api/mobile` routes. Verify the production endpoint before distributing an APK:

```powershell
curl.exe -H "Accept: application/json" https://taskflow-ai-kh.vercel.app/api/mobile/ping
```

Expected after deploying the routing fix: HTTP 200 with `"status":"ok"`. An older Vercel PHP deployment may strip `/api` when inferring its script base path. On a route 404, the app verifies the compatibility endpoint `https://taskflow-ai-kh.vercel.app/api/api/mobile/ping` and automatically uses that API path for the session. It stays on the same HTTPS origin and can switch back to the canonical path after a later deployment. The backend fix is in `bootstrap/vercel-request.php`, loaded by `api/index.php`.

For local backend development only, override the URL when building/running a debug app. In VS Code, select `mobile (Laravel 8001 emulator)` and the running Android emulator, then press F5. Laravel must already be running on port 8001. From a terminal, use:

```powershell
flutter run -d <android-device-id> --dart-define=API_BASE_URL=http://10.0.2.2:8001/api/mobile
```

For a USB-connected physical phone:

```powershell
adb -s <android-device-id> reverse tcp:8001 tcp:8001
flutter run -d <android-device-id> --dart-define=API_BASE_URL=http://127.0.0.1:8001/api/mobile
```

Local `php artisan serve` uses HTTP. Production Vercel uses HTTPS. Do not commit a local `API_BASE_URL` override into the normal IDE launch configuration. No Vercel access token or database password belongs in the app.

## Build an installable test APK

```powershell
flutter build apk --debug
```

Output: `build/app/outputs/flutter-apk/app-debug.apk`. The APK connects to Vercel automatically; a local Laravel server and USB tunnel are only needed for an explicit development override.

Release builds use the production Vercel HTTPS URL by default. A build-time `API_BASE_URL` override must also use HTTPS. Configure your own release keystore before distribution: the generated Android template currently uses the debug signing key. Do not publish this development build to Google Play.

## API contract

| Method | Path under `/api/mobile` | Purpose |
| --- | --- | --- |
| POST | `/register` | name, email, password, password_confirmation, device_name |
| POST | `/login` | email, password, device_name |
| GET | `/me` | Current account |
| POST | `/logout` | Revoke current device token |
| GET | `/tasks` | Tasks and summary statistics; supports q, status, priority |
| POST | `/tasks` | Create a task |
| GET / PUT / PATCH / DELETE | `/tasks/{id}` | Read / update / delete an owned task |
| GET | `/dashboard`, `/calendar`, `/notifications` | Existing task summaries |

Protected endpoints require `Authorization: Bearer <token>` and `Accept: application/json`. Tokens expire after 30 days. Login/register are limited to five requests per minute per IP; authenticated mobile endpoints to 120 requests per minute. Registration uses the same password requirements as the website. Existing website accounts work in the app.

Task writes require title, priority (`low`, `medium`, `high`), and status (`pending`, `in_progress`, `completed`). Other fields: description, category, due_date/end_date (`yyyy-MM-dd` or null), subtasks (`[{id,title,completed}]`), tags (string array), is_pinned (boolean).

## Code Architecture & Directory Structure

The Flutter app follows a Clean Layered Architecture (`lib/src/`):

```
mobile/lib/
├── main.dart                      # Flutter Entrypoint
└── src/
    ├── app.dart                   # Global MaterialApp, Theming & Root Navigation
    ├── models/                    # Data models & JSON serialization (AppUser, Task, Subtask)
    ├── services/                  # Network & Session storage (ApiClient, SecureSessionStore)
    ├── state/                     # Global State & Controllers (AppState, FocusTimer, FocusSession)
    ├── screens/                   # Page Views (Dashboard, Tasks, Focus, Analytics, Auth, Onboarding)
    └── widgets/                   # Reusable UI Components (AnimatedTaskbar, TaskCard, Motion)
```

See the full project architecture guide in [docs/PROJECT_STRUCTURE.md](../docs/PROJECT_STRUCTURE.md).

## Verify

The Flutter app uses lazy sliver lists, a debounced search that retains its text between tabs, and a refresh when the app returns to the foreground after 30 seconds. Concurrent refreshes share one request; writes for the same task are guarded. Pending requests abort on timeout or client disposal, and old session responses cannot restore signed-out data. Credentials are read/written in order.

Tab/card entrances, calendar selection, progress bars, counters, and form resizing use short Flutter animations without additional packages. Custom transitions respect Android's Remove animations accessibility setting. Outgoing transition content ignores taps and accessibility focus.

Regression tests cover the above request/session behavior, long lists, rapid tab switching, reduced motion, and the sign-in/create-task workflow. Phone previews use sample tasks. Smoothness still needs checking on a physical Android device; these automated tests do not measure frame timing.

```powershell
# Repository root
php vendor/bin/pest tests/Feature/MobileApiTest.php

# mobile directory
flutter analyze
flutter test
```

The app uses live API data with pull-to-refresh. The notification bell opens due reminders and notification history, with an unread filter and older activity available on demand. The app keeps a secure copy of recent notifications for the signed-in account when a refresh fails. Android push requires notification permission and a Laravel backend with Firebase configured. See [Vercel deployment](../docs/vercel-deployment.md) for setup and verification.
