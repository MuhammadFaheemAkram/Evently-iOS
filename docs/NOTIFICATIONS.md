# Notifications

Local notifications are isolated behind the `NotificationScheduler` protocol so the app's **scheduling policy** is unit-testable and the `UserNotifications` API lives in exactly one place.

## Types of notification

| Notification | Trigger | When it's scheduled |
|---|---|---|
| **Event reminder** | `UNCalendarNotificationTrigger` at *(event start − lead time)* | Toggling "Remind me" on Event Detail, and on RSVP. |
| **RSVP confirmation** | `UNTimeIntervalNotificationTrigger` (~1s) | Immediately after a successful RSVP. |
| **Daily summary** | Repeating `UNCalendarNotificationTrigger` (09:00) | When notifications are enabled in Settings. |

## Layers

```
Feature (RSVP / Detail / Settings ViewModel)
  → Reminder use cases
     → ReminderRepository (POLICY: enabled? authorized? future?)   ← unit-tested with a fake
        → NotificationScheduler (protocol)
           → UNNotificationScheduler (the only UserNotifications caller)
```

### `NotificationScheduler`

Protocol methods: `authorizationStatus()`, `requestAuthorization()`, `scheduleEventReminder(_:)`, `cancelEventReminder(eventId:)`, `sendRsvpConfirmation(_:)`, `scheduleDailySummary(hour:minute:)`, `cancelDailySummary()`, `pendingReminderEventIds()`. Value types (`EventReminder`, `RsvpConfirmation`, `NotificationAuthorizationStatus`) keep the interface decoupled from `UNNotificationRequest`.

Notification identifiers are centralized in `NotificationID` (e.g. `evently.event-reminder.<eventId>`), which also parses an event id back out of a pending request.

### `ReminderRepository` (the tested policy)

`ReminderRepositoryLive` owns every decision, using the shared `SettingsStore` and an injected `Clock`:

- **Schedule a reminder** only if `notificationsEnabled` **and** the fire date is in the future; otherwise it cancels any existing one.
- **Send a confirmation** only if `notificationsEnabled`.
- **Refresh the daily summary** — schedule it when enabled, cancel it when disabled.

This is exactly what `ReminderRepositoryTests` verifies with a `FakeNotificationScheduler` and a `FixedClock` — no device or permission needed.

## Wiring

- **RSVP** (`RSVPViewModel`): on a successful booking, sends a confirmation and schedules a reminder.
- **Event Detail** (`EventDetailViewModel`): the "Remind me" toggle requests authorization the first time, then schedules or cancels; the toggle reflects what actually got scheduled (past events won't).
- **Settings** (`SettingsViewModel`): toggling notifications requests authorization and refreshes the daily summary; changing the reminder-lead is stored for future scheduling.

## Configuration

Requesting authorization prompts the user via the system. Delivery of scheduled notifications requires granted authorization; the *scheduling logic* is what the test suite covers.
