# Evently

**Evently** is an offline-first iOS event-management app: discover, save, RSVP to, and manage events — all backed by local data with no real network required. It is built as an open-source, portfolio-quality reference app showcasing modern iOS architecture with SwiftUI, the Observation framework, SwiftData, and Swift Concurrency.

> **Status:** Phase 7 (Notifications + Background) complete. Local notifications (event reminders, RSVP confirmations, a daily summary) and background tasks (event sync, reminder refresh) are wired behind `NotificationScheduler` and `BackgroundTaskCoordinator` protocols, with a tested `ReminderRepository` owning the scheduling policy. All ten screens are live on the offline-first data layer, driven by `@Observable` view models and under test (90 tests). One phase remains: documentation & CI (8).

---

## Features

Evently is being built in phases. When complete it will let users:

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

- [`docs/PHASE_1_SUMMARY.md`](docs/PHASE_1_SUMMARY.md) — Foundation phase write-up
- [`docs/PHASE_2_SUMMARY.md`](docs/PHASE_2_SUMMARY.md) — Data Layer phase write-up
- [`docs/PHASE_3_SUMMARY.md`](docs/PHASE_3_SUMMARY.md) — Discover + Event Detail phase write-up
- [`docs/PHASE_4_SUMMARY.md`](docs/PHASE_4_SUMMARY.md) — Search + Saved phase write-up
- [`docs/PHASE_5_SUMMARY.md`](docs/PHASE_5_SUMMARY.md) — RSVP + Tickets + Schedule phase write-up
- [`docs/PHASE_6_SUMMARY.md`](docs/PHASE_6_SUMMARY.md) — Organizer + Profile + Settings phase write-up
- [`docs/PHASE_7_SUMMARY.md`](docs/PHASE_7_SUMMARY.md) — Notifications + Background phase write-up
- Additional docs (`ARCHITECTURE.md`, `DATA_MODEL.md`, `NOTIFICATIONS.md`, `BACKGROUND_TASKS.md`, `TESTING.md`, learning notes) are finalized in later phases.

---

## Screenshots

_Screenshots will be added as feature screens are implemented (see `docs/SCREENSHOTS.md`, forthcoming)._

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
| 8 | Documentation & CI |

---

## License

Released under the [MIT License](LICENSE).
