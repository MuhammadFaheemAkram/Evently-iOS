# Evently

**Evently** is an offline-first iOS event-management app: discover, save, RSVP to, and manage events — all backed by local data with no real network required. It is built as an open-source, portfolio-quality reference app showcasing modern iOS architecture with SwiftUI, the Observation framework, SwiftData, and Swift Concurrency.

> **Status:** Phases 1–8 (`main`) are the complete offline app. **Phase 9A** (branch `feature/api-binding`) connects it to the **Evently API** (async FastAPI, `~/BitFuse/Python/evently-api`), the same backend as the Android app: login, tokens in the Keychain, and events, search, saved events, schedule, RSVP with real ticket types, tickets, organizers and the profile on the server, with SwiftData as the cache. **Phase 9B** adds live "seats left" (Server-Sent Events), settings saved on the server, a Notifications screen, Load more and time-zone sync. **174 tests** passing. See the [roadmap](docs/ROADMAP.md), [PHASE_9A_SUMMARY](docs/PHASE_9A_SUMMARY.md) and [PHASE_9B_SUMMARY](docs/PHASE_9B_SUMMARY.md).

---

## Features

Evently lets users:

- Browse featured and upcoming events by category (Discover)
- Search events (debounced) with filters and recent searches
- View rich event details with agenda and organizer previews
- RSVP / book events and choose a ticket type
- View and manage tickets (upcoming / past) with a QR-code placeholder
- Save favorite events for offline access
- Browse an event schedule/agenda and bookmark sessions
- View organizer profiles
- Manage their profile and app settings
- Receive event reminders via local notifications
- Work fully offline with cached data

**Phase 9A:** the data comes from the Evently API; **SwiftData is the cache** (read offline, write online). On `main` there is no backend: fakes backed by bundled JSON.

---

## Tech Stack

| Area | Choice |
|---|---|
| Language | Swift 6 (Swift 6 language mode, strict concurrency) |
| Min deployment | iOS 17.0 · Xcode 16+ (built with Xcode 26) |
| UI | SwiftUI |
| State / observation | Observation framework (`@Observable`, `@State`, `@Bindable`, `@Environment`) |
| Concurrency | `async/await`, `Task`, actors, `@MainActor`, `Sendable` |
| Persistence | SwiftData (offline cache / source of truth) |
| Preferences | `@AppStorage` behind a settings store |
| Notifications | `UserNotifications` (reminders, RSVP confirmation, daily summary) |
| Background | `BGTaskScheduler` (event sync, reminders) |
| DI | Protocol-based constructor injection with one composition root (`AppEnvironment`) |
| Testing | Swift Testing with protocol fakes |

---

## Architecture

Evently follows a layered, unidirectional, offline-first architecture:

```
SwiftUI View
   → @Observable ViewModel (read-only state, receives intents)
      → UseCase
         → Repository (protocol)
            → SwiftData store  ⇆  Fake API service (bundled JSON)
   ← state flows back up to the View
```

Principles (see `00-CONVENTIONS.md` for the full set):

1. **Views are mostly stateless** — they render state and forward intents.
2. **View models are `@Observable`** and expose read-only state.
3. **Repositories hide data sources** behind domain-defined protocols.
4. **Separate models per layer** — DTO (Codable) · persistence (`@Model`) · domain (struct) · UI, with mappers between them.
5. **Single source of truth** — the UI observes SwiftData; the network layer never drives the UI directly.
6. **Type-safe navigation** — a `Route` enum + `navigationDestination`; detail screens are never tab roots.
7. **Explicit async states** — loading / success / empty / error (plus stale/offline where relevant).
8. **Isolated side effects** — notifications and background work sit behind `NotificationScheduler` / `BackgroundTaskCoordinator` protocols.

### SwiftData → Core Data note

SwiftData is a modern, Swift-native layer built **on top of Core Data**. `@Model` classes map to Core Data entities, the `ModelContainer`/`ModelContext` correspond to Core Data's `NSPersistentContainer`/`NSManagedObjectContext`, and `@Query` wraps a fetch request. Choosing SwiftData keeps the model layer declarative and `Sendable`-friendly while remaining interoperable with the underlying Core Data stack.

---

## Folder Structure

```
Evently/
├── App/                 App entry point (EventlyApp) and RootView shell
├── Core/
│   ├── Common/          Clock, AppError, RelativeTime, shared utilities
│   ├── DesignSystem/    Theme + reusable components (EButton, SearchField, …)
│   └── Navigation/      AppTab, Route, Router, RouteDestinationView
├── DI/                  AppEnvironment (composition root)
└── Feature/
    ├── Discover/  Search/  Saved/  Tickets/  Profile/    (tab roots)
    └── EventDetail/  RSVP/  Organizer/  Schedule/  Settings/  (pushed screens)
```

The Xcode target uses a **file-system-synchronized group**, so the on-disk folder structure and the project navigator stay in lockstep.

---

## Navigation

A `TabView` hosts five tabs — **Discover · Search · Saved · Tickets · Profile** — and each tab owns an independent `NavigationStack`. Detail screens (Event Detail, RSVP, Organizer, Schedule, Settings) are pushed via a type-safe `Route` enum through a central `Router`, so navigation state is centralized, testable, and refactor-safe.

---

## How to Run

1. Open `Evently.xcodeproj` in Xcode 16 or newer.
2. Select the **Evently** scheme and an iOS 17+ simulator.
3. Press **Run** (⌘R).

**Phase 9A:** start the Evently API first (`~/BitFuse/Python/evently-api`, port 8002, with PostgreSQL running), then log in, e.g. as the demo attendee `attendee@evently.app` (password in the API's `.env`). Another server: set `EVENTLY_API_BASE_URL` in the scheme's environment (default `http://127.0.0.1:8002/api/v1/`).

### The API and the cache (Phase 9A)

`EventlyAPI` has one function per endpoint; `APIClient` adds the token, refreshes it once on a 401 (shared by parallel requests), and turns errors into the server's own messages. Repositories write to the server first and then cache its answer in SwiftData; screens read the cache, so what was loaded stays readable offline. Logging in or out wipes the cache and this phone's reminders. The fake services and bundled demo JSON of Phases 2–8 were removed (they remain on `main`).

### Live seats, settings and notifications (Phase 9B)

- **Live seats:** Event Detail and RSVP keep one Server-Sent Events connection (`GET /events/{id}/live`) open while they're visible. The numbers go into SwiftData, and a dropped connection retries after 3 → 30 s.
- **Settings:** notifications, reminder time and preferred city are saved on the server, one field per `PATCH /settings`. The theme stays on the phone.
- **Profile → Notifications:** what the server sent (`GET /me/notifications`). Sent notifications need the API's worker (`NOTIFICATION_WORKER_ENABLED=true`) and its fake push provider on port 8003.
- **Discover:** Load more pages with the server's cursor.
- **Time zone:** the phone's zone is sent when the server's differs.

---

## Testing

Tests use **Swift Testing** (`@Test`, `#expect`, `#require`) with an in-memory `ModelContainer` and, since Phase 9A, a **fake server** (`StubServer`, a `URLProtocol`) answering with JSON recorded from the real API. 174 tests:
- the API client (refresh, errors, 429) and contract tests on every recording;
- the cache rules, idempotent booking and login/logout;
- every view model;
- 9B: the SSE parser and reconnects, settings PATCH bodies, paging, notifications.

---

## Documentation

**Guides**

- [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) — layers, data flow, and the rules that keep it testable
- [`docs/DATA_MODEL.md`](docs/DATA_MODEL.md) — DTO / entity / domain models, SwiftData schema, seed data
- [`docs/NOTIFICATIONS.md`](docs/NOTIFICATIONS.md) — local notifications behind `NotificationScheduler`
- [`docs/BACKGROUND_TASKS.md`](docs/BACKGROUND_TASKS.md) — `BGTaskScheduler` behind `BackgroundTaskCoordinator`
- [`docs/TESTING.md`](docs/TESTING.md) — Swift Testing approach, fakes, and gotchas
- [`docs/LEARNING_NOTES.md`](docs/LEARNING_NOTES.md) — every iOS/Swift concept, with pointers into the code
- [`docs/INTERVIEW_NOTES.md`](docs/INTERVIEW_NOTES.md) — Q&A tailored to the app
- [`docs/ROADMAP.md`](docs/ROADMAP.md) · [`docs/SCREENSHOTS.md`](docs/SCREENSHOTS.md)

**Phase write-ups**

- [Phase 1 — Foundation](docs/PHASE_1_SUMMARY.md) · [Phase 2 — Data Layer](docs/PHASE_2_SUMMARY.md) · [Phase 3 — Discover + Detail](docs/PHASE_3_SUMMARY.md) · [Phase 4 — Search + Saved](docs/PHASE_4_SUMMARY.md)
- [Phase 5 — RSVP + Tickets + Schedule](docs/PHASE_5_SUMMARY.md) · [Phase 6 — Organizer + Profile + Settings](docs/PHASE_6_SUMMARY.md) · [Phase 7 — Notifications + Background](docs/PHASE_7_SUMMARY.md) · [Phase 8 — Documentation & CI](docs/PHASE_8_SUMMARY.md)

---

## Screenshots

| Discover | Event Detail | Search | Tickets |
|---|---|---|---|
| ![Discover](docs/screenshots/01-discover.png) | ![Event Detail](docs/screenshots/02-event-detail.png) | ![Search](docs/screenshots/03-search.png) | ![Tickets](docs/screenshots/05-tickets.png) |

| Schedule | Saved | Profile | Settings |
|---|---|---|---|
| ![Schedule](docs/screenshots/06-schedule.png) | ![Saved](docs/screenshots/07-saved.png) | ![Profile](docs/screenshots/09-profile.png) | ![Settings](docs/screenshots/10-settings.png) |

More (Filters, Organizer, Dark mode) in [`docs/SCREENSHOTS.md`](docs/SCREENSHOTS.md).

---

## Roadmap

| Phase | Focus |
|---|---|
| 1 ✅ | Foundation — project config, design system base, DI, navigation, tab shell |
| 2 ✅ | Data layer — models, DTOs, SwiftData store, fake services, repositories |
| 3 ✅ | Discover + Event Detail |
| 4 ✅ | Search + Saved |
| 5 ✅ | RSVP + Tickets + Schedule |
| 6 ✅ | Organizer + Profile + Settings |
| 7 ✅ | Notifications + Background sync |
| 8 ✅ | Documentation & CI |
| 9A ✅ | The Evently API: login, Keychain tokens, events / search / saved / schedule / RSVP / tickets / organizers / profile on the server (branch `feature/api-binding`) |
| 9B ✅ | Live seats (SSE), `/settings`, Notifications screen, Load more, time-zone sync |

---

## License

Released under the [MIT License](LICENSE).
