# Phase 9A — The Real Evently API

Branch: `feature/api-binding` (`main` keeps the offline app of Phases 1–8).

---

## 🎯 Phase Goal

Connect Evently to the **Evently API** (`~/BitFuse/Python/evently-api`: async FastAPI + PostgreSQL, port 8002), the same backend the Android app uses. The Android app's 8A (branch `feature/api-binding`, `docs/BACKEND_INTEGRATION.md`) was the specification:

- **login, sign-up and log out**, tokens in the Keychain, a silent refresh;
- **events, search, saved events, schedule + bookmarks, RSVP, tickets, organizers and the profile on the server**, with SwiftData as the cache;
- the fake services and the bundled demo data removed.

Live seats (SSE), `/settings`, the Notifications screen, "Load more" and time-zone sync come in **9B**, as Android split 8A / 8B. No API change was needed.

---

## 🧱 What Was Implemented

| Area | What |
| --- | --- |
| Networking | <ul><li>`APIClient` and `AuthSession` / `KeychainTokenStore` ported from SpendWise iOS 8A</li><li>`APIRequest.headers` for the `Idempotency-Key`</li><li>a 429's `Retry-After` turned into "(Try again in 30 s.)"</li><li>`EventlyAPI`: one function per endpoint</li><li>`APIDTOs.swift`: the API's JSON</li></ul> |
| Errors | `AppError` gained `.server(message:code:statusCode:)`, `.sessionExpired`, `.decoding`; `.network` now says "We couldn't reach the Evently server…" |
| Session gate | `RootView`: the login screen when nobody is logged in, the tabs otherwise. Logging in or out resets the `Router` |
| Login screen | `LoginView` + `AuthViewModel` from SpendWise iOS, restyled with Evently's design system. Sign-up sends the phone's time zone |
| Privacy | `MaintenanceStore.deleteAll()` + every pending reminder cancelled, at logout and at every login |
| Discover | `GET /events?featured=true` and `GET /events` **at the same time**. Events the server no longer lists are removed from the cache, unless saved or booked |
| Event detail | `GET /events/{id}`: description, address, **ticket types with seats left**. A 404 removes the cached copy and says so. The organizer comes with the detail (no extra request) |
| Search | `GET /events?q=` (PostgreSQL full-text search: "workshop" also finds "Design Systems Summit", whose text mentions workshops). Offline: the old on-phone search over cached events |
| Saved | `PUT` / `DELETE /me/saved-events/{id}`, server first; `GET /me/saved-events` at startup |
| Schedule | `GET /events/{id}/sessions` (bookmarks included); `PUT` / `DELETE /me/bookmarks/{id}` |
| RSVP | The event's real ticket types (`TicketOption`: server id, exact price, seats left); sold-out types disabled; `POST /events/{id}/rsvp` with an **Idempotency-Key** |
| Tickets | `GET /me/tickets?when=upcoming` + `past` at the same time. A ticket carries its event (title, times, place, cancelled?) and its status; cancel by **ticket id**, and a cancelled ticket stays listed, marked |
| Organizer | Always from the server: the organizer and its events at the same time. Offline: the cached one |
| Profile | `GET /auth/me`; edit the name with `PATCH /auth/me`. The email is read-only (it's the login) |
| Settings | "Clear cache" / "Reset demo data" replaced by **Log Out** (`POST /auth/logout`); a "Server" row in About |
| Background sync | The BGTask event sync runs only when logged in |
| Networking rules | `NSAllowsLocalNetworking` in the existing `Info.plist` |
| Removed | `EventService` + the three fakes, the bundled `events.json` / `organizers.json` / `schedule.json`, `BundledJSONLoader`, `DemoDataSeeder`, `DemoDataRepository`, the old DTOs, the built-in "Alex Morgan" profile |

---

## 🧭 Decisions

| Decision | Choice | Why |
| --- | --- | --- |
| Offline | Read offline (SwiftData cache), write online (server first) | Same rule as SpendWise and Android; no sync queue |
| Ticket types in the cache | `[TicketOption]` stored **inside** `EventEntity` (a Codable composite attribute) | A cache that's always replaced as a whole; no extra table or relationship |
| Summary vs detail | A list response updates title, times, seats, flags; it never blanks description, address or ticket types | A list has no description: a plain overwrite would empty the detail screen (Android: `upsertSummaries`) |
| Per-user flags | `isSaved` / `isRsvped` from the server on every event | They're the user's, on every phone |
| Booking retries | One Idempotency-Key per attempt: kept while the user retries the SAME choice, new when the choice or note changes, dropped after success | A lost answer after a timeout must not become a second ticket (Android's rule) |
| Enums | DTOs hold Strings; unknown values fall back (`community`, `standard`, `registered`) | A newer server with a new category must not break a list |
| Previews | Logged in, empty, no server | The bundled demo data is gone; previews show empty and error states |

---

## 🍏 iOS / Swift Concepts Demonstrated

| Concept | Where |
| --- | --- |
| Codable value types as SwiftData attributes | `EventEntity.ticketOptions: [TicketOption]` |
| SwiftData lightweight migration | New properties with defaults on `EventEntity` / `TicketEntity` |
| `async let` for parallel requests | Discover (featured + upcoming), Tickets (upcoming + past), Organizer (organizer + events), the startup refresh |
| Pattern matching an associated value in `catch` | `catch AppError.server(_, _, 404)` in `EventRepositoryLive` |
| Request headers per call | `APIRequest.headers["Idempotency-Key"]` |
| `Sendable` protocols for `async let` | The repository protocols (their implementations are `@MainActor` classes) |
| Reusing a module across apps | The networking/auth layer and the login screen came from SpendWise iOS nearly unchanged |

---

## 📏 Measured / Verified in the Simulator (iPhone 17 Pro, API on the Mac)

The server log of the session, in order (demo attendee `attendee@evently.app`):

```text
POST /auth/login                               200
GET  /auth/me, /events ×4, /me/saved-events, /me/tickets ×2     ← the bug below
(relaunch, still logged in: tokens in the Keychain)
GET  /auth/me, /events ×2 (featured + list), /me/saved-events, /me/tickets ×2
GET  /events/519809bc…  + /events/519809bc…/sessions           Event Detail
PUT  /me/saved-events/519809bc…                 204            ♥ saved
POST /events/519809bc…/rsvp                     201            Standard $49 booked
GET  /me/tickets ×2                                            → the Tickets tab
POST /me/tickets/09fc0a3e…/cancel               200            → "Cancelled"
GET  /events?q=workshop                         200            2 results
DELETE /me/saved-events/519809bc…               204
GET  /auth/me                                                  Profile
POST /auth/logout                               204            → the login screen
```

**Each screen:**

- **Discover:** 7 events, 2 featured.
  - "Design Systems Summit" at **Fri, 27 Nov · 11:00 PM**: the server's 18:00 UTC shown in the phone's zone (Asia/Karachi).
- **Event Detail:** the address "24 Mission Avenue", 96 going, **44 seats left**, and the organizer "Design Loop" from the same response.
- **RSVP:**
  - two real ticket types: **Standard · US$49.00, 40 seats left** and **VIP · US$149.00, 4 seats left**;
  - the cheapest one with seats was preselected.
- **Tickets:**
  - the new ticket shows its event, "Alex Morgan" (from `/auth/me`), Standard, the server's code and its QR code;
  - after cancelling, it stays in the list with a **Cancelled** badge and no Cancel button.
- **Search "workshop":** "Design Systems Summit" and "Learning Habits Workshop", the same as `curl`.
  - The Summit matched through its description ("A focused workshop on…"): PostgreSQL full-text search on the server.
  - Its heart was red: the saved flag came from the server.
- **Profile:** Alex Morgan, attendee@evently.app, 0 RSVPs (a cancelled ticket isn't counted), 0 saved.
- **Settings:** Log Out, and "Server 127.0.0.1" in About.

**After logout:** all 6 SwiftData tables were empty (checked with `sqlite3` on the simulator's `default.store`).

**The server afterwards:**
- the Summit is back to 44 seats (40 + 4), not saved, not booked;
- the attendee's ticket history keeps the CANCELLED test ticket. The API keeps cancelled tickets by design and has no endpoint to delete one.

**Not checked in the simulator** (unit tests cover them):
- sign-up;
- an expired token (the refresh);
- a 429;
- a sold-out type;
- a 404 event;
- offline search;
- schedule bookmarks;
- the organizer screen.

**Not tested on a device:** an iPhone reaching the Mac's 192.168.x.x address (what `NSAllowsLocalNetworking` is for).

---

## 🧪 Tests

90 → **136** (23 suites), all passing.

**New:**
- `APIContractTests` (17): every recorded response through the app's own DTOs and mappers.
- `EventlyAPIClientTests` (14):
  - requests and error mapping, including a 429 with `Retry-After`;
  - **4 parallel 401s → 1 refresh**; a refused refresh logs out.
- `ServerBackedEventsTests` (22):
  - Discover sends 2 requests and prunes events the server no longer lists;
  - a summary doesn't blank a detail; a 404 deletes the event;
  - Idempotency-Key and `ticketTypeId`; cancel by ticket id;
  - offline search; offline save and bookmark;
  - login and logout wipe the store.

**Rewritten:** every view-model test, now against a fake server (`StubServer` + `RecordedEvently`) answering with JSON recorded from the real API on 2026-11-26.
- `RSVPViewModelTests` checks the key rule as a sequence: key-1, then key-1 again after a failure, then key-2 after a success.

**Removed with what they tested:**
- `DemoDataSeederTests`, `FakeServiceTests`;
- the "Clear cache" test;
- the re-seeding half of the reset test. Its wipe half lives on in the Log Out test.

The test work was delegated to a subagent with a written brief (no app code allowed). Its result was then re-run here: 136/136.

---

## 🐞 Problems Found and Fixed

1. **Every launch sent `GET /events` four times.** Seen in the server log.
   - **Cause:** the app's startup refresh downloaded events, and Discover (the first screen) refreshed them again when it appeared.
   - **Fix:** the startup refresh does the profile, saved events and tickets only; Discover owns events. A launch is now 6 requests.
2. **A script edit corrupted `TicketCard.swift`.** The search text wasn't found, so the slice to replace was empty, and Python's `str.replace("", new)` inserts the new text between *every* character.
   - **Fix:** restored from git and redone with exact-match edits that check the count first. Caught before building.
3. **`TicketCard.DashedLine` didn't compile:** its `Shape` conformance crossed into main-actor code under this toolchain. It's now `nonisolated` (a pure geometry function).
4. **Four `async let` call sites needed `Sendable` protocols** (`any EventRepository` can't cross into a child task otherwise). The repository protocols are `Sendable` now; their implementations are `@MainActor` classes, so this costs nothing.
5. **The simulator was busy.** It refused to launch the app while the test run used it; the check waited for the tests.

**Known, not changed:**
- **Previews:** with the bundled data gone, previews show empty or error states.
- **Notes from the test agent** (harmless today):
  - The featured list is written after the full list, so the featured copy wins if the two disagree. They come from the same server at the same moment.
  - `ProfileRepositoryLive` keeps an existing profile row's `id`. Login wipes the store first, so another user's row can't be there.

---

## 📁 Important Files Added / Changed

| File | What |
| --- | --- |
| `Core/Networking/APIClient.swift`, `APIConfiguration.swift` | Ported from SpendWise: token, refresh, errors (+ headers, 429) |
| `Core/Networking/EventlyAPI.swift`, `APIDTOs.swift` | The endpoints and the JSON |
| `Core/Auth/*` | Keychain tokens, `AuthSession` |
| `Data/Mapper/APIFormat.swift`, `EventMapper.swift`, `TicketMapper.swift`, … | DTO → entity → domain, with fallbacks |
| `Data/Repository/*Live.swift`, `EventUpsert.swift` | Server first, SwiftData cache |
| `Domain/Model/TicketOption.swift`, `Event.swift`, `Ticket.swift` | Real ticket types, tickets with their event |
| `Domain/UseCase/SessionUseCases.swift` | `AuthRepository`, `RefreshAccountDataUseCase` |
| `Feature/Auth/*`, `App/RootView.swift` | Login screen, session gate |
| `Feature/RSVP/*`, `Feature/Tickets/*`, `Core/DesignSystem/TicketCard.swift` | Real ticket types, idempotency, cancel by id |
| `Info.plist` | `NSAllowsLocalNetworking` |
| `EventlyTests/Support/StubServer.swift`, `Fixtures/*.json`, 3 new test files | Fake server, recordings, 46 new tests |

---

## 🎤 Interview Notes

- **"How do you make booking safe to retry?"**
  - An Idempotency-Key header: the server stores the result per key, and the same key returns the same ticket.
  - The client's part: keep the key while retrying the SAME request, make a new one when the request changes.
- **"A list and a detail endpoint return different shapes. How do you cache both?"**
  - One write path (`EventUpsert`) with two rules: the summary updates what it has and never blanks what it lacks.
  - A `hasDetails` flag records whether the detail was ever loaded.
- **"How did you reuse code between two apps?"**
  - The networking and auth layer was written once for SpendWise, with no app-specific types except `AppError`.
  - It moved here with a find-and-replace plus two features (headers, 429).
- **"How do you test against a real API without calling it?"** Record its answers once, then serve them from a `URLProtocol` stub. The app's real client, DTOs, mappers and repositories all run.

---

## 📝 Learning Checklist

- [ ] I can explain the Idempotency-Key rule and why the key survives a failed attempt
- [ ] I can explain why a summary must not overwrite a detail, and where that rule lives
- [ ] I can explain the four-`GET /events` bug and the fix
- [ ] I can explain how `[TicketOption]` is stored in SwiftData
- [ ] I can explain why the store is wiped at login, not only at logout
- [ ] I can add a recorded fixture and a contract test for it

---

## 🚀 Next: Phase 9B

- Live seats on Event Detail and RSVP: the server-sent events stream `GET /events/{id}/live` (`URLSession.bytes(for:)` + `.lines`), with reconnect backoff.
- `/settings` (notifications, reminder time, preferred city) synced with the server.
- The Notifications screen (`GET /me/notifications`).
- "Load more" with the cursor.
- The phone's time zone sent when the server's differs.
