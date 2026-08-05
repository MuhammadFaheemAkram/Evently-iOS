# Background Tasks

Background work is isolated behind the `BackgroundTaskCoordinator` protocol, with `BGTaskCoordinator` wrapping `BGTaskScheduler`. The actual work is injected by the composition root as `@Sendable` closures, so the coordinator has no knowledge of repositories.

## Tasks

| Task | Identifier | Type | Work |
|---|---|---|---|
| Event sync | `BitFuse.Evently.eventSync` | `BGAppRefreshTaskRequest` | Refresh events from the fake API into SwiftData. |
| Reminder refresh | `BitFuse.Evently.reminderRefresh` | `BGProcessingTaskRequest` | Reschedule reminders for saved / RSVP'd events + refresh the daily summary. |

Identifiers are declared in both `BackgroundTaskID` and `Info.plist`'s `BGTaskSchedulerPermittedIdentifiers`.

## Lifecycle

```
App launch  → BackgroundTaskCoordinator.registerHandlers()   (must run before launch completes)
scenePhase == .background → scheduleEventSync() + scheduleReminderRefresh()
System fires task → run injected @Sendable work → task.setTaskCompleted(...)
```

- **Registration** happens in `EventlyApp.init()` (a SwiftUI lifecycle app registers at launch).
- **Scheduling** (submitting requests) happens when the app enters the background, observed via `scenePhase`.
- The task runner sets an `expirationHandler` and reports completion. Because `BGTask` is not `Sendable`, the runner captures it with a documented `nonisolated(unsafe)` — the system guarantees the handler and its expiration callback run in one coordinated context.

## Info.plist

The app uses a generated Info.plist merged with a small `Info.plist` (at the project root, **outside** the file-system-synchronized `Evently/` folder to avoid a duplicate-resource build error) that adds:

```xml
<key>UIBackgroundModes</key>
<array>
  <string>fetch</string>
  <string>processing</string>
</array>
<key>BGTaskSchedulerPermittedIdentifiers</key>
<array>
  <string>BitFuse.Evently.eventSync</string>
  <string>BitFuse.Evently.reminderRefresh</string>
</array>
```

## Testing & verification

- The composition root exposes `syncEventsInBackground()` and `rescheduleRemindersInBackground()`, which `BackgroundSyncTests` calls directly to verify the *work* (events refreshed; reminders scheduled for saved/RSVP'd events; daily summary refreshed).
- `FakeBackgroundTaskCoordinator` records `registerHandlers` / `scheduleEventSync` / `scheduleReminderRefresh` calls.
- Actual background *execution* is at the system's discretion and requires a device; the logic is covered by tests, and the app registers handlers cleanly at launch.

> Tip: on a connected device you can trigger a registered task early from the debugger with
> `e -l objc -- (void)[[BGTaskScheduler sharedScheduler] _simulateLaunchForTaskWithIdentifier:@"BitFuse.Evently.eventSync"]`.
