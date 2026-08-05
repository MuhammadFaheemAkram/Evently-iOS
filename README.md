# Evently

**Evently** is an offline-first iOS event-management app: discover, save, RSVP to, and manage events — all backed by local data with no real network required. It is built as an open-source, portfolio-quality reference app showcasing modern iOS architecture with SwiftUI, the Observation framework, SwiftData, and Swift Concurrency.

> **Status:** Complete (v1.0.0). All eight phases are done — ten screens live on an offline-first data layer, driven by `@Observable` view models, with notifications and background sync behind protocols, **90 tests** passing, and full documentation + CI. See the [roadmap](docs/ROADMAP.md) and [screenshots](docs/SCREENSHOTS.md).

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

There is **no backend**: services are fakes backed by bundled JSON with simulated latency, and **SwiftData is the source of truth**.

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

No accounts, API keys, or network access are required — all data is local.

### Fake API / Demo Data

From Phase 2 onward, service protocols (`EventService`, `OrganizerService`, `ScheduleService`) are backed by `Fake…Service` implementations that decode bundled JSON and simulate latency with `Task.sleep`. An error toggle (`shouldThrowError`, off by default) makes error states easy to exercise. The fakes are structured so a real `URLSession` implementation could replace them without changing any callers.

### Local Persistence

SwiftData is the app's source of truth. Events, saved events, tickets, schedule sessions, and recent searches are stored in a `ModelContainer`; the UI observes the store and the fake API refreshes data *into* it, which is what makes the app offline-capable.

---

## Testing

Tests use **Swift Testing** (`@Test`, `#expect`, `#require`) with protocol-based fakes and an in-memory `ModelContainer`. Coverage grows with each phase (RSVP validation, save/unsave, ticket generation, filtering/search, reminder scheduling, store round-trips, and view-model behavior).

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

---

## License

Released under the [MIT License](LICENSE).
