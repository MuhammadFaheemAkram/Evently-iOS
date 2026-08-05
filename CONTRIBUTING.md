# Contributing to Evently

Thanks for your interest in improving Evently! This is an open-source, portfolio-quality reference app, so contributions that keep it clean, well-tested, and easy to learn from are especially welcome.

## Getting started

1. Fork and clone the repo.
2. Open `Evently.xcodeproj` in Xcode 16 or newer.
3. Select the **Evently** scheme and an iOS 17+ simulator.
4. Build and run (⌘R), and run the tests (⌘U).

No accounts, API keys, or network access are required — all data is local (see [`docs/DATA_MODEL.md`](docs/DATA_MODEL.md)).

## Project conventions

- **Swift 6** language mode, **iOS 17+**, SwiftUI, `@Observable`, async/await, SwiftData.
- **Architecture:** layered and unidirectional — see [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md). Put new types in the right layer:
  - `Domain/` — models, repository protocols, use cases (no platform imports).
  - `Data/` — repository implementations, mappers, seeding.
  - `Core/` — networking (fakes), persistence (SwiftData), storage, notifications, background, navigation, design system.
  - `Feature/` — screens: `@Observable` view models + SwiftUI views.
- **Isolation rules:** never touch `UserDefaults`, `UNUserNotificationCenter`, or `BGTaskScheduler` outside `SettingsStore`, `NotificationScheduler`, or `BackgroundTaskCoordinator` respectively.
- **State:** view models expose read-only `state`; views render state and send intents.
- **Every async surface** models loading / success / empty / error explicitly.

## Testing

- Use **Swift Testing** (`@Test`, `#expect`, `#require`) with protocol fakes and an in-memory `ModelContainer` (see [`docs/TESTING.md`](docs/TESTING.md)).
- Add or update tests for any behavior change. Keep suites `.serialized` (SwiftData + parallel execution don't mix well).
- Run the full suite before opening a PR:

  ```bash
  xcodebuild -project Evently.xcodeproj -scheme Evently \
    -destination 'platform=iOS Simulator,name=iPhone 16' test
  ```

## Commits

Use [Conventional Commits](https://www.conventionalcommits.org/): `<type>(<scope>): <message>`, e.g. `feat(search): add city filter` or `fix(tickets): correct past/upcoming split`.

## Pull requests

- Keep PRs focused and small where possible.
- Fill in the PR template, including testing notes and before/after screenshots for UI changes.
- Ensure CI (build + test) passes.

## Code of Conduct

By participating, you agree to abide by our [Code of Conduct](CODE_OF_CONDUCT.md).
