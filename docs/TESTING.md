# Testing

Evently uses **Swift Testing** (`@Test`, `#expect`, `#require`) with protocol-based fakes and an in-memory `ModelContainer`. The suite has **174 tests across 26 suites** (Phase 9B) and runs in about a second.

## Running the tests

In Xcode: ⌘U. From the command line:

```bash
xcodebuild -project Evently.xcodeproj -scheme Evently \
  -destination 'platform=iOS Simulator,name=iPhone 16' test
```

## What's covered

| Area | Suites |
|---|---|
| Persistence stores | `EventStore`, `TicketStore`, `RecentSearchStore`, `ScheduleStore` |
| Mapping & API (9A) | `Mappers`, `API contract` (recorded responses), `Evently API client` (requests, errors, 429, single-flight refresh), `Server-backed data` (cache rules, idempotent booking, login/logout) |
| Live, settings, paging (9B) | `Live seats (Server-Sent Events)` (parser, reconnects, cache writes, screens), `Account settings and time zone` (exact PATCH bodies, logout clearing, time-zone sync), `Load more and notifications` |
| Repositories | `Repositories`, `ReminderRepository` |
| Filtering | `EventFilters` |
| View models | `DiscoverViewModel`, `EventDetailViewModel`, `SearchViewModel`, `SavedViewModel`, `RSVPViewModel`, `TicketsViewModel`, `ScheduleViewModel`, `ProfileViewModel`, `OrganizerViewModel`, `SettingsViewModel` |
| Settings & background | `SettingsStore`, `Background sync` |

Coverage includes RSVP validation, save/unsave, ticket generation and upcoming/past splitting, event filtering and search, reminder scheduling (via a fake scheduler + fixed clock), settings/profile updates, and SwiftData round-trips (insert/read, save/unsave, cancel RSVP, recent searches, schedule bookmarks).

## Conventions & gotchas

- **`TestSupport`** provides isolated fixtures: a fresh in-memory `ModelContext` per call, a fully-wired `AppEnvironment` (with fake scheduler/coordinator and an ephemeral `UserDefaults` suite), a `FixedClock`, and sample builders.
- **Retain your container.** A `ModelContext` does **not** strongly retain its `ModelContainer`; `TestSupport` keeps containers alive for the process, otherwise SwiftData traps when the context is used after the container deallocates.
- **Suites are `.serialized`.** SwiftData and parallel test execution interleave contexts badly; serialization keeps the suite deterministic.
- **The host app skips real work under tests.** `AppEnvironment.isRunningTests` (via `XCTestConfigurationFilePath`) makes the host app render nothing and use an in-memory store, so it never races the tests' SwiftData work.
- **`#expect` and rethrowing higher-order functions.** Compute the boolean *before* the macro (e.g. `let all = xs.allSatisfy { … }; #expect(all)`); `allSatisfy`/`sorted` inside `#expect` trip the rethrows/`try` checker.
- **Compare JSON as values, not text (9B).** `JSONEncoder` writes `/` as `\/` (`"Europe\/Berlin"`); decode the body before comparing when it may contain a slash.
- **Timezone-independent assertions.** Schedule day-grouping depends on the machine's timezone, so tests assert the day *partition sums to the total* rather than a fixed day count.

## Fakes

- **Phase 9A:** `StubServer` (`EventlyTests/Support/StubServer.swift`) — a fake Evently API over `URLProtocol`, one per test (its id travels in a header, so tests run in parallel). `RecordedEvently.server()` answers every endpoint with JSON recorded from the real API (`EventlyTests/Fixtures`, 2026-11-26); a test overrides one route for errors, delays or offline. `TestSupport.makeEnvironment(server:)` wires the whole app against it.
- **Phase 9B:**
  - `RecordedEvently.pagedServer()` answers `/events` in pages of 5 with a real cursor.
  - `.stream(_)` serves an SSE response (e.g. `Fixture.liveStream`, recorded from the real stream). The fake delivers it and ENDS it, which the app treats as a dropped connection, so reconnects are testable.
  - `makeEnvironment` makes reconnects instant (`liveRetryDelay`) and fixes the phone's time zone (`phoneTimeZone`).
  - `waitUntil { … }` (`Support/Waiting.swift`) waits for work that runs on its own, like `watchLive()`.
- (Before 9A: `FakeEventService` / `FakeOrganizerService` / `FakeScheduleService`, now removed.)
- `FakeNotificationScheduler` — records scheduled reminders, confirmations, and daily-summary state.
- `FakeBackgroundTaskCoordinator` — records registration and scheduling calls.

Because every dependency is a protocol, tests assemble exactly the collaborators they need and assert against recorded interactions or the in-memory store.
