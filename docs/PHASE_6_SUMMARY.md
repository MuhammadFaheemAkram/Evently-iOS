# Phase 6 — Organizer + Profile + Settings

## Phase Goal

Phase 6 rounds out the app's surface with the "account & context" screens: the **Organizer** profile (who runs an event), the user's **Profile** (identity + activity), and **Settings** (appearance, notifications, preferences, and demo-data maintenance). The goal is to introduce a persisted, app-wide settings layer — including a live appearance switch — while reusing the established view-model + repository + use-case pattern.

## What Was Implemented

- **Settings model & store** — `AppSettings`, `AppTheme`, `ReminderLeadTime`, and an observable, `UserDefaults`-backed `SettingsStore` (writes behind explicit setters).
- **Settings plumbing** — `SettingsRepository` + `DemoDataRepository` protocols with live implementations; a `MaintenanceStore` for clear-cache / reset; use cases (`ObserveSettings`, `UpdateTheme`, `UpdateNotificationSetting`, `UpdateReminderLead`, `UpdatePreferredCity`, `ClearCache`, `ResetDemoData`).
- **Settings screen** — `SettingsViewModel` + `SettingsView`: appearance picker (applied app-wide), notifications toggle + reminder-lead picker, preferred city, clear cache + reset demo data (with confirmations), and About.
- **Profile** — `ProfileViewModel` + `ProfileState` + `ProfileView`: avatar, name/email, RSVP and saved counts, an edit sheet, and a Settings entry point.
- **Organizer** — `OrganizerViewModel` + `OrganizerState` + `OrganizerView`: logo, bio, total-events badge, and the organizer's events (with save).
- **App-wide appearance** — `RootView` reads the shared `SettingsStore` and applies `preferredColorScheme`; the theme change is observed instantly.
- **Consistency fix** — `DiscoverViewModel.onAppear` now re-reads the store on every appearance, so a demo-data reset (or a save elsewhere) is reflected.
- **Tests** — `SettingsStoreTests`, `SettingsViewModelTests`, `ProfileViewModelTests`, `OrganizerViewModelTests`, bringing the suite to **81 tests**.

## iOS / Swift Concepts Demonstrated

- **`@AppStorage`-style persistence behind a store** — an `@Observable` `SettingsStore` over `UserDefaults`, so views observe typed settings instead of reading defaults directly.
- **App-wide reactive appearance** — a single shared store drives `preferredColorScheme`; changing it in Settings updates the whole app because `RootView` reads the same observable.
- **`Form` + `confirmationDialog` + `.alert`** for a native settings experience with destructive-action confirmations.
- **An edit sheet** with local draft state committed on Save.
- **SwiftData maintenance** — bulk `delete(model:)` for simple entities, and per-instance deletion for related ones (events/organizers) where a bulk delete of a relationship fails.

## Data Flow

```
SettingsView → SettingsViewModel → Update…UseCase → SettingsRepository → SettingsStore (UserDefaults)
                                                          ↑ shared
RootView reads SettingsStore.theme → .preferredColorScheme (app-wide)

Settings "Reset demo data" → ResetDemoDataUseCase → DemoDataRepository
   → MaintenanceStore.deleteAll → DemoDataSeeder.seedIfNeeded → SwiftData

ProfileView → ProfileViewModel → ObserveProfile / ObserveTickets / ObserveSaved → SwiftData
OrganizerView → OrganizerViewModel → GetOrganizer + ObserveOrganizerEvents → SwiftData
```

## Important Files Added

| File | Purpose |
|---|---|
| `Domain/Model/AppSettings.swift` | Settings value types + enums. |
| `Core/Storage/SettingsStore.swift` | Observable `UserDefaults`-backed store. |
| `Core/DesignSystem/AppTheme+ColorScheme.swift` | Theme → `ColorScheme` mapping. |
| `Core/Persistence/Store/MaintenanceStore.swift` | Clear-cache / delete-all operations. |
| `Domain/Repository/SettingsRepositories.swift` | Settings + demo-data protocols. |
| `Data/Repository/SettingsRepositoryLive.swift`, `DemoDataRepositoryLive.swift` | Implementations. |
| `Domain/UseCase/SettingsUseCases.swift`, `ProfileUseCases.swift`, `OrganizerUseCases.swift` | Use cases. |
| `Feature/Settings/SettingsViewModel.swift`, `SettingsView.swift` | Settings screen. |
| `Feature/Profile/ProfileViewModel.swift`, `ProfileView.swift` | Profile screen + edit sheet. |
| `Feature/Organizer/OrganizerViewModel.swift`, `OrganizerView.swift` | Organizer screen. |
| `EventlyTests/SettingsStoreTests.swift`, `SettingsViewModelTests.swift`, `ProfileViewModelTests.swift`, `OrganizerViewModelTests.swift` | Tests. |

## Important Types Added

- **`SettingsStore`** (`@Observable`, storage) — the single source of truth for preferences; shared so the whole app reacts to changes.
- **`SettingsViewModel` / `ProfileViewModel` / `OrganizerViewModel`** (feature) — own their screens; the settings one also performs maintenance.
- **`MaintenanceStore`** (persistence) — encapsulates the tricky bulk-delete semantics for a demo reset.

## Interview Notes

- **Q: How do you make a settings change (like dark mode) affect the whole app immediately?**
  Keep settings in one shared `@Observable` store injected via the environment. `RootView` reads `store.theme` and applies `preferredColorScheme`; because both the Settings screen and `RootView` read the same observable, a write updates everywhere with no manual notification.
- **Q: Why wrap `UserDefaults` in a store instead of using `@AppStorage` in views?**
  It keeps persistence out of views (a convention), centralizes keys and defaults, makes the values observable and typed, and lets tests inject an isolated `UserDefaults` suite.
- **Q: A subtle `UserDefaults` default bug you hit?**
  `integer(forKey:)` returns `0` for a missing key, and `0` was a valid `ReminderLeadTime` raw value (`.atStart`), so a fresh install wrongly defaulted there. The fix checks `object(forKey:) != nil` before trusting the integer.
- **Q: Why did wiping the store need per-instance deletes?**
  Bulk `delete(model:)` on `EventEntity`/`OrganizerEntity` — which share a relationship — failed to tear the relationship down and threw. Fetching and deleting each instance (after clearing the unrelated entities in bulk) resets cleanly.
- **Q: How are the profile's RSVP and saved counts kept accurate?**
  They're derived on load from the ticket and saved-event repositories (the store), not stored separately — so they can't drift from the source of truth.

## Learning Checklist

- ✅ Persist settings behind an observable store over `UserDefaults`
- ✅ Drive app-wide appearance from shared observable state
- ✅ Build a `Form`-based settings screen with confirmations and an alert
- ✅ Implement clear-cache and reset-demo-data maintenance
- ✅ Add an edit sheet with draft-then-save
- ✅ Reuse cards/use cases across Organizer and Profile
- □ Notifications + background sync (Phase 7)

## Future Improvements

- Offer a preferred-city picker sourced from the seeded events instead of free text.
- Add profile avatar selection.
- Surface the reset/clear result as a toast rather than an alert.
- Once notifications land (Phase 7), the reminder-lead setting will drive actual scheduling.
