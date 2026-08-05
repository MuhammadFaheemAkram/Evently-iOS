# Phase 7 — Notifications + Background

## Phase Goal

Phase 7 adds the app's time-based side effects — **local notifications** (event reminders, RSVP confirmations, a daily summary) and **background tasks** (periodic event sync and reminder refresh) — behind protocols so the *policy* is unit-testable and the platform APIs (`UserNotifications`, `BGTaskScheduler`) stay isolated in one place each.

The emphasis is on **testable scheduling logic**: a `ReminderRepository` decides *whether* and *when* to schedule, and every decision is verified against a fake scheduler with a fixed clock — no device or real permission needed.

## What Was Implemented

- **Notification abstraction** — `NotificationScheduler` protocol + value types (`EventReminder`, `RsvpConfirmation`, `NotificationAuthorizationStatus`), with `UNNotificationScheduler` as the only type touching `UserNotifications`.
- **Reminder policy** — `ReminderRepository` + `ReminderRepositoryLive`: schedules reminders at the configured lead time, skips them when notifications are off or the fire date is in the past, sends RSVP confirmations, and schedules/cancels the daily summary.
- **Reminder use cases** — request authorization, schedule/cancel/check event reminders, send confirmation, refresh daily summary.
- **Background abstraction** — `BackgroundTaskCoordinator` protocol + `BGTaskCoordinator` (`BGTaskScheduler`), with injected `@Sendable` work closures for event sync and reminder refresh.
- **Wiring** — RSVP booking sends a confirmation and schedules a reminder; the Event Detail reminder toggle schedules/cancels (and requests authorization); Settings' notifications toggle requests authorization and refreshes the daily summary; `EventlyApp` registers BG handlers at launch and schedules work when entering the background.
- **Configuration** — `Info.plist` with `UIBackgroundModes` and `BGTaskSchedulerPermittedIdentifiers`, merged with the generated keys.
- **Tests** — `ReminderRepositoryTests`, `BackgroundSyncTests`, fakes (`FakeNotificationScheduler`, `FakeBackgroundTaskCoordinator`), plus reminder assertions added to the RSVP and Detail tests — the suite is now **90 tests**.

## iOS / Swift Concepts Demonstrated

- **`UserNotifications`** — authorization, `UNMutableNotificationContent`, calendar and time-interval triggers, and pending-request queries.
- **`BGTaskScheduler`** — registering launch handlers at launch, submitting `BGAppRefreshTaskRequest` / `BGProcessingTaskRequest`, expiration handling.
- **`scenePhase`** to reschedule background work when the app backgrounds.
- **Protocol-isolated side effects** so policy is testable and platform APIs are swappable.
- **Swift 6 concurrency at the edges** — `@Sendable` work closures; a checked `nonisolated(unsafe)` capture of the non-`Sendable` `BGTask`; avoiding `self` capture during `init` by threading concrete (`Sendable`) repositories into the background closures.
- **`Info.plist` merging** — a partial plist (`INFOPLIST_FILE`) combined with `GENERATE_INFOPLIST_FILE` generated keys.

## Data Flow

```
RSVP booked → ReminderRepository.sendConfirmation + scheduleReminder → NotificationScheduler
Detail toggle → setReminder → requestAuthorization + schedule/cancel → NotificationScheduler
Settings notifications → requestAuthorization + refreshDailySummary → NotificationScheduler

App launch → BackgroundTaskCoordinator.registerHandlers()
App → background (scenePhase) → scheduleEventSync + scheduleReminderRefresh
BG fires → eventSync: refresh events into SwiftData
        → reminderRefresh: reschedule reminders for saved/RSVP'd events + daily summary
```

`ReminderRepositoryLive` gates every schedule on `settings.notificationsEnabled` and `fireDate > clock.now`, which is exactly what the tests pin down.

## Important Files Added

| File | Purpose |
|---|---|
| `Core/Notifications/NotificationScheduler.swift` | Protocol + value types + id conventions. |
| `Core/Notifications/UNNotificationScheduler.swift` | `UserNotifications` implementation. |
| `Core/Background/BackgroundTaskCoordinator.swift` | Protocol + task identifiers. |
| `Core/Background/BGTaskCoordinator.swift` | `BGTaskScheduler` implementation. |
| `Domain/Repository/ReminderRepository.swift` | Reminder policy protocol. |
| `Data/Repository/ReminderRepositoryLive.swift` | Reminder policy implementation. |
| `Domain/UseCase/ReminderUseCases.swift` | Reminder use cases. |
| `Info.plist` | Background modes + permitted task identifiers. |
| `EventlyTests/Fakes.swift` | Fake scheduler + coordinator. |
| `EventlyTests/ReminderRepositoryTests.swift`, `BackgroundSyncTests.swift` | Tests. |

## Important Types Added

- **`NotificationScheduler` / `UNNotificationScheduler`** — the seam and its `UserNotifications` implementation.
- **`ReminderRepositoryLive`** — the tested policy layer between features and the scheduler.
- **`BackgroundTaskCoordinator` / `BGTaskCoordinator`** — background scheduling behind a protocol, with injected work.
- **`FakeNotificationScheduler` / `FakeBackgroundTaskCoordinator`** — record interactions for deterministic tests.

## Interview Notes

- **Q: How do you unit-test notification scheduling without a device or permissions?**
  Put the platform API behind a protocol and keep the *policy* (whether/when to schedule) in a repository. Tests inject a fake scheduler and a fixed clock and assert exactly which reminders were scheduled, skipped, or cancelled — the real `UNUserNotificationCenter` is never touched.
- **Q: Where must `BGTaskScheduler` handlers be registered, and how in SwiftUI?**
  Before launch completes. In a SwiftUI lifecycle app that's `App.init()`; scheduling (submitting requests) then happens later, e.g. when `scenePhase` becomes `.background`.
- **Q: `BGTask` isn't `Sendable` — how did you satisfy Swift 6?**
  The system guarantees the launch handler and its expiration callback run in one coordinated context, so a checked `nonisolated(unsafe)` capture of the task inside the async runner is safe and documented.
- **Q: You couldn't capture `self` when building the background coordinator in `init` — why, and the fix?**
  Capturing `self` requires every stored property initialized, but the coordinator *is* one of them. The fix threads the concrete (`@MainActor`, therefore `Sendable`) repositories into the work closures and shares the logic via static helpers, so no `self` capture is needed.
- **Q: How did you add array Info.plist keys with a generated Info.plist?**
  Provide a partial `INFOPLIST_FILE` with just the background arrays and keep `GENERATE_INFOPLIST_FILE = YES`; Xcode merges the generated keys on top. The file must live outside the file-system-synchronized group or it's also copied as a resource (a "multiple commands produce Info.plist" error).

## Learning Checklist

- ✅ Isolate `UserNotifications` behind a protocol
- ✅ Model reminder policy as a tested repository (enabled / future-only / cancel)
- ✅ Schedule confirmations, reminders, and a daily summary
- ✅ Register and schedule `BGTaskScheduler` work behind a protocol
- ✅ Configure background modes + permitted identifiers in Info.plist
- ✅ Handle Swift 6 `Sendable`/isolation at the platform edges
- □ Documentation & CI finalization (Phase 8)

## Future Improvements

- Add a notification-tap deep link that routes to the event or ticket.
- Reschedule all reminders when the reminder-lead setting changes.
- Provide a notification service/content extension for richer reminders.
- Show in-app notification permission education before the system prompt.

> **Note on verification:** scheduling *logic* is covered by unit tests with fakes; the live `UserNotifications` / `BGTaskScheduler` paths are implemented and the app launches with handlers registered, but observing delivered notifications or executed background tasks requires a device, granted authorization, and the system's discretionary scheduling.
