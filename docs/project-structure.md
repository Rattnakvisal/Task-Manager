# WorkMind — រចនាសម្ព័ន្ធ Laravel និង Flutter

Laravel ស្ថិតនៅ repository root។ Flutter Android ស្ថិតនៅ `mobile/`។ ចាប់ផ្ដើមអានពីមុខងារដែលចង់កែ រួចតាមទៅ state/service ដែលមុខងារនោះប្រើ។

## ផែនទីរហ័ស៖ ចង់កែអ្វី ត្រូវទៅណា?

| ចង់កែ | Flutter | Laravel / Web |
| --- | --- | --- |
| Home និង progress | `mobile/lib/src/features/home/` | `WorkspacePageController`, `views/tasks/dashboard.blade.php` |
| បញ្ជី task និង filters | `features/home/home_task_list.dart` | `TaskListController`, `views/tasks/index.blade.php` |
| បង្កើត / កែ task | `features/tasks/task_editor.dart` និង `task_editor_*.dart` | `TaskController`, `views/tasks/_form.blade.php` |
| Task details / checklist | `features/tasks/task_detail_*.dart` | `TaskChecklistController`, `views/tasks/show.blade.php` |
| Calendar | `features/home/home_calendar.dart` | `views/tasks/calendar/` |
| Focus | `features/focus/` | `views/tasks/focus.blade.php`, `js/features/focus/` |
| Profile និងរូបភាព | `features/profile/` | `ProfileController`, `MobileProfileController`, `js/features/profile/` |
| ចូលគណនី | `features/auth/` | `Controllers/Auth/`, `Controllers/Api/MobileAuthController.php` |
| Onboarding | `features/onboarding/` | `OnboardingController`, `MobileOnboardingController`, `js/features/onboarding/` |
| Nova AI | `features/nova/` | `AiCopilotController`, `Services/Ai/Concerns/`, `js/features/nova/` |
| Notifications | `features/notifications/` | `NotificationController`, `TaskAlertController`, `TaskAlertDispatcher` |
| ភាសា | `utils/app_strings.dart` និងអត្ថបទក្នុង feature | `resources/js/localization/km.js`, `en.js` |
| ពណ៌ / theme | `theme/workmind_theme.dart` | `resources/css/web-theme.css`, `resources/css/workspace/` |

Paths ខាង Flutter ដែលចាប់ផ្ដើមពី `features/` គឺនៅក្រោម `mobile/lib/src/`។ Paths ខាង Web ដែលចាប់ផ្ដើមពី `views/` ឬ `js/` គឺនៅក្រោម `resources/`។ Web task controllers ទាំងអស់នៅ `app/Http/Controllers/Web/Tasks/`។

## Flutter

```text
mobile/lib/
  main.dart                      # បង្កើត API client, storage និង AppState
  src/
    app.dart                     # MaterialApp, theme, session និង navigation gating
    features/
      analytics/
      auth/                      # sign in / register និង UI helpers
      focus/                     # timer UI, target, notes, goals, statistics, Zen
      home/                      # shell, overview, plan, progress, task list, calendar
      notifications/
      nova/                      # Nova chat sheet
      onboarding/                # intro និង workspace setup
      profile/                   # profile, details, editor និង UI helpers
      tasks/                     # task editor និង task details
    models/                      # data models និង JSON parsing
    services/                    # HTTP, secure storage, push notifications
    state/                       # session, task cache, focus និង streak state
    theme/                       # theme tokens និង component styles
    utils/                       # translations និង pure helper functions
    widgets/                     # widgets ដែលប្រើដោយ features ច្រើន
```

### របៀបអាន screen ដែលបានបំបែក

ឧទាហរណ៍ Home៖

```text
features/home/
  home_shell.dart                 # state, lifecycle, actions និង tab navigation
  home_overview.dart              # loading, quick actions និង Nova card
  home_today_plan.dart            # ផែនការថ្ងៃនេះ និង timeline
  home_progress.dart              # progress និង streak
  home_upcoming_tasks.dart        # tasks ដែលជិតមកដល់
  home_task_list.dart             # task sections និង filters
  home_calendar.dart              # calendar UI
  home_widgets.dart               # filter card, donut painter និង dock chip
```

Screen មេរក្សា `State`, lifecycle និង `build()`។ File ផ្នែកតូចៗប្រើ Dart `part` / `part of` ដើម្បីចែក UI helpers និង private widgets ក្នុង library ដូចគ្នា។ UI helper extensions អាចអាន state ដើមបាន ហើយ `_updateView()` បញ្ជូនការកែ UI ទៅ `setState()` របស់ screen មេ។ វាមិនបង្កើត state ចម្លងឡើយ។

Import តែ screen មេ។ កុំ import file ដែលចាប់ផ្ដើមដោយ `part of` ដោយផ្ទាល់៖

```dart
import 'package:task_manager_mobile/src/features/home/home_shell.dart';
import 'package:task_manager_mobile/src/features/tasks/task_editor.dart';
import 'package:task_manager_mobile/src/state/app_state.dart';
```

`ProfileDetailsScreen` ជា part របស់ `profile_view.dart` ដូច្នេះ import `profile_view.dart` ដើម្បីប្រើ class នេះ។

`AppState` គ្រប់គ្រង session, task cache, preferences និង sync។ `ApiClient` គ្រប់គ្រង HTTP។ `FocusSession`, `FocusTimer` និង `StreakManager` នៅក្នុង `state/`។ Logic ដែលត្រូវចែករំលែកមិនគួរចម្លងទៅក្នុង UI parts ទេ។

### បន្ថែម UI ថ្មី

1. បើ UI ជារបស់ feature តែមួយ ដាក់នៅ folder របស់ feature នោះ។
2. បើជា private helper របស់ screen បច្ចុប្បន្ន បន្ថែម `part 'ឈ្មោះ_file.dart';` ក្នុង screen មេ និង `part of 'ឈ្មោះ_screen.dart';` ក្នុង file ថ្មី។
3. បើ widget ត្រូវប្រើក្នុង features ច្រើន បង្កើត widget ដែលមាន parameters / callbacks ច្បាស់ក្នុង `src/widgets/` ហើយ import តាមធម្មតា។
4. បើប្ដូរទីតាំង file កែ imports ក្នុង `lib/`, `test/` និង `tool/` ផងដែរ។

Dart file / folder ប្រើ `snake_case`។ Class ប្រើ `PascalCase`។ ដាក់ឈ្មោះតាមមុខងារ ដូចជា `task_editor_schedule.dart` ជំនួសឈ្មោះទូទៅដែលមិនប្រាប់តួនាទី។

## Laravel

```text
app/
  Http/
    Controllers/
      Auth/                      # web authentication
      Api/                       # mobile និង JSON endpoints
      Web/
        Tasks/
          TaskController.php
          TaskListController.php
          WorkspacePageController.php
          TaskChecklistController.php
          TaskExportController.php
          Concerns/ChecksTaskOwnership.php
        AiCopilotController.php
        NotificationController.php
        OnboardingController.php
        ProfileController.php
    Middleware/
  Models/
  Notifications/
  Services/
    AiTaskCopilotService.php      # entry point របស់ Nova service
    Ai/Concerns/                 # AI logic តាមមុខងារ
    TaskAlertDispatcher.php
    WorkspaceSyncService.php
```

| Task controller | តួនាទី |
| --- | --- |
| `TaskController` | create, store, show, edit, update, delete, pin និង status |
| `TaskListController` | My Tasks, All Tasks, Today, Overdue និង Completed |
| `WorkspacePageController` | Dashboard, Focus, Calendar, Priority, Projects និង Analytics |
| `TaskChecklistController` | បន្ថែម លុប និង toggle checklist item |
| `TaskExportController` | export CSV / JSON |
| `Concerns/ChecksTaskOwnership` | ពិនិត្យម្ចាស់ task មុនធ្វើសកម្មភាព |

`routes/web.php` ភ្ជាប់ URL ទៅ controller ថ្មី។ `routes/api.php` include `routes/mobile.php` សម្រាប់ `/api/mobile`។ Middleware, route names និង URL របស់មុខងារចាស់ត្រូវរក្សាពេលផ្លាស់ទី code។

### Nova service

ហៅ `AiTaskCopilotService` ដដែលពី controllers។ Service នេះប្រមូល traits នៅ `Services/Ai/Concerns/`៖

| File | តួនាទី |
| --- | --- |
| `GeneratesTaskPlans.php` | breakdown និង local planning fallback |
| `RequestsGeminiPlans.php` | Gemini breakdown request និង profile context |
| `EnhancesTasks.php` | កែលម្អ title / description និង normalize result |
| `ParsesTaskInput.php` | NLP, category និង technology names |
| `GeneratesStandupBriefs.php` | daily standup |
| `ChatsWithWorkspace.php` | chat workflow និង local chat fallback |
| `RequestsGeminiChat.php` | Gemini chat request និង workspace snapshot |
| `ManagesChatHistory.php` | អាន លុប និងកាត់បន្ថយ chat history |
| `ManagesTaskDrafts.php` | reviewable draft និង confirmed task creation |
| `CallsGemini.php` | HTTP client, model config, response parsing និង prompt sanitizing |

Traits ចែក methods របស់ service ដូចគ្នា ដូច្នេះ public service API និង protected methods ដែល tests ប្រើនៅដដែល។ PHP class / trait file ប្រើ `PascalCase` និង namespace ត្រូវនឹង folder តាម PSR-4។

## Blade, JavaScript និង CSS

```text
resources/
  views/
    layouts/app.blade.php         # layout មេ និង page content
    layouts/partials/             # sidebar, header, loading, modals, Nova drawer
    tasks/calendar.blade.php      # calendar data preparation និង partial includes
    tasks/calendar/              # data, switcher, mobile, desktop, drawer, script
  js/
    app.js                       # event wiring និងការហៅ feature initializers
    localization/                # index.js, km.js, en.js
    shared/html.js               # HTML escaping
    features/
      focus/focus-workspace.js
      onboarding/onboarding.js
      profile/profile.js
      tasks/parse-task-input.js
      nova/format-message.js
      nova/render-message.js
  css/
    app.css                      # imports, Tailwind setup និង theme declaration
    web-theme.css
    sweetalert.css
    workspace/                   # forms, shell, auth, tasks, AI, motion និងផ្សេងៗ
```

Blade partials ទទួល view data ពី template មេ។ Calendar script នៅជា Blade partial ព្រោះមាន server-rendered route និង year values។

JavaScript feature initializers ទទួល dependencies ជា parameters។ `getLanguage()` អានភាសាបច្ចុប្បន្នរាល់ពេលធ្វើសកម្មភាព ដើម្បីឱ្យប្ដូរភាសាបានក្រោយ page load។ កុំចម្លង translations ឬ HTML escaping ទៅក្នុង module ផ្សេង។

លំដាប់ CSS imports មានឥទ្ធិពលលើ styles ដែល override គ្នា។ បន្ថែម styles ក្នុង file មុខងារពាក់ព័ន្ធ ហើយរក្សាលំដាប់ imports ក្នុង `app.css`។

## ការពិនិត្យក្រោយកែប្រែ

ពី repository root៖

```powershell
php artisan route:list --except-vendor --json
php artisan test --compact
php vendor/bin/pint --test app/Http/Controllers/Web/Tasks app/Services/Ai app/Services/AiTaskCopilotService.php routes/web.php
npm run build
```

ពី `mobile/`៖

```powershell
flutter analyze --no-pub
flutter test --no-pub
```

កុំកែ generated files ក្នុង `vendor/`, `node_modules/`, `public/build/`, `mobile/build/` ឬ `.dart_tool/` ដោយដៃ។ ការរៀបចំ folders នេះមិនតម្រូវឱ្យប្ដូរ database ឬរត់ migration ទេ។
