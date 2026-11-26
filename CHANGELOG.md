# Changelog

All notable changes to this project are documented here. The format is based on
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the project follows
a phased, conventional-commit history.

## [Unreleased] — Phase 9B (branch `feature/api-binding`)

### Added

- Live seats left on Event Detail and RSVP over Server-Sent Events
  (`URLSession.bytes` + an SSE parser), written into SwiftData, reconnecting
  after 3 → 30 s, open only while the screen is visible.
- Notifications, reminder time and preferred city saved on the server
  (`PATCH /settings`, one field per request); cleared at login and logout.
- A Notifications screen (Profile → Notifications, `GET /me/notifications`).
- Load more on Discover with the server's cursor (5 per page).
- The phone's time zone sent to the server when it differs.
- 38 tests and new recordings (live stream, settings, notifications, pages).

### Changed

- Reminder choices: 5, 15, 30 min, 1 h, 2 h, 1 day ("At start" removed: the
  server accepts 5–1440 minutes).
- The preferred city saves on Return / Save instead of every keystroke.

### Fixed

- Logging out from Settings no longer sends `GET /settings` without a token.

## Phase 9A (branch `feature/api-binding`)

### Added

- The Evently API: `APIClient` (token, single-flight refresh, 429 `Retry-After`),
  `EventlyAPI`, DTOs; tokens in the Keychain; login / sign-up screen and a
  session gate; Log Out in Settings.
- Server-backed events (featured + upcoming in parallel), event detail with
  real ticket types and seats left, search, saved events, schedule bookmarks,
  RSVP with an Idempotency-Key, tickets with their event and status, cancel by
  ticket id, organizers, the profile.
- `NSAllowsLocalNetworking`.
- 46 tests, a fake server and recorded API responses.

### Removed

- The fake services, bundled demo JSON, demo seeding, "Clear cache" and
  "Reset demo data".

## [1.0.0] — 2026-08-05

First complete release: all ten screens, offline-first data, notifications,
background sync, tests, and documentation.

### Phase 1 — Foundation (`feat(app): setup evently foundation`)
- Swift 6 / iOS 17 project configuration, folder structure.
- Design-system base, `AppEnvironment` composition root, `Route`/`Router`, `TabView` shell.

### Phase 2 — Data Layer (`feat(data): implement data models and swiftdata store`)
- Domain models, DTOs, SwiftData entities, mappers, stores.
- Fake JSON services, repositories, demo seeder, DI wiring.
- Unit-test target with in-memory `ModelContainer`.

### Phase 3 — Discover + Event Detail (`feat(discover): implement discover and event detail`)
- Featured carousel, category filter, upcoming list, pull-to-refresh, save/unsave.
- Event Detail with organizer/agenda previews, reminder toggle, RSVP entry.

### Phase 4 — Search + Saved (`feat(search): implement search and saved events`)
- Debounced search, filter sheet, persisted recent searches.
- Fully-offline Saved list with remove.

### Phase 5 — RSVP + Tickets + Schedule (`feat(rsvp): implement rsvp, tickets, and schedule`)
- RSVP flow with ticket-type selection and a navigate-to-ticket effect.
- Tickets with upcoming/past tabs and a real scannable QR code.
- Schedule/Agenda with day filtering and bookmarks.

### Phase 6 — Organizer + Profile + Settings (`feat(profile): implement organizer, profile, and settings`)
- Organizer profiles, user profile with counts + edit.
- Settings: app-wide appearance, notification preferences, preferred city, clear cache / reset demo data.

### Phase 7 — Notifications + Background (`feat(reminders): implement notifications and background sync`)
- `NotificationScheduler` (reminders, RSVP confirmation, daily summary) behind a protocol.
- `BackgroundTaskCoordinator` (event sync, reminder refresh) via `BGTaskScheduler`.
- Tested reminder policy via a fake scheduler + fixed clock.

### Phase 8 — Documentation & CI (`docs(project): finalize evently documentation and CI setup`)
- Full docs set (architecture, data model, notifications, background, testing, learning & interview notes).
- GitHub Actions iOS CI (build + test), issue/PR templates, screenshots.

[1.0.0]: https://github.com/
