# Interview Notes

Q&A tailored to Evently — the kind of questions this codebase lets you answer
concretely, with examples from the app.

## Architecture

**Q: Walk me through the architecture.**
Layered and unidirectional: SwiftUI views → `@Observable` view models → use cases → repositories (domain protocols) → SwiftData + fake API. Dependencies point downward; the domain layer imports only `Foundation`. `AppEnvironment` is the single composition root. See [`ARCHITECTURE.md`](ARCHITECTURE.md).

**Q: Why four model types (DTO/entity/domain/UI)?**
Each answers to a different owner — the API, the database, business logic, and occasionally the screen. Separating them means a change in one (a renamed JSON field, a new column) doesn't ripple into the others; mappers absorb the difference.

**Q: What makes it "offline-first"?**
The UI reads from SwiftData; the network's only job is to refresh the store. Reads and refreshes meet at the store, so cached data renders even when a refresh fails or there's no connection.

**Q: How do use cases earn their place over calling repositories directly?**
They give each business action a single, named, testable entry point (`RsvpEventUseCase`, `ScheduleEventReminderUseCase`), which keeps view models thin and the app's operations self-documenting.

## SwiftUI & Observation

**Q: `@Observable` vs `ObservableObject`?**
`@Observable` tracks per-property access, so a view re-renders only when the specific properties it reads change — finer-grained than `@Published`, and no `Combine` boilerplate.

**Q: How do you inject dependencies into a view model when they live in `@Environment`?**
The environment isn't available at `View.init`, so build the view model lazily in `.task` (stored in `@State`), passing protocol-typed repositories from `@Environment`.

**Q: How do you model async UI state?**
An explicit `Equatable` state struct with `isLoading`/`isRefreshing`, the data, an optional `errorMessage`, and derived helpers like `isEmpty` — the view is a pure function of state.

**Q: How do you fire a navigation side effect exactly once?**
Put a nullable value in state (`bookedTicket`); the view reacts with `.onChange`, navigates, then calls an `acknowledge` method that nils it, so re-renders don't re-trigger it.

## Concurrency (Swift 6)

**Q: How did you debounce search under strict concurrency?**
A cancellable `Task` + `Task.sleep`; each keystroke cancels the previous one. The interval is injected so tests run at zero delay, and the core `performSearch` is tested independently of the debounce. Chosen over Combine for cleaner Swift 6 integration.

**Q: `BGTask` isn't `Sendable` — how did you satisfy the compiler?**
The system runs a task's handler and its expiration callback in one coordinated context, so the runner captures the task with a documented `nonisolated(unsafe)`.

**Q: You couldn't capture `self` when building the background coordinator — why?**
Capturing `self` in a closure requires every stored property initialized, but the coordinator *is* one. The fix threads the concrete (`@MainActor`, therefore `Sendable`) repositories into the work closures and shares logic via static helpers.

## SwiftData

**Q: How does SwiftData relate to Core Data?**
It's built on Core Data: `@Model` ↔ an entity, `ModelContainer` ↔ `NSPersistentContainer`, `ModelContext` ↔ `NSManagedObjectContext`, `@Query`/`FetchDescriptor` ↔ `NSFetchRequest`. It adds a Swift-native, `Sendable`-friendly, declarative API.

**Q: A SwiftData bug the tests caught?**
Two, actually: a `ModelContext` doesn't strongly retain its `ModelContainer` (the container deallocated mid-test and SwiftData trapped — the fix retains it), and a bulk `delete(model:)` on the related event/organizer entities threw (the fix deletes those per-instance).

**Q: How are per-user flags preserved across a network refresh?**
Mappers copy only API-owned fields onto the existing entity and leave `isSaved`/`isRsvped`/`isBookmarked` untouched, so refreshing never wipes a user's saves or RSVPs.

## Platform

**Q: How do you unit-test notification scheduling without a device?**
Put `UserNotifications` behind a `NotificationScheduler` protocol and keep the *policy* (whether/when to schedule) in `ReminderRepository`. Tests inject a fake scheduler and a fixed clock and assert exactly which reminders were scheduled, skipped, or cancelled.

**Q: Where must `BGTaskScheduler` handlers be registered in a SwiftUI app?**
Before launch completes — `App.init()`. Scheduling (submitting requests) happens later, when `scenePhase` becomes `.background`.

**Q: How is app-wide dark mode implemented?**
A single shared `@Observable` `SettingsStore` holds the theme; `RootView` reads it and applies `preferredColorScheme`. Because Settings and `RootView` read the same observable, a change updates the whole app instantly.

## Testing

**Q: Why are the test suites `.serialized`?**
SwiftData and parallel in-process test execution interleave `ModelContext`s badly, causing intermittent traps. Serialization makes the suite deterministic.

**Q: A subtle assertion pitfall you hit?**
`allSatisfy`/`sorted` inside `#expect` trip the rethrows/`try` checker, so compute the boolean before the macro. And schedule day-grouping is timezone-dependent, so tests assert the day partition *sums to the total* rather than a fixed count.
