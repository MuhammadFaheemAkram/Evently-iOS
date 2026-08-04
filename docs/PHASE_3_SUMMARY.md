# Phase 3 — Discover + Event Detail

## Phase Goal

Phases 1–2 built the shell and the data layer; Phase 3 is where the app becomes **usable**. The goal is two real, polished screens — Discover and Event Detail — driven by `@Observable` view models that consume the Phase 2 repositories through use cases, with every async surface modelling loading / success / empty / error and working offline-first.

This is the first phase where the full vertical slice runs end to end: a SwiftUI view renders state from a view model, the view model calls use cases, use cases call repositories, repositories read the SwiftData store and refresh it from the fake API — and the result comes back up to the view.

## What Was Implemented

- **Use cases** (`Domain/UseCase`) — `RefreshEventsUseCase`, `ObserveFeaturedEventsUseCase`, `ObserveUpcomingEventsUseCase`, `GetEventDetailUseCase`, `RefreshEventDetailUseCase`, `SaveEventUseCase`, `UnsaveEventUseCase`, `GetOrganizerUseCase`, `ObserveEventScheduleUseCase`, `RefreshEventScheduleUseCase`.
- **Discover** — `DiscoverViewModel` + `DiscoverState`; a real `DiscoverView` with a search entry, a paged **featured carousel**, a horizontal **category filter**, an **upcoming list**, **pull-to-refresh**, **save/unsave**, an RSVP quick action (context menu), and loading/empty/error states.
- **Event Detail** — `EventDetailViewModel` + `EventDetailState`; a real `EventDetailView` with banner, category/price/online badges, key facts, an **organizer preview**, description, a **reminder toggle**, an **agenda preview**, save/unsave, and an **RSVP** call-to-action.
- **Design system** — `EventCard`, `FeaturedEventCard`, `OrganizerRow`, `SessionRow`, `Badge` + `SaveButton`, `ReminderToggle`, `EventImage` (an `AsyncImage` wrapper with a category-tinted placeholder), and an `EventCategory` → `Color` mapping.
- **Navigation** — Discover pushes `.eventDetail`; detail pushes `.rsvp` / `.schedule` / `.organizer`; the search entry switches tabs via the `Router`.
- **Tests** — `DiscoverViewModelTests` (success, refresh error, category filter, save) and `EventDetailViewModelTests` (load, unknown event, save persistence, reminder), bringing the suite to **42 tests**.

## iOS / Swift Concepts Demonstrated

- **`@Observable` view models** exposing read-only state (`private(set) var state`), with SwiftUI tracking only the properties a view reads.
- **Lazily building a view model from `@Environment`** inside `.task`, since the composition root isn't available at `init`.
- **`@ViewBuilder` composition** and small private subviews to keep `body` readable.
- **`TabView` `.page` style** for the featured carousel; horizontal `ScrollView` chips for filtering.
- **`.refreshable`** for pull-to-refresh; **`.safeAreaInset(edge:)`** for a pinned CTA; **`.contextMenu`** for quick actions.
- **`AsyncImage`** with a graceful placeholder and no third-party library.
- **Manual `Binding`** bridging a `private(set)` state property to a `Toggle`.
- **Offline-first UI** — read cached, refresh, re-read; mutations re-read from the store.

## Data Flow

```
DiscoverView (.task → onAppear)
  → DiscoverViewModel
     → ObserveFeatured/UpcomingEventsUseCase → EventRepository → SwiftData (read cached)
     → RefreshEventsUseCase → EventRepository → FakeEventService → SwiftData (refresh)
     → re-read → DiscoverState → view renders
  save/unsave → Save/UnsaveEventUseCase → SavedEventRepository → SwiftData → re-read
```

Event Detail follows the same shape, additionally fetching the organizer (`GetOrganizerUseCase`) and an agenda preview (`Refresh`/`ObserveEventScheduleUseCase`).

## Important Files Added

| File | Purpose |
|---|---|
| `Domain/UseCase/EventUseCases.swift` | Event refresh/read/save use cases. |
| `Domain/UseCase/EventDetailSupportUseCases.swift` | Organizer + schedule use cases for detail. |
| `Feature/Discover/DiscoverViewModel.swift` | Discover state + logic. |
| `Feature/Discover/DiscoverView.swift` | Real Discover screen. |
| `Feature/EventDetail/EventDetailViewModel.swift` | Detail state + logic. |
| `Feature/EventDetail/EventDetailView.swift` | Real Event Detail screen. |
| `Core/DesignSystem/EventCard.swift`, `FeaturedEventCard.swift` | Event cards. |
| `Core/DesignSystem/OrganizerRow.swift`, `SessionRow.swift` | Detail preview rows. |
| `Core/DesignSystem/Badge.swift`, `ReminderToggle.swift`, `EventImage.swift` | Supporting components. |
| `Core/DesignSystem/EventCategory+Theme.swift` | Category colour mapping. |
| `Core/Common/PreviewSamples.swift` | DEBUG-only sample data for previews. |
| `EventlyTests/DiscoverViewModelTests.swift`, `EventDetailViewModelTests.swift` | View-model tests. |

## Important Types Added

- **`DiscoverViewModel` / `EventDetailViewModel`** (`@Observable`, feature) — own their screen's state and translate user intents into use-case calls.
- **`DiscoverState` / `EventDetailState`** (feature) — explicit, `Equatable` UI state including loading/error.
- **Use-case structs** (domain) — one named, testable operation each; keep view models declarative.
- **`EventCard` / `FeaturedEventCard` / `EventImage` / …** (design system) — reusable, domain-aware presentation with no business logic.

## Folder Structure Changes

New folder `Domain/UseCase`. `Feature/Discover` and `Feature/EventDetail` gained view models alongside their (now real) views.

## Interview Notes

- **Q: How do you give an `@Observable` view model its dependencies when they live in `@Environment`?**
  The environment isn't available at `View.init`, so build the view model lazily in `.task` (storing it in `@State`), reading dependencies from `@Environment` at that point. The view model itself takes protocol-typed repositories via its initializer.
- **Q: What makes Discover work offline?**
  The view model reads cached events from SwiftData first and only then refreshes from the API. If the refresh fails, cached data still shows and the error is surfaced for retry rather than blocking the screen.
- **Q: Why use cases instead of calling repositories from the view model?**
  Each use case is a single, named, testable unit of business intent. It keeps view models thin and makes the app's operations self-documenting and easy to reuse across screens.
- **Q: How do you model async UI state?**
  With an explicit `Equatable` state struct that carries `isLoading`, `isRefreshing`, the data, an optional `errorMessage`, and derived helpers like `isEmpty` — so the view is a pure function of state.
- **Q: How is the featured card tappable while its heart button isn't?**
  The card opens via `.onTapGesture`, and the heart is a separate `Button`; the button consumes its own taps, so tapping the heart never triggers navigation.

## Learning Checklist

- ✅ Build `@Observable` view models with explicit, `Equatable` state
- ✅ Consume repositories through named use cases
- ✅ Wire view models to `@Environment` dependencies lazily via `.task`
- ✅ Implement offline-first read → refresh → re-read
- ✅ Build a featured carousel, category filter, and pull-to-refresh
- ✅ Compose reusable, domain-aware design-system cards
- ✅ Test view models against the in-memory store and fakes
- □ Debounced search + filters (Phase 4)
- □ Reactive SwiftData observation so the UI updates without re-reading (future)

## Future Improvements

- Replace read → refresh → re-read with reactive SwiftData observation so saves elsewhere update Discover automatically.
- Add skeleton/redacted placeholders while the first refresh runs.
- Cache remote images to disk for true offline imagery.
- Share a single event-list row builder across Discover, Saved, and Search (Phase 4).
