# Learning Notes

A tour of the iOS/Swift concepts Evently demonstrates, with pointers to where
each lives in the codebase. Per-phase detail is in the `PHASE_*_SUMMARY.md` files.

## SwiftUI & app structure
- **`@main App` lifecycle** with a single composition root injected via `.environment` — `App/EventlyApp.swift`, `DI/AppEnvironment.swift`.
- **`TabView` + per-tab `NavigationStack`**, each bound to its own `NavigationPath` — `App/RootView.swift`, `Core/Navigation/Router.swift`.
- **Type-safe navigation** with a `Hashable` `Route` enum resolved by one `navigationDestination` — `Core/Navigation/Route.swift`, `RouteDestinationView.swift`.
- **Building a view model lazily from `@Environment`** inside `.task` (the environment isn't available at `init`) — every `…View.swift`.
- Layout & interaction: `TabView(.page)` carousel, `.refreshable`, `.safeAreaInset`, `.contextMenu`, `presentationDetents`, `confirmationDialog`, `.alert`, multiline `TextField(axis:)`, `.onChange` for one-shot effects.

## Observation & state
- **`@Observable`** view models exposing read-only `private(set) var state`; SwiftUI re-renders only on the properties a view actually reads.
- **`@Bindable`** to derive bindings from an observable object; manual `Binding(get:set:)` to bridge `private(set)` state to controls.
- **Explicit, `Equatable` UI state** modeling loading / success / empty / error on every async surface.

## Concurrency (Swift 6, strict)
- **`async/await`** throughout; `@MainActor` isolation for UI/persistence types; `Sendable` value types.
- **Structured-concurrency debounce** — a cancellable `Task` + `Task.sleep`, interval injected for tests — `Feature/Search/SearchViewModel.swift`.
- **One-shot effects** consumed via `.onChange` then acknowledged — `Feature/RSVP`.
- **Edges:** `@Sendable` closures for background work; `nonisolated(unsafe)` for the non-`Sendable` `BGTask`; avoiding `self` capture during `init`; `nonisolated` value types (`SystemClock`).

## SwiftData
- **`@Model`**, `@Attribute(.unique)`, `@Relationship(inverse:)`, `ModelContainer`/`ModelContext`, `FetchDescriptor`, `#Predicate`, `SortDescriptor`.
- **In-memory containers** (`isStoredInMemoryOnly`) for previews/tests.
- **Offline-first** read/refresh split; per-user flags preserved across refreshes by mappers.
- Gotchas learned the hard way: a `ModelContext` doesn't retain its `ModelContainer`; bulk `delete(model:)` can fail on related entities (delete per-instance).

## Architecture
- **Four model representations** (DTO / entity / domain / UI) with mapper functions — `Data/Mapper/`.
- **Repositories behind domain protocols**; **use cases** as small, named, testable operations — `Domain/`.
- **Isolated side effects** behind protocols: `SettingsStore` (UserDefaults), `NotificationScheduler` (UserNotifications), `BackgroundTaskCoordinator` (BGTaskScheduler).

## Platform frameworks
- **`UserNotifications`** — authorization, calendar/interval triggers, pending queries — `Core/Notifications/`.
- **`BGTaskScheduler`** — register at launch, submit app-refresh/processing requests, expiration handling — `Core/Background/`.
- **Core Image** — QR generation (`CIFilter.qrCodeGenerator`) with caching — `Core/DesignSystem/QRCodeView.swift`.
- **`@AppStorage`-style persistence** wrapped in an observable store — `Core/Storage/SettingsStore.swift`.
- **`Codable`** with an ISO-8601 date strategy for bundled JSON — `Core/Networking/`.

## The real API (Phase 9A)

The Android Evently app's 8A was the specification, and the networking/auth
layer came from SpendWise iOS 8A.

| Job | iOS (this app) | Android Evently |
|---|---|---|
| HTTP | `URLSession` async/await (`APIClient`, `EventlyAPI`) | Retrofit + OkHttp |
| Token + refresh | `APIClient` (one shared refresh `Task`) | `AuthInterceptor` + synchronized `TokenAuthenticator` |
| Tokens at rest | Keychain | DataStore + Keystore AES/GCM |
| Cache | SwiftData | Room |
| Summary vs detail | `EventUpsert` | `EventDao.upsertSummaries` |
| Booking retries | `Idempotency-Key` header, key kept per attempt | the same |
| Fake server in tests | `StubServer` (`URLProtocol`) | MockWebServer |

- **Codable values inside a `@Model`** — `EventEntity.ticketOptions:
  [TicketOption]` is stored as one composite attribute: no extra table for
  data that's always replaced together.
- **Idempotency** — the server remembers the answer per key; the client
  must send the SAME key on a retry and a NEW key for a different request.
- **Pattern-matching errors** — `catch AppError.server(_, _, 404)` handles
  one status and lets the rest propagate.
- **`async let` needs `Sendable`** — a protocol-typed value crossing into a
  child task must be `Sendable`; `@MainActor` classes already are.

## Live data, settings sync, paging (Phase 9B)

| Job | iOS (this app) | Android Evently |
|---|---|---|
| SSE client | `URLSession.bytes(for:)` + our `SSEParser` | `okhttp-sse` `EventSource` |
| Stream as a value | `AsyncThrowingStream` / `AsyncStream` | `callbackFlow` / `flow { }` |
| Open only while visible | the screen's `.task` (cancelled on disappear) | `stateIn(WhileSubscribed(5_000))` |
| Stop = | task cancellation → `onTermination` → request cancelled | collector gone → `awaitClose { cancel() }` |
| One-field PATCH with `null` | enum + custom `encode(to:)` / `encodeNil` | a hand-built `JsonObject` |
| Double tap / stale page | main-actor flag + generation counter | `Mutex` |

- **`bytes.lines` drops empty lines.** Measured: a file with 8 lines (4 empty)
  gave 4. SSE ends a message with an empty line, so the bytes are split by hand.
- **Cancellation is the off switch.** Nothing calls "disconnect": leaving
  the screen cancels the `.task`, the `for await` ends, and `onTermination`
  cancels the producer task and its HTTP request.
- **Backoff** (3, 6, 12, 24, 30 s) so a restarted server isn't hit by every
  phone at the same moment; a received update resets it.
- **Phone settings vs account settings.** The theme is how this phone looks.
  Notifications / reminder time / city are what the server does for the
  user, so they live there, and are cleared at logout.
- **A screen can be rebuilt while it's being torn down.** Logging out from
  Settings ran its `.task` once more, logged out (found with a print). A
  network `.task` should check that someone is logged in.

## Testing (Swift Testing)
- `@Test`, `#expect`, `#require`, `@Suite(.serialized)`; protocol fakes + in-memory store + `FixedClock`.
- Deterministic suite of 174 tests (about a second); see [`TESTING.md`](TESTING.md) for conventions and gotchas.

## Design system
- Token-based `Theme`; reusable, domain-aware components (`EventCard`, `FeaturedEventCard`, `TicketCard`, `ScheduleSessionCard`, `FilterSheet`, `Badge`, `ReminderToggle`, …); light/dark support and an `AsyncImage` wrapper with a branded placeholder.

## Tooling
- Xcode **file-system-synchronized groups** (on-disk folders == project structure).
- Manual **unit-test target + shared scheme** wiring in `project.pbxproj`.
- **Info.plist merging** (partial `INFOPLIST_FILE` + generated keys), kept outside the synchronized group.
- GitHub Actions **iOS CI** (build-for-testing + test-without-building) and a non-blocking SwiftLint job.
