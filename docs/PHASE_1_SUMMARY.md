# Phase 1 — Foundation

## Phase Goal

Phase 1 builds the **skeleton** every later feature hangs on. Before writing any real screens, a production-quality app needs a predictable place for dependencies to live, a type-safe way to navigate, a consistent visual language, and a build configured for the language and platform the project targets.

The problem it solves: without this scaffolding, features accumulate ad-hoc singletons, stringly-typed navigation, and copy-pasted styling that becomes impossible to test or refactor. By establishing the **composition root**, the **navigation graph**, and the **design system** up front, every subsequent phase plugs into stable seams.

In iOS architecture terms, this phase stands up the outermost layers — the app entry point, the DI container, and the navigation shell — leaving the domain, data, and feature layers to be filled in later.

## What Was Implemented

- **Project configuration**: Swift 6 language mode (`SWIFT_VERSION = 6.0`), iOS 17.0 deployment target, strict concurrency with default `MainActor` isolation.
- **Composition root** (`AppEnvironment`): a single `@Observable` object that assembles dependencies and is injected via the SwiftUI environment. Ships `.live()` and `.preview()` factories.
- **Navigation system**:
  - `AppTab` — the five primary tabs as an enum (title, SF Symbol, root view).
  - `Route` — a `Hashable` enum of pushed destinations.
  - `Router` — an `@Observable` object owning the selected tab and one `NavigationPath` per tab, exposing `push`/`pop`/`popToRoot` intents.
  - `RouteDestinationView` — resolves a `Route` into a screen in one exhaustive `switch`.
- **App shell**: `EventlyApp` (entry point) and `RootView` (a `TabView` where each tab is its own `NavigationStack`).
- **Design system**: `Theme` design tokens plus reusable components — `EButton`, `SearchField`, `CategoryChip`, `LoadingView`, `ErrorView`, `EmptyStateView`, and a temporary `PlaceholderScreen`.
- **Common utilities**: `Clock` (with `SystemClock`/`FixedClock`), `AppError`, and `RelativeTime` formatting helpers.
- **Feature placeholders**: all ten screens (5 tab roots + 5 pushed destinations) as navigable placeholders.
- **Repo files**: `README.md`, `LICENSE` (MIT), `.gitignore`, and this summary.

## iOS / Swift Concepts Demonstrated

- **`@Observable` (Observation framework)** — `AppEnvironment` and `Router` are observable reference types exposing state without `ObservableObject`/`@Published`.
- **`@Environment` dependency injection** — the composition root is passed down the view tree instead of using globals.
- **`@Bindable`** — used in `RootView`/`TabRootView` to derive two-way bindings (`selectedTab`, per-tab paths) from an `@Observable` object.
- **Type-safe navigation** — `NavigationStack(path:)` driven by a `Hashable` `Route` enum and `navigationDestination(for:)`.
- **Swift 6 concurrency** — `@MainActor` isolation on UI types, `Sendable` value types, and `nonisolated` value types (`SystemClock`) that must cross actor boundaries.
- **Protocol-oriented seams** — `Clock` abstracts "now" for deterministic testing.
- **`@ViewBuilder` / generics** — `PlaceholderScreen` takes a trailing view-builder for its actions.

## Data Flow (this phase)

Phase 1 has no data layer yet; the "flow" is navigation and dependency resolution:

```
EventlyApp
  └─ creates AppEnvironment (composition root)
       └─ injected into the environment
            └─ RootView reads AppEnvironment
                 └─ TabView(selection: router.selectedTab)
                      └─ per-tab NavigationStack(path: router.path(for: tab))
                           └─ feature view triggers router.push(Route)
                                └─ RouteDestinationView resolves Route → screen
```

## Important Files Added

| File | Purpose |
|---|---|
| `App/EventlyApp.swift` | App entry point; constructs and injects `AppEnvironment`. |
| `App/RootView.swift` | Tab shell; each tab is its own `NavigationStack`. |
| `DI/AppEnvironment.swift` | Composition root holding shared dependencies. |
| `Core/Navigation/AppTab.swift` | The five primary tabs and their root views. |
| `Core/Navigation/Route.swift` | Type-safe pushed destinations. |
| `Core/Navigation/Router.swift` | Navigation state and intents (selected tab, per-tab paths). |
| `Core/Navigation/RouteDestinationView.swift` | Resolves a `Route` into a screen. |
| `Core/Common/Clock.swift` | `Clock` protocol with system/fixed implementations. |
| `Core/Common/AppError.swift` | Presentable, `Equatable` error type. |
| `Core/Common/RelativeTime.swift` | Date formatting helpers. |
| `Core/DesignSystem/Theme.swift` | Colour/spacing/radius/shadow tokens. |
| `Core/DesignSystem/EButton.swift` | Primary/secondary/destructive button with loading state. |
| `Core/DesignSystem/SearchField.swift` | Reusable search field. |
| `Core/DesignSystem/CategoryChip.swift` | Selectable pill for categories/filters. |
| `Core/DesignSystem/StateViews.swift` | `LoadingView`, `ErrorView`, `EmptyStateView`. |
| `Core/DesignSystem/PlaceholderScreen.swift` | Temporary scaffold for unbuilt screens. |
| `Feature/**/…View.swift` | Ten placeholder screens (tab roots + pushed destinations). |

## Important Types Added

- **`AppEnvironment`** (`@Observable` class, DI layer) — the one place that knows how to assemble the app; keeps features decoupled and testable.
- **`Router`** (`@Observable` class, navigation layer) — centralizes navigation so screens stay stateless and navigation is unit-testable.
- **`AppTab` / `Route`** (enums, navigation layer) — make the navigation graph exhaustive and refactor-safe.
- **`Clock` / `SystemClock` / `FixedClock`** (protocol + structs, common layer) — inject time so date logic can be tested deterministically.
- **`AppError`** (enum, common layer) — a single presentable error surfaced by feature error states.
- **`Theme`** (namespacing enum, design system) — design tokens read by every component.

## Folder Structure Changes

New folders introduced: `App/`, `Core/Common/`, `Core/DesignSystem/`, `Core/Navigation/`, `DI/`, and the ten `Feature/*` folders. The template's `ContentView.swift` was removed.

## Interview Notes

- **Q: Why inject an `AppEnvironment` instead of using singletons?**
  A single composition root makes dependencies explicit and swappable (fakes in tests, real services in production), avoids hidden global state, and gives one obvious place to wire the app together.
- **Q: How does `@Observable` differ from `ObservableObject`?**
  `@Observable` (Observation framework) tracks property access automatically, so views only re-render when the specific properties they read change — no `@Published` and finer-grained invalidation than the older `ObservableObject`/`@Published` model.
- **Q: Why a `Route` enum for navigation?**
  It makes destinations type-checked and exhaustive: `navigationDestination(for:)` handles each case, adding a screen is a compile-time change, and navigation can be driven/tested programmatically.
- **Q: Why one `NavigationPath` per tab?**
  Each tab should keep its own back stack; a shared path would leak navigation between tabs. Storing paths per tab in the `Router` preserves independent stacks.
- **Q: What does Swift 6 language mode change here?**
  It enforces data-race safety at compile time. UI types are `@MainActor`-isolated, shared value types are `Sendable`, and types that must cross actors (like `SystemClock`) are marked `nonisolated`.

## Learning Checklist

- ✅ Configure a project for Swift 6 language mode and an iOS 17 target
- ✅ Build a composition root and inject it via `@Environment`
- ✅ Model navigation with a type-safe `Route` enum + `Router`
- ✅ Give each tab an independent `NavigationStack`
- ✅ Create a token-based design system and reusable components
- ✅ Use `@Observable`, `@Bindable`, `@MainActor`, `Sendable`, `nonisolated`
- □ Persist data with SwiftData (Phase 2)
- □ Back features with fake services + repositories (Phase 2)
- □ Write Swift Testing suites against fakes (Phase 2+)

## Future Improvements

- Add deep-linking that maps URLs to `Route` values through the `Router`.
- Introduce a design-token preview catalog (a gallery screen) for the design system.
- Replace `PlaceholderScreen` usages as each feature is implemented.
- Later phases build directly on these seams: Phase 2 adds services/repositories to `AppEnvironment`, and feature phases add `@Observable` view models that consume use cases and drive the existing navigation.
