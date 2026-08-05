# Phase 5 — RSVP + Tickets + Schedule

## Phase Goal

Phase 5 turns Evently from a browser into a booking app. It adds the three screens that complete the attendee journey: **RSVP** (book a ticket), **Tickets** (manage bookings with a scannable pass), and **Schedule** (browse and bookmark the agenda). The goal is a validated, offline-consistent booking flow with a one-shot navigate-to-ticket effect, plus real QR generation and day-filtered agenda browsing — all on the same tested view-model + repository foundation.

## What Was Implemented

- **Use cases** — `RsvpEventUseCase`, `CancelRsvpUseCase`, `ObserveTicketsUseCase`, `GetTicketDetailUseCase`, `BookmarkSessionUseCase` (reusing the existing schedule observe/refresh use cases).
- **RSVP** — `RSVPViewModel` + `RsvpState`: ticket-type selection (defaulting by price), an attendee note, validation via `canSubmit`, submit with loading, and a one-shot `bookedTicket` effect; a real `RSVPView` that navigates to Tickets on success.
- **Tickets** — `TicketsViewModel` + `TicketsState`: reads booked tickets, pairs each with its event, splits **Upcoming / Past** by date, and cancels RSVPs; a real `TicketsView`.
- **Schedule** — `ScheduleViewModel` + `ScheduleState`: refreshes sessions, groups/filters by day, and toggles bookmarks; a real `ScheduleView`.
- **Design system** — `QRCodeView` (Core Image QR generation, cached), `TicketCard` (ticket-stub styling with a dashed divider + QR), `ScheduleSessionCard` (time column + bookmark toggle).
- **Tests** — `RSVPViewModelTests`, `TicketsViewModelTests`, `ScheduleViewModelTests`, bringing the suite to **70 tests**.

## iOS / Swift Concepts Demonstrated

- **One-shot effects** — a nullable `bookedTicket` in state that the view consumes via `.onChange`, then acknowledges, so navigation fires exactly once.
- **`.onChange(of:)` driving navigation** through the shared `Router` (pop to root + switch tab).
- **Core Image** — `CIFilter.qrCodeGenerator` → `CGImage` → `UIImage`, with per-string caching and `.interpolation(.none)` for crisp scaling.
- **Deriving UI groupings from data** — pairing tickets with events to split upcoming/past, and grouping sessions by `Calendar.startOfDay`.
- **Injected clock for time-relative UI** — the upcoming/past split reads `Clock.now`, so tests pin "now" deterministically.
- **A custom `Shape`** (`DashedLine`) for the ticket divider.
- **Multiline `TextField(axis:)`** with `lineLimit(_:)` for the attendee note.

## Data Flow

```
RSVPView → RSVPViewModel.submit
  → RsvpEventUseCase → RsvpRepository → FakeEventService (book)
     → SwiftData: insert TicketEntity, set event.isRsvped
  → state.bookedTicket set → view .onChange → Router (→ Tickets tab)

TicketsView → TicketsViewModel
  → ObserveTicketsUseCase → TicketRepository (tickets)
  → GetEventDetailUseCase per ticket (pair with event) → split by Clock.now
  cancel → CancelRsvpUseCase → SwiftData (delete ticket, clear flag)

ScheduleView → ScheduleViewModel
  → RefreshEventScheduleUseCase → ScheduleRepository → SwiftData
  → ObserveEventScheduleUseCase (read) → group/filter by day
  bookmark → BookmarkSessionUseCase → SwiftData
```

## Important Files Added

| File | Purpose |
|---|---|
| `Domain/UseCase/RsvpUseCases.swift` | RSVP + cancel use cases. |
| `Domain/UseCase/TicketUseCases.swift` | Ticket read use cases. |
| `Domain/UseCase/ScheduleUseCases.swift` | Bookmark use case. |
| `Feature/RSVP/RSVPViewModel.swift`, `RSVPView.swift` | RSVP flow. |
| `Feature/Tickets/TicketsViewModel.swift`, `TicketsView.swift` | Tickets screen. |
| `Feature/Schedule/ScheduleViewModel.swift`, `ScheduleView.swift` | Schedule screen. |
| `Core/DesignSystem/QRCodeView.swift` | Core Image QR view. |
| `Core/DesignSystem/TicketCard.swift` | Ticket-stub card. |
| `Core/DesignSystem/ScheduleSessionCard.swift` | Full agenda card. |
| `EventlyTests/RSVPViewModelTests.swift`, `TicketsViewModelTests.swift`, `ScheduleViewModelTests.swift` | Tests. |

## Important Types Added

- **`RSVPViewModel` / `TicketsViewModel` / `ScheduleViewModel`** (`@Observable`, feature) — own their screen state; the RSVP one exposes a one-shot effect, the Tickets one derives upcoming/past from an injected clock.
- **`TicketItem` / `TicketTab`** (feature) — a display pairing of ticket + event, and the segmented-control model.
- **`QRCodeView` / `TicketCard` / `ScheduleSessionCard`** (design system) — reusable, domain-aware presentation.

## Folder Structure Changes

No new folders — the RSVP/Tickets/Schedule features gained view models and real views, and the design system gained three components.

## Interview Notes

- **Q: How do you fire a side effect (navigation) exactly once from observable state?**
  Put a nullable value in state (`bookedTicket`), have the view react with `.onChange`, perform the navigation, then call an `acknowledge` method that nils it — so re-renders don't re-trigger it.
- **Q: How is the QR code generated without a third-party library?**
  Core Image's `CIFilter.qrCodeGenerator` encodes the payload into a `CIImage`, which is scaled and rendered to a `CGImage`/`UIImage`. Results are cached by payload and drawn with nearest-neighbor interpolation so the pixels stay sharp.
- **Q: Where does the upcoming/past split come from — the ticket?**
  The ticket only stores the event id, so the view model pairs each ticket with its cached event and splits on the event's `startTime` relative to an injected `Clock.now`, keeping the logic testable.
- **Q: Why refresh the schedule and then read it, instead of using the API result directly?**
  Offline-first: the refresh writes sessions into SwiftData, and the UI reads from the store — so bookmarks (user-owned state) survive refreshes and the agenda works offline.
- **Q: How did you keep the day-grouping test stable across timezones?**
  The seed sessions cross midnight in some timezones, so the tests assert the day partition sums to the total rather than a fixed day count.

## Learning Checklist

- ✅ Model and consume a one-shot effect from `@Observable` state
- ✅ Drive navigation from `.onChange` through a shared router
- ✅ Generate a QR code with Core Image and cache it
- ✅ Derive upcoming/past groupings with an injected clock
- ✅ Group and filter agenda sessions by day
- ✅ Toggle and persist bookmarks offline
- □ Organizer, Profile, Settings (Phase 6)

## Future Improvements

- Add a dedicated ticket-detail screen with a full-screen QR for scanning.
- Add a calendar export (`.ics`) / "Add to Calendar" action from a ticket.
- Show session overlaps and a "my agenda" view of bookmarked sessions.
- Wire the RSVP confirmation to a local notification (Phase 7).
