# Architecture

Evently is a **layered, unidirectional, offline-first** SwiftUI app. This document describes the layers, the data flow, and the rules that keep the codebase testable and easy to reason about.

## Guiding principles

1. **Views are mostly stateless** — they render `state` and forward intents.
2. **View models are `@Observable`** and expose read-only state.
3. **Repositories hide data sources** behind protocols defined in the domain layer.
4. **Separate models per layer** — DTO (wire) · entity (persistence) · domain (business) · UI — with mappers between them.
5. **Single source of truth** — the UI observes SwiftData; the network never drives the UI directly.
6. **Type-safe navigation** — a `Route` enum + `navigationDestination`; detail screens are never tab roots.
7. **Explicit async states** — loading / success / empty / error everywhere.
8. **Isolated side effects** — notifications and background work sit behind `NotificationScheduler` / `BackgroundTaskCoordinator`.

## Layers

```
┌───────────────────────────────────────────────────────────────┐
│ Feature/            SwiftUI Views  +  @Observable ViewModels    │  UI
│                     (DiscoverView, EventDetailViewModel, …)      │
├───────────────────────────────────────────────────────────────┤
│ Domain/             Models · Repository protocols · UseCases     │  Business
│                     (Event, EventRepository, RsvpEventUseCase)   │  (no platform imports)
├───────────────────────────────────────────────────────────────┤
│ Data/               Repository impls · Mappers (9A: no seeder)    │  Data
│                     (EventRepositoryLive, EventMapper)           │
├───────────────────────────────────────────────────────────────┤
│ Core/  Networking (APIClient + EventlyAPI + DTOs, 9B: SSE) · Auth│  Infrastructure
│        Persistence (SwiftData entities, stores, container)      │
│        Storage (SettingsStore) · Notifications · Background      │
│        Navigation (Route/Router) · DesignSystem                 │
├───────────────────────────────────────────────────────────────┤
│ DI/                 AppEnvironment (composition root)           │  Wiring
└───────────────────────────────────────────────────────────────┘
```

Dependencies point **downward**: features depend on domain protocols; `Data` and `Core` implement them; `DI` wires everything together. The domain layer imports only `Foundation`.

## Data flow (offline-first)

```
SwiftUI View
  → @Observable ViewModel (reads state, sends intents)
     → UseCase
        → Repository (protocol)
           → SwiftData store   ⇆   Evently API (9A; fakes on `main`)
  ← state flows back up to the View
```

The two halves meet at **SwiftData**:

- **Refresh** path: `EventlyAPI (DTO) → Repository upsert (Mapper) → SwiftData`.
- **Write** path (9A): server first (`PUT`, `POST`, `DELETE`), then the server's answer into SwiftData. Offline, a write fails with a clear message; there is no sync queue.
- **Read** path: `SwiftData (Entity) → Repository (Mapper) → domain model → ViewModel → View`.

Because reads come from the store, the app keeps working offline: cached data renders even when a refresh fails. Phase 9A adds the session gate (`RootView`: login screen or tabs) and wipes the store at login and logout. See [PHASE_9A_SUMMARY](PHASE_9A_SUMMARY.md).

**Live path (9B):** `View.task → ViewModel.watchLive() → LiveSeatsRepository.watch (AsyncStream, reconnects) → SSELiveSeatsSource (URLSession.bytes + SSEParser)`. Each update is written into SwiftData and the ViewModel re-reads the event, so live numbers follow the same read path as everything else. Leaving the screen cancels the task, which closes the connection. See [PHASE_9B_SUMMARY](PHASE_9B_SUMMARY.md).

## Composition root

`AppEnvironment` (in `DI/`) is the single place that assembles the app: it builds the `ModelContainer`, the persistence stores, the API client and `AuthSession` (9A), all repositories, the `SettingsStore`, the `NotificationScheduler`, and the `BackgroundTaskCoordinator`. It is injected into SwiftUI via `.environment(...)`, and every screen resolves its dependencies from it. Tests construct an `AppEnvironment` with an in-memory container, fake side-effect implementations and (9A) a fake server.

## Navigation

A `TabView` hosts five tabs — Discover · Search · Saved · Tickets · Profile — each with its own `NavigationStack` bound to a per-tab `NavigationPath` in the `Router`. Pushed screens (Event Detail, RSVP, Organizer, Schedule, Settings) are resolved from a `Hashable` `Route` enum by a single `RouteDestinationView`.

## Side effects behind protocols

- **`SettingsStore`** — the only type that reads/writes `UserDefaults`.
- **`NotificationScheduler`** (`UNNotificationScheduler`) — the only type that touches `UserNotifications`. Reminder *policy* lives in `ReminderRepository`, which is unit-tested with a fake scheduler.
- **`BackgroundTaskCoordinator`** (`BGTaskCoordinator`) — the only type that touches `BGTaskScheduler`; work is injected as `@Sendable` closures.

## Concurrency

Swift 6 language mode with strict concurrency. UI-facing types are `@MainActor`; shared value types are `Sendable`; the fake services are value types (trivially `Sendable`); platform edges use `@Sendable` closures and, where a non-`Sendable` system type (`BGTask`) must be captured, a documented `nonisolated(unsafe)`.

## SwiftData → Core Data note

SwiftData is built on Core Data. `@Model` ↔ a Core Data entity, `ModelContainer` ↔ `NSPersistentContainer`, `ModelContext` ↔ `NSManagedObjectContext`, and `@Query`/`FetchDescriptor` ↔ `NSFetchRequest`. Choosing SwiftData keeps the model layer declarative and `Sendable`-friendly while remaining interoperable with the underlying Core Data stack.
