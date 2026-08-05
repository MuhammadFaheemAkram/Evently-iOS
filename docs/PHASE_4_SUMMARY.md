# Phase 4 — Search + Saved

## Phase Goal

With Discover and Detail in place, Phase 4 adds the two screens that make a catalog app genuinely useful: **Search** (find anything, fast) and **Saved** (keep what matters, offline). The goal is a debounced, filterable search with persisted recent terms, and a fully-offline saved list — both reusing the design system and repositories already built, and both driven by tested `@Observable` view models.

## What Was Implemented

- **Filter model** — `EventFilters` (`Sendable`, `Equatable`) with a pure `matches(_:now:)` predicate, plus `DateRangeFilter` and `RsvpStatusFilter` enums and `isActive` / `activeCount` helpers.
- **Search use cases** — `SearchEventsUseCase`, `ObserveRecentSearchesUseCase`, `AddRecentSearchUseCase`, `ClearRecentSearchesUseCase`. Saved use case — `ObserveSavedEventsUseCase`.
- **Search** — `SearchViewModel` + `SearchState` with **debounced** querying, a **filter sheet**, **recent searches** (persisted, tappable, clearable), save/unsave on results, and loading/empty/error/recents states; a real `SearchView`.
- **Saved** — `SavedViewModel` + `SavedState`: an offline list read from SwiftData with remove (heart tap + context menu) and open-detail; a real `SavedView`.
- **Design system** — `FilterSheet` (category, date range, price, location, RSVP status) with draft-then-apply semantics and a `.medium`/`.large` detent.
- **Tests** — `EventFiltersTests`, `SearchViewModelTests`, `SavedViewModelTests` (including a search→saved cross-screen flow), bringing the suite to **58 tests**.

## iOS / Swift Concepts Demonstrated

- **Debouncing with structured concurrency** — a cancellable `Task` + `Task.sleep`, with the interval injected so tests run with zero delay. (Chosen over Combine for cleaner Swift 6 strict-concurrency integration; the core `performSearch` is tested directly, independent of the debounce.)
- **A pure, testable filter predicate** kept in the domain layer and applied to results client-side.
- **`Picker` with optional tags** (`.tag(Optional<T>.none)`) to represent "Any" in the filter sheet.
- **Sheet with `presentationDetents`** and a draft-then-commit editing pattern.
- **Bridging a two-way `Binding`** into a `SearchField` whose setter routes through the view model's debounce.
- **Cross-screen consistency via a single source of truth** — saving in Search shows up in Saved because both read the same SwiftData store.

## Data Flow

```
SearchView (keystroke)
  → SearchViewModel.queryChanged → debounce (cancellable Task)
     → SearchEventsUseCase → SearchRepository → FakeEventService → SwiftData (persist)
     → results filtered by EventFilters.matches(now:) → SearchState → view

SavedView (.task)
  → SavedViewModel → ObserveSavedEventsUseCase → SavedEventRepository → SwiftData (read)
  remove → UnsaveEventUseCase → SwiftData → reload
```

## Important Files Added

| File | Purpose |
|---|---|
| `Domain/Model/EventFilters.swift` | Filter model + pure matching predicate. |
| `Domain/UseCase/SearchUseCases.swift` | Search + recent-search use cases. |
| `Domain/UseCase/SavedUseCases.swift` | Saved-events use case. |
| `Feature/Search/SearchViewModel.swift` | Search state + debounced logic. |
| `Feature/Search/SearchView.swift` | Real Search screen. |
| `Feature/Saved/SavedViewModel.swift` | Saved state + logic. |
| `Feature/Saved/SavedView.swift` | Real Saved screen. |
| `Core/DesignSystem/FilterSheet.swift` | Filter sheet component. |
| `EventlyTests/EventFiltersTests.swift`, `SearchViewModelTests.swift`, `SavedViewModelTests.swift` | Tests. |

## Important Types Added

- **`EventFilters`** (domain) — value type encoding the filter state with a pure predicate; trivially unit-testable and reusable.
- **`SearchViewModel` / `SavedViewModel`** (`@Observable`, feature) — own their screen state and translate intents into use-case calls; the debounce lives in the view model, not the view.
- **`FilterSheet`** (design system) — self-contained editor that commits only on Apply.

## Folder Structure Changes

No new folders — Search/Saved features gained view models, the domain gained `EventFilters`, and the design system gained `FilterSheet`.

## Interview Notes

- **Q: How did you debounce search, and why that way?**
  Each keystroke cancels the previous pending `Task` and starts a new one that sleeps for the debounce interval before searching; cancellation makes only the last keystroke fire. It integrates cleanly with an `@Observable @MainActor` view model under Swift 6 and is testable by injecting a zero interval — versus Combine, which would need a scheduler and bridging back to the main actor.
- **Q: Where does filtering happen — server or client?**
  The (fake) API returns keyword matches; filters are applied client-side via `EventFilters.matches`. Keeping the predicate pure and in the domain makes it exhaustively testable and independent of the data source.
- **Q: How do recent searches persist?**
  They're stored in SwiftData (`RecentSearchEntity`, unique by term) via the `SearchRepository`, so they survive relaunches; re-searching a term bumps its timestamp instead of duplicating it.
- **Q: Why does a save in Search immediately appear in Saved?**
  Both screens read the same SwiftData store through repositories — the single source of truth — so a mutation on one screen is visible on the other with no cross-view messaging.
- **Q: How do you show "Any" in a `Picker` bound to an optional?**
  Tag the "Any" row with `Optional<T>.none` and each real row with `Optional(value)`, so the picker's selection binding is `T?`.

## Learning Checklist

- ✅ Debounce input with cancellable structured concurrency
- ✅ Model filters as a pure, testable value type
- ✅ Build a filter sheet with draft-then-apply and detents
- ✅ Persist and reuse recent searches
- ✅ Implement a fully-offline list with remove
- ✅ Verify a cross-screen flow through the shared store
- □ RSVP + ticketing (Phase 5)

## Future Improvements

- Highlight the matched substring in results.
- Persist the last-used filters across launches.
- Add swipe-to-delete affordances on Saved rows in addition to the heart/context menu.
- Show an inline "active filters" summary row above the results.
