# Roadmap

Evently was built in eight phases, each ending in a single conventional commit
and a phase summary in [`docs/`](.). All phases are complete.

## Completed

| Phase | Focus | Commit |
|---|---|---|
| 1 ✅ | Foundation — config, design system base, DI, navigation, tab shell | `feat(app): setup evently foundation` |
| 2 ✅ | Data layer — models, DTOs, SwiftData store, fake services, repositories | `feat(data): implement data models and swiftdata store` |
| 3 ✅ | Discover + Event Detail | `feat(discover): implement discover and event detail` |
| 4 ✅ | Search + Saved | `feat(search): implement search and saved events` |
| 5 ✅ | RSVP + Tickets + Schedule | `feat(rsvp): implement rsvp, tickets, and schedule` |
| 6 ✅ | Organizer + Profile + Settings | `feat(profile): implement organizer, profile, and settings` |
| 7 ✅ | Notifications + Background sync | `feat(reminders): implement notifications and background sync` |
| 8 ✅ | Documentation & CI | `docs(project): finalize evently documentation and CI setup` |
| 9A ✅ | The Evently API (branch `feature/api-binding`): login, Keychain tokens, server-backed events, search, saved, schedule, RSVP with real ticket types + Idempotency-Key, tickets, organizers, profile; SwiftData as the cache — [summary](PHASE_9A_SUMMARY.md) | `feat(api): …` |
| 9B ✅ | Live seats (SSE, own parser, reconnect 3→30 s), `/settings` (one field per PATCH, theme stays local), Notifications screen, Load more with the cursor, time-zone sync — [summary](PHASE_9B_SUMMARY.md) | `feat(api): …` |

Per-phase write-ups: [`PHASE_1_SUMMARY.md`](PHASE_1_SUMMARY.md) … [`PHASE_7_SUMMARY.md`](PHASE_7_SUMMARY.md).

## Future ideas

These are natural next steps that build on the existing seams — none are required
for the app to be complete.

### Data & sync
- Replace read → refresh → re-read with **reactive SwiftData observation** so any change updates the UI automatically.
- Move heavy writes to a background `ModelActor`.
- Introduce lightweight schema migrations once the model stabilizes.
- Cache remote images to disk for true offline imagery.

### Features
- Notification-tap **deep links** that route to the relevant event or ticket.
- A dedicated **ticket-detail** screen with a full-screen QR.
- "Add to Calendar" (`.ics`) from a ticket.
- A "my agenda" view of bookmarked sessions, with overlap detection.
- Preferred-city **picker** sourced from seeded events, and profile avatar selection.

### Platform & polish
- Reschedule all reminders when the reminder-lead setting changes.
- Swap the fake `URLSession`-style services for a real backend without touching callers.
- Widgets and a Live Activity for the next upcoming event.
- Localization and expanded accessibility auditing.

### Engineering
- Snapshot tests for the design-system components.
- UI tests for the core flows (discover → detail → RSVP → ticket).
- Code coverage reporting in CI.
