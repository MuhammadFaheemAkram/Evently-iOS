# Phase 2 — Data Layer

## Phase Goal

Phase 1 gave the app a shell; Phase 2 gives it **data**. The goal is a complete, offline-first data layer: domain models, a fake network, a SwiftData store that is the source of truth, and repositories that hide all of it behind protocols. Feature screens (Phases 3+) then depend only on those protocols — never on JSON, SwiftData, or mapping details.

The problem this solves is coupling and testability. By separating four representations of the same concept — **DTO** (wire), **entity** (persistence), **domain** (business), and later **UI** — and mapping between them, each layer can change independently. The network never drives the UI directly; instead the API refreshes SwiftData, and the UI reads from SwiftData, which is exactly what makes the app work offline.

## What Was Implemented

- **Domain models** — `Event`, `Organizer`, `Ticket`, `ScheduleSession`, `UserProfile`, `EventLocation`, and the `EventCategory` / `PriceType` / `TicketType` enums. All plain `Sendable` value types.
- **DTOs** — `EventDTO` (+ `EventLocationDTO`), `OrganizerDTO`, `TicketDTO`, `ScheduleSessionDTO`, `RsvpRequestDTO`, decoded from bundled JSON with an ISO-8601 date strategy.
- **Fake services** — `EventService`, `OrganizerService`, `ScheduleService` protocols with `Fake…` implementations backed by JSON, simulated latency, and an error toggle (off by default).
- **SwiftData entities** — `EventEntity`, `OrganizerEntity` (with an inverse relationship), `TicketEntity`, `ScheduleSessionEntity`, `RecentSearchEntity`, `UserProfileEntity`, plus `ModelContainerFactory`.
- **Stores** — `EventStore`, `TicketStore`, `ScheduleStore`, `RecentSearchStore`, `ProfileStore`: thin `@MainActor` CRUD over the `ModelContext`.
- **Mappers** — `EventMapper`, `OrganizerMapper`, `TicketMapper`, `ScheduleSessionMapper`, `ProfileMapper` translating DTO ↔ entity ↔ domain and preserving per-user flags.
- **Repositories** — protocols in `Domain/Repository`, `…Live` implementations in `Data/Repository` for events, saved, search, RSVP, tickets, schedule, organizer, and profile, plus a shared `EventUpsert` helper.
- **Demo seed** — `DemoDataSeeder` populates the store from JSON on first launch (idempotent); `AppEnvironment.bootstrap()` runs it.
- **DI** — `AppEnvironment` now assembles the container, stores, services, and all repositories, and guards against interfering with unit-test hosts.
- **Tests** — a new `EventlyTests` target (Swift Testing) with 34 tests across stores, mappers, fake services, repositories, and the seeder, plus a shared scheme wired for `xcodebuild test`.

## iOS / Swift Concepts Demonstrated

- **SwiftData** — `@Model`, `@Attribute(.unique)`, `@Relationship` with an inverse, `ModelContainer`, `ModelContext`, `FetchDescriptor`, `#Predicate`, `SortDescriptor`, and `isStoredInMemoryOnly` for tests.
- **Four-layer model separation** with mapper functions (DTO / entity / domain).
- **Protocol-oriented repositories** returning domain types; `any` existentials for injection.
- **`Codable`** with `JSONDecoder.dateDecodingStrategy = .iso8601`.
- **Structured concurrency** — `async/await` service calls, `Task.sleep(for:)` latency, `Sendable` value types, and `@MainActor`-isolated stores/repositories.
- **Swift Testing** — `@Suite`, `@Test`, `#expect`, `#require`, `.serialized`, and in-memory fixtures.
- **Offline-first data flow** — refresh writes to the store; reads come from the store.

## Data Flow

```
Fake API (JSON → DTO)
   → Repository (upsert via Mapper)
      → SwiftData store (EventEntity … )      ← source of truth
   Repository read (Entity → domain via Mapper)
      → domain model (Event … )
         → (Phase 3+) ViewModel → SwiftUI View
```

Refresh and read are two separate paths that meet at SwiftData, which is what allows the UI to render cached data with no network.

## Important Files Added

| File | Purpose |
|---|---|
| `Domain/Model/*.swift` | Domain value types and enums. |
| `Core/Networking/DTO/*.swift` | Codable wire models. |
| `Core/Networking/BundledJSONLoader.swift` | Decodes bundled JSON with a shared date strategy. |
| `Core/Networking/Service/*.swift` | Service protocols and fake implementations. |
| `Core/Networking/Resources/*.json` | Seed data (events, organizers, schedule). |
| `Core/Persistence/Entity/*.swift` | `@Model` persistence entities. |
| `Core/Persistence/ModelContainerFactory.swift` | Builds persistent / in-memory containers. |
| `Core/Persistence/Store/*.swift` | `@MainActor` CRUD stores. |
| `Data/Mapper/*.swift` | DTO ↔ entity ↔ domain mappers. |
| `Data/Repository/*.swift` | Repository implementations + `EventUpsert`. |
| `Data/Seed/DemoDataSeeder.swift` | First-launch store seeding. |
| `EventlyTests/*.swift` | Swift Testing suites and fixtures. |

## Important Types Added

- **`EventEntity` / `OrganizerEntity` / …** (`@Model`, persistence) — the offline source of truth; separate from domain so the schema can evolve.
- **`…DTO`** (Codable, networking) — decouple the app from the wire format.
- **`FakeEventService` / …** (services) — JSON-backed stand-ins that a real `URLSession` client could replace without touching callers.
- **`EventStore` / …** (`@MainActor`, persistence) — isolate raw SwiftData access from business logic.
- **`EventRepositoryLive` / …** (`@MainActor`, data) — implement domain protocols by coordinating service + store + mapper.
- **`EventMapper` / …** (data) — pure translation functions; also where per-user flags are preserved on refresh.
- **`DemoDataSeeder`** (data) — makes the app offline-first from first launch.

## Folder Structure Changes

New folders: `Domain/Model`, `Domain/Repository`, `Core/Networking/{DTO,Service,Resources}`, `Core/Persistence/{Entity,Store}`, `Data/{Mapper,Repository,Seed}`, and a new `EventlyTests/` test target.

## Interview Notes

- **Q: How does SwiftData relate to Core Data?**
  SwiftData is built on Core Data. `@Model` ↔ an `NSManagedObject` entity, `ModelContainer` ↔ `NSPersistentContainer`, `ModelContext` ↔ `NSManagedObjectContext`, `@Query`/`FetchDescriptor` ↔ `NSFetchRequest`. SwiftData adds a Swift-native, `Sendable`-friendly, declarative API.
- **Q: Why keep DTO, entity, and domain models separate?**
  Each answers to a different owner — the API, the database, and business logic. Separating them means a change in one (a renamed JSON field, a new column) doesn't ripple into the others; mappers absorb the difference.
- **Q: What makes the app "offline-first" here?**
  The UI reads from SwiftData, never directly from the network. The API's only job is to refresh the store. If the network is unavailable, reads still succeed from cached data.
- **Q: Why do stores and repositories run on `@MainActor`?**
  They use the container's `mainContext`, which is main-actor bound. Keeping the whole read/write path on the main actor avoids cross-context data races; heavier work could later move to a `ModelActor`.
- **Q: A SwiftData context trapped at runtime in tests — why?**
  A `ModelContext` doesn't strongly retain its `ModelContainer`. A helper that returned `makeInMemory().mainContext` let the container deallocate, invalidating the context. Retaining the container for the test's lifetime fixed it.
- **Q: How are per-user flags (`isSaved`, `isRsvped`, `isBookmarked`) preserved across a refresh?**
  Mappers copy only API-owned fields onto the existing entity and leave the user-owned flags untouched, so refreshing event data never wipes a user's saves or RSVPs.

## Learning Checklist

- ✅ Model data with SwiftData `@Model`, unique attributes, and relationships
- ✅ Separate DTO / entity / domain models with mappers
- ✅ Build a fake, JSON-backed network behind protocols
- ✅ Implement offline-first repositories (refresh → store → read)
- ✅ Seed a store idempotently on first launch
- ✅ Assemble everything in one composition root
- ✅ Write Swift Testing suites with in-memory containers
- ✅ Add a unit-test target and a shared scheme to an Xcode project
- □ Drive these repositories from `@Observable` view models (Phase 3)
- □ Observe SwiftData changes reactively in the UI (Phase 3+)

## Future Improvements

- Expose reactive observation (e.g. `AsyncStream` or `@Query`) so the UI updates automatically after a refresh, rather than re-reading.
- Move heavy writes to a background `ModelActor` to keep the main actor free.
- Add `ReminderRepository` and `SettingsRepository` (Phases 6–7) to the composition root.
- Introduce lightweight schema migrations once the model stabilizes.
