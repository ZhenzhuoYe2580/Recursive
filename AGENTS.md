# AGENTS.md — Recursive

## Mission
Recursive is a minimal, local-first iOS app for executing a weekly plan, not a general-purpose productivity platform. Optimize for daily use, low cognitive load, and reliable history. Prefer removing complexity over adding features.

## Product contract
- **Today:** default tab; show only today's scheduled tasks, grouped into Study, Career, and Fitness. One tap toggles completion; no normal completion dialogs or mandatory numeric input. Completed tasks remain visible that day.
- **Plan:** one permanent Monday–Sunday template, repeated indefinitely. Inline single-text task creation/editing; no recurrence settings, date ranges, or complex forms. Set once, revisit only when needed.
- **To-do:** lives inside Today, not a separate tab. Unfinished items persist across days; completed items remain visible that day, then hide while retaining records unless explicitly deleted.
- **Review (future):** calendar-based completion overview and historical task details/trends. Approximate data is acceptable; preserve raw task text and completion records. Do not claim planned quantities are measured actual results.

## Architecture and current baseline
- Native Swift, SwiftUI, SwiftData; local-only. No backend, account system, network dependency, or third-party libraries for the MVP.
- `RecursiveApp.swift`: model container; `Views/ContentView.swift`: tabs and lifecycle refresh.
- `Views/TodayView.swift`, `Views/PlanView.swift`, `Views/Components/TaskCheckbox.swift`: UI.
- `Models/`: `TaskCategory`, `PlanTask`, `DailyTask`, `TodoTask`, `AppState`.
- `Services/DailyTaskService.swift`: main-actor generation, backfill, synchronization and persistence.
- `RecursiveTests/DailyTaskServiceTests.swift`: Swift Testing with isolated in-memory SwiftData stores.
- V0.1 baseline: Today, Plan, to-dos and service implemented; 11 service tests passed and iPhone deployment confirmed by the user. Inspect the repository before assuming this layout or status is still current.

## Non-negotiable data invariants
- Weekday numbering is Monday=1 through Sunday=7; convert from Foundation Calendar explicitly.
- DailyTask is an independent snapshot linked by `planTaskId`, not a live reference to PlanTask.
- Generate lazily on launch, foreground entry and active date changes. First launch starts today; subsequent refreshes backfill missing days, including empty days via `AppState.lastGeneratedDate`.
- Use calendar-day arithmetic, not fixed 86,400-second intervals. Refresh must be idempotent: one daily record per plan ID and day.
- Before changing a plan, backfill using the old plan. After mutation, sync today's incomplete records: add new tasks, update changed tasks, remove deleted tasks. Preserve completed tasks and all prior-day records.
- Scheduled tasks never roll over into Today. Save generation state and associated records together; handle errors and rollback without silently losing data.
- Preserve existing user data across updates. Never delete the installed app, reset a persistent store, change its identity, or perform destructive migrations without explicit approval.

## Agent workflow
1. Inspect relevant files, existing tests, Git status and project settings before editing. Respect user changes; do not overwrite unrelated work.
2. Identify the smallest change that satisfies the request. Keep existing conventions; avoid speculative abstractions, dependencies and broad refactors.
3. Add or update regression tests for changed business rules. Use injected dates and isolated stores, never the user's live database.
4. Build and run relevant tests using the available Xcode scheme/destination (discover them first). Prefer a simulator for automated tests; do not change signing or deploy to a physical device without approval.
5. Report changed files, verification commands/results, remaining risks and any untested behavior. Never claim tests passed unless actually run or explicitly confirmed by the user.

## Verification checklist
Existing service coverage: first launch, repeated refresh, next day, missed days, weekly recurrence, incomplete update/delete, completed update/delete protection, historical protection, empty-day state. Preserve these behaviors.

Known gaps to investigate when relevant: undo after plan changes, full pre-mutation backfill integration, save failure/rollback, timezone or clock changes, actual midnight behavior, persistence/migration and backup. Do not treat these as already solved.

## Release and scope
- Current app identity: `com.recursive.Recursive` (verify in project). Personal Team provisioning lasts seven days; renew by deploying over the existing app, never uninstalling it to renew.
- Paid membership and Unlisted App Store distribution are possible future decisions, not current requirements. Unlisted distribution requires Apple approval and is accessible to anyone with the link.
- Review, widgets, AI parsing, sync, backup/export and formal distribution are deferred until explicitly prioritized. AI, if added, must not block task creation or replace raw text.
- Prefer real usage feedback over feature expansion. Keep user-facing guidance concise and concrete; explain decisions and blockers.
