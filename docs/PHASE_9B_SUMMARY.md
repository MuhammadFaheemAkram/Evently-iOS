# Phase 9B — Live Seats, Settings Sync and Notifications

Branch: `feature/api-binding` (on top of 9A, `2fbc13f`).

---

## 🎯 Phase Goal

Finish the API integration the way the Android app's **8B** did (`4a52dcc` on its `feature/api-binding`):

- **live "seats left"** on Event Detail and RSVP over **Server-Sent Events**, open only while the screen is visible, reconnecting with backoff;
- **notifications, reminder time and preferred city** saved on the server (`/settings`), one field per request;
- a **Notifications screen** with what the server sent (`GET /me/notifications`);
- **Load more** on Discover with the server's cursor;
- the phone's **time zone** sent to the server when it differs.

No API change was needed.

---

## 🧱 What Was Implemented

| Area | What |
| --- | --- |
| Live seats: reading | <ul><li>`SSELiveSeatsSource`: `URLSession.bytes(for:)` + our own `SSEParser` (`Core/Networking/LiveSeatsSource.swift`)</li><li>`event: seats` → numbers; `event: closed`, 404 or 503 → "ended"</li><li>a response that just stops → "dropped"</li><li>45 s idle timeout (the server sends a keep-alive every 15 s)</li></ul> |
| Live seats: repository | `LiveSeatsRepositoryLive.watch(eventId:)`: an `AsyncStream<LiveStatus>`. It writes every update into the cached event (seats, attendees, each ticket type's seats) and reconnects after 3, 6, 12, 24, then 30 s. It stops when the caller stops iterating |
| Live seats: screens | Event Detail and RSVP run `watchLive()` in a `.task`, which SwiftUI cancels when the screen goes away (back, or RSVP pushed on top). The label under the seats matches Android: "● Live: updates as people book" / "Live updates paused, retrying in 6 s" / the reason it ended |
| Settings | `SettingsRepositoryLive` writes to `PATCH /settings` first, then saves the answer. `SettingsChangeDTO` sends ONE field; a cleared city is an explicit `null`. The theme stays on the phone |
| Settings screen | <ul><li>the controls show the choice while it travels; on failure, the old value plus a "Couldn't save" alert</li><li>the city field saves on Return or **Save**, not on every keystroke, max 100 characters, empty = clear</li><li>footers explain that the server uses these settings</li></ul> |
| Reminder times | 5, 15, 30 min, 1 h, 2 h, 1 day. "At start" (0) is gone, because the server accepts 5–1440. A server value that isn't a choice shows as the nearest one |
| Startup | The account settings come with the profile, saved events and tickets (`GET /settings`). The reminders this phone schedules need the right time from the start |
| Logout / login | `clearAccountSettings()`: notifications, reminder time and city are forgotten; the theme stays (it's the phone's) |
| Time zone | `TimeZoneSync`: after `GET /auth/me`, `PATCH /auth/me {"timeZone": …}` only when the server's zone differs. A failure there never fails the profile |
| Notifications | `InboxRepositoryLive` (online only, no cache), `NotificationsViewModel`, `NotificationsView` (kind · date, title, body; tap → the event), a **Notifications** button on Profile, `Route.notifications` |
| Load more | <ul><li>`EventRepositoryLive`: page size 5, cursor in memory, a guard against double taps, and a page that arrives after a refresh is dropped</li><li>Discover: a **Load more** button while there are pages</li><li>a failed refresh or page shows its message under the list</li></ul> |
| Test seams | `AppEnvironment(liveRetryDelay:phoneTimeZone:)`, so tests don't wait 3 s or depend on the Mac's zone |

---

## 🧭 Decisions

| Decision | Choice | Why |
| --- | --- | --- |
| Where live numbers go | Into SwiftData; the screen re-reads on `.live` | Discover and the other screens see them too, also after this screen closed (Android: into Room) |
| When the stream is open | A SwiftUI `.task` on the screen | Cancelled on disappear, so the phone keeps a connection only while someone looks. Android keeps it 5 s longer (`WhileSubscribed(5_000)`) to survive rotation; a SwiftUI view's `@State` survives rotation anyway |
| SSE parsing | Our own ~40-line parser over the bytes | iOS has no SSE client; `bytes.lines` can't be used (below) |
| PATCH body | An enum with a hand-written `encode(to:)` | "Only the fields sent change" and `null` clears the city. Synthesized `Encodable` drops nil, so it could never send that `null` |
| Settings at startup | Yes (Android: when Settings opens) | iOS schedules its own reminders with the reminder time; it must be the account's at once |
| City saving | On Return / Save | A PATCH per keystroke would send "L", "La", "Lah"… (measured: 1 request instead of 6) |
| Notifications | No cache | Short list, the server is the record, nothing else reads it offline (Android: the same) |
| Page size | 5 | The demo data has 7 events, so Load more really appears. A real app would use ~20 |
| Entry to Notifications | A button on Profile | iOS has no drawer; Android put it in its drawer |

---

## 🍏 iOS / Swift Concepts Demonstrated

| Concept | Where |
| --- | --- |
| `URLSession.bytes(for:)`: a response read as it arrives | `SSELiveSeatsSource` |
| `AsyncThrowingStream` / `AsyncStream` wrapping a loop, `onTermination` cancelling it | `SSELiveSeatsSource.open`, `LiveSeatsRepositoryLive.watch` |
| Cancellation as the "stop" signal | Leaving the screen cancels the `.task` → the `for await` ends → the stream's `onTermination` cancels the producer → the HTTP connection closes |
| Exponential backoff with `Task.sleep(for:)` | `LiveRetryPolicy` (3 → 30 s) |
| Custom `Encodable` with `encodeNil` | `SettingsChangeDTO` |
| `nonisolated` in a MainActor-by-default target | `LiveRetryPolicy` (its function is a default argument, used outside the main actor) |
| A stale-result guard (generation counter) | `EventRepositoryLive.loadMoreUpcoming` |
| Swift Testing with arguments | `endsOnStatus(status:reason:)` runs for 404 and 503 |

---

## 📏 Measured / Verified in the Simulator (iPhone 17 Pro, API on the Mac)

The API ran with `NOTIFICATION_WORKER_ENABLED=true`. The fake push provider ran too (`uvicorn app.fakes.push_provider:app --port 8003`); without it the worker logged `sent 0, retry 1` and nothing reached the inbox. Demo attendee, server log in order:

```text
POST /auth/login                                   200
GET  /auth/me                                      200   ← zones equal: no PATCH
GET  /events (featured), /events?limit=5           200
GET  /settings, /me/saved-events, /me/tickets ×2   200   ← 8 requests in all
GET  /events?limit=5&cursor=…                      200   ← Load more
GET  /events/{id}/live                             200   ← opened Event Detail (once)
GET  /events/{id}, /events/{id}/sessions           200
PATCH /settings  {"reminderMinutesBefore":30}      200
PATCH /settings  {"preferredCity":"Lahore"}        200   ← 6 letters typed, 1 request
PATCH /settings  {"preferredCity":null}            200
POST /auth/logout                                  204
```

| Check | Result |
| --- | --- |
| Discover | 5 upcoming + **Load more** → 7 events, button gone (page 2 has no cursor) |
| Live seats | Learning Habits Workshop open: "● Live: updates as people book", 82 going, 18 seats. A seat booked from the terminal (`curl`, same API) → **83 going, 17 seats** on screen, with no new request from the app |
| Leaving the screen | Back to Discover: no reconnect (1 `/live` request in the whole log) |
| Notifications | "Booking · Nov 27 at 2:40 AM — You're going to Learning Habits Workshop — Sat 05 Dec, 23:00…" |
| Time zone | The server's text says **23:00**; the app shows the event at **11:00 PM**: same zone on both sides |
| Settings | Opens with the server's values (1 hour, no city). Each change is one PATCH, confirmed with `GET /settings` |
| Log Out | Account settings gone from `UserDefaults`, theme kept (`defaults read BitFuse.Evently` → only `settings.theme`) |
| Restored | Settings back to `true / 60 / null`; the test ticket cancelled (event back to 18 seats, 82 going). The attendee's history keeps one more cancelled ticket and one notification (the server never deletes either) |

### Measured: `bytes.lines` drops empty lines

A file with the server's format (8 lines, 4 of them empty) read with `url.lines` gave **4 lines**: every empty line was gone. In SSE the empty line ENDS a message, so `SSELiveSeatsSource` splits the bytes into lines itself (`for try await byte in bytes`). The 9A plan said "`bytes(for:)` + `.lines`"; this measurement changed it.

---

## 🧪 Tests

**174 tests in 26 suites** (136 before), all passing, run twice in a row.

| Suite | What it covers |
| --- | --- |
| `LiveSeatsTests` (14) | <ul><li>parser rules on the recorded stream</li><li>the reader: drop, `closed`, 404/503, the `Accept` header</li><li>the repository: writes into the cache, reconnects, stops on `closed`</li><li>backoff 3→30 s and the labels</li><li>Event Detail and RSVP update live; a type that sells out can't be chosen</li></ul> |
| `AccountSettingsTests` (13) | <ul><li>the exact PATCH bodies (`null` for a cleared city)</li><li>the nearest reminder choice; settings at startup</li><li>the city field vs. a refresh; too long</li><li>offline → nothing changes; logout clears all but the theme</li><li>time zone: equal → no request, different → `{"timeZone": …}`, a failure stays quiet</li></ul> |
| `PagingAndInboxTests` (8) | <ul><li>`limit=5` + cursor; the next page; no request at the end</li><li>a stale page dropped</li><li>Discover's Load more and its failure</li><li>notifications: mapping, unknown kind, list / empty / offline</li></ul> |
| `APIContractTests` (+3) | `settings.json`, `notifications.json`, `events_page_1/2.json` |

New recordings in `EventlyTests/Fixtures`:
- recorded 2026-11-27: `live_stream.txt` (2 s of the real stream), `events_page_1.json`, `events_page_2.json`;
- copied from Android 8B: `settings.json`, `notifications.json`.

`RecordedEvently.pagedServer()` answers `/events` in pages like the real server; `.stream(_)` serves an SSE response. The fake ENDS every stream after delivering it, which the app treats as a drop, so tests see reconnects.

---

## 🐞 Problems Found and Fixed

| Problem | Cause | Fix |
| --- | --- | --- |
| A planned `bytes.lines` SSE reader would never dispatch a message | `AsyncLineSequence` drops empty lines (measured above) | Split the bytes ourselves |
| Build error: "converting … loses global actor 'MainActor'" | `LiveRetryPolicy.delay` was MainActor-isolated (the target's default), but used as a plain `(Int) -> Duration` default argument | `nonisolated enum LiveRetryPolicy` |
| Log Out sent `GET /settings` → **401** | Logging out from Settings made SwiftUI build the screen once more while the tabs were torn down. That copy's `.task` ran logged out (found with a print: `loggedIn=false hadVM=false tab=discover`) | The screen's `.task` returns at once when nobody is logged in. Re-tested: only `POST /auth/logout` |
| Test failure on `{"timeZone":"Europe/Berlin"}` | `JSONEncoder` writes `/` as `\/` (`Europe\/Berlin`): the same JSON string, different text | The test compares the decoded value |
| A false alarm: "a GET after every PATCH" | My own `curl … /settings` checks, sent right after each change | Noted: compare request ids/times before blaming the app |

---

## 📁 Important Files Added / Changed

| File | Change |
| --- | --- |
| `Core/Networking/LiveSeatsSource.swift` | NEW: `LiveSeatsSource`, `SSELiveSeatsSource`, `SSEParser` |
| `Core/Networking/APIDTOs.swift` | + `SettingsDTO`, `SettingsChangeDTO`, `TimeZoneUpdateDTO`, `SentNotificationDTO`, `LiveSeatsDTO`, `LiveClosedDTO` |
| `Core/Networking/EventlyAPI.swift` | + `cursor`, `updateTimeZone`, `notifications`, `settings`, `updateSettings` |
| `Data/Repository/LiveSeatsRepositoryLive.swift` | NEW: reconnect loop + cache writes, `LiveRetryPolicy` |
| `Data/Repository/InboxRepositoryLive.swift`, `TimeZoneSync.swift` | NEW |
| `Data/Repository/SettingsRepositoryLive.swift` | Server first; `clearAccountSettings` |
| `Data/Repository/EventRepositoryLive.swift` | Paging: page size 5, cursor, stale-page guard |
| `Domain/Model/LiveStatus.swift`, `InboxItem.swift` | NEW |
| `Domain/Model/AppSettings.swift` | Reminder choices 5 min – 1 day, `nearest(toMinutes:)` |
| `Domain/UseCase/SessionUseCases.swift` | Settings at startup; account settings cleared at login/logout |
| `Feature/EventDetail/*`, `Feature/RSVP/*` | `watchLive()` + the live label |
| `Feature/Settings/*` | Server-backed controls, city draft + Save, error alert, logged-out guard |
| `Feature/Notifications/*` | NEW screen |
| `Feature/Discover/*`, `Feature/Profile/ProfileView.swift` | Load more; Notifications button |
| `EventlyTests/LiveSeatsTests.swift`, `AccountSettingsTests.swift`, `PagingAndInboxTests.swift`, `Support/Waiting.swift` | NEW |

---

## 🎤 Interview Notes

- **"How would you show live data from a server on iOS?"**
  - Server-Sent Events: one long GET, read with `URLSession.bytes(for:)`.
  - Parse lines; an empty line ends a message.
  - Wrap it in an `AsyncStream`, start it in the screen's `.task`, and let cancellation close it.
  - Reconnect with exponential backoff.
  - SSE over WebSockets when only the server talks: plain HTTP, works through proxies.
- **"How do you stop a stream when the user leaves?"**
  - Structured concurrency does it. SwiftUI cancels the `.task`, so the `for await` ends.
  - `onTermination` then cancels the producer task, and the URLSession request is cancelled with it.
- **"How do you PATCH a single field, including setting it to null?"**
  - A custom `encode(to:)` that writes exactly one key.
  - `encodeNil(forKey:)` writes `null`; `encodeIfPresent` / synthesized code would skip it.
- **"Cursor vs offset paging?"** A cursor ("after this (start, id)") can't skip or repeat a row when rows are added or removed between pages; an offset can.
- **"A late network answer after a refresh: what then?"** A generation counter: remember it before the request, compare after, and drop the answer if a refresh happened.

---

## 📝 Learning Checklist

- [ ] I can draw the live-seats path: `.task` → `watch` → `open` → bytes → parser → SwiftData → re-read
- [ ] I can explain why `bytes.lines` doesn't work for SSE
- [ ] I can explain what cancels the HTTP connection when the screen closes
- [ ] I can write a custom `Encodable` that sends `null`
- [ ] I can explain which settings live on the phone and which on the server, and why
- [ ] I can explain the stale-page guard in Load more
- [ ] I can explain the logout 401 and why a guard in `.task` fixes it

---

## 🚀 Next

The iOS Evently app now matches the Android app's API integration (8A + 8B).
