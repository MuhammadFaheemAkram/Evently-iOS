//
//  ServerBackedEventsTests.swift
//  EventlyTests
//
//  Created by BitFuse on 26/11/2026.
//

import Foundation
import Testing
@testable import Evently

/// Phase 9A: the app wired like `live()` (API repositories, SwiftData as the
/// cache) against a fake server. The rules under test: the cache matches the
/// server, a write changes the cache only after the server said yes, and
/// offline the app keeps working from what it has.
@MainActor
@Suite("Server-backed data")
struct ServerBackedEventsTests {

    // MARK: - Discover refresh

    // Featured and upcoming are two requests sent at the same time.
    @Test("refreshEvents sends the featured and the plain list request")
    func refreshSendsBothLists() async throws {
        let server = RecordedEvently.server()
        let env = TestSupport.makeEnvironment(server: server)

        try await env.eventRepository.refreshEvents()

        let lists = server.requests("GET", "events")
        #expect(lists.count == 2)
        #expect(lists.filter { $0.query?.contains("featured=true") == true }.count == 1)
        #expect(lists.filter { $0.query?.contains("featured") == false }.count == 1)
    }

    // The FEATURED LIST decides what's featured, not a list item's own flag
    // (it could be stale in a cached row).
    @Test("isFeatured comes from the featured list")
    func featuredFromFeaturedList() async throws {
        let featuredJSON = Fixture.eventsPage { items in
            items = items.filter { $0["id"] as? String == Fixture.founderBreakfastId }
        }
        let server = RecordedEvently.server { _, path, request in
            path == "events" && request.url?.query()?.contains("featured=true") == true ? .json(featuredJSON) : nil
        }
        let env = TestSupport.makeEnvironment(server: server)

        try await env.eventRepository.refreshEvents()

        #expect(try env.eventRepository.featuredEvents().map(\.id) == [Fixture.founderBreakfastId])
        // events_page says the summit is featured; the featured list doesn't.
        #expect(try env.eventRepository.event(id: Fixture.designSummitId)?.isFeatured == false)
    }

    // Past, cancelled or unpublished events disappear from Discover... except
    // the ones the Saved and Tickets screens still need.
    @Test("a cached event the server no longer lists is removed, unless saved or RSVP'd")
    func refreshRemovesStaleEvents() async throws {
        let env = TestSupport.makeEnvironment()
        let store = TestSupport.eventStore(of: env)
        store.insert(TestSupport.makeEvent(id: "gone-plain", title: "Gone"))
        store.insert(TestSupport.makeEvent(id: "gone-saved", title: "Gone but saved", isSaved: true))
        store.insert(TestSupport.makeEvent(id: "gone-rsvped", title: "Gone but booked", isRsvped: true))
        try store.save()

        try await env.eventRepository.refreshEvents()

        #expect(try env.eventRepository.event(id: "gone-plain") == nil)
        #expect(try env.eventRepository.event(id: "gone-saved") != nil)
        #expect(try env.eventRepository.event(id: "gone-rsvped") != nil)
        #expect(try env.eventRepository.upcomingEvents().count == 7 + 2)
    }

    // A list summary has no description/address/ticket types. Writing it over
    // a loaded detail must not blank those (the detail screen would go empty).
    @Test("refreshing the list after the detail keeps description, address and ticket options")
    func summaryKeepsDetail() async throws {
        // The summit got 4 more attendees since the detail was loaded (both
        // lists say so, as the real server would).
        let page = Fixture.eventsPage("events_page") { items in items[0]["attendeeCount"] = 100 }
        let featured = Fixture.eventsPage("events_featured") { items in items[0]["attendeeCount"] = 100 }
        let server = RecordedEvently.server { method, path, request in
            guard method == "GET", path == "events" else { return nil }
            return .json(request.url?.query()?.contains("featured=true") == true ? featured : page)
        }
        let env = TestSupport.makeEnvironment(server: server)
        try await env.eventRepository.refreshEventDetail(id: Fixture.designSummitId)

        try await env.eventRepository.refreshEvents()

        let summit = try #require(try env.eventRepository.event(id: Fixture.designSummitId))
        #expect(summit.attendeeCount == 100) // the summary's news is applied…
        #expect(summit.description.hasPrefix("A focused workshop"))  // …and the detail is kept
        #expect(summit.address == "24 Mission Avenue")
        #expect(summit.ticketOptions.map(\.id) == [Fixture.standardOptionId, Fixture.vipOptionId])
        #expect(summit.organizer.bio == "Workshops and talks for product designers and design systems teams.")
    }

    // MARK: - Event detail

    @Test("refreshEventDetail fills description, address and ticket options")
    func detailFills() async throws {
        let env = TestSupport.makeEnvironment()
        let summit = try await env.eventRepository.refreshEventDetail(id: Fixture.designSummitId)

        #expect(summit.address == "24 Mission Avenue")
        #expect(summit.ticketOptions.count == 2)
        #expect(try env.eventRepository.event(id: Fixture.designSummitId)?.ticketOptions.count == 2)
    }

    // A 404 = cancelled or unpublished: the stale copy must not stay bookable.
    @Test("refreshEventDetail on a 404 deletes the cached event and throws .notFound")
    func detail404DeletesCache() async throws {
        let isGone = Flag(false)
        let server = RecordedEvently.server { method, path, _ in
            isGone.value && method == "GET" && path == "events/\(Fixture.designSummitId)"
                ? .json(Fixture.text("error_404_event"), status: 404) : nil
        }
        let env = TestSupport.makeEnvironment(server: server)
        try await env.eventRepository.refreshEvents()
        #expect(try env.eventRepository.event(id: Fixture.designSummitId) != nil)

        isGone.value = true
        await #expect(throws: AppError.notFound) {
            try await env.eventRepository.refreshEventDetail(id: Fixture.designSummitId)
        }
        #expect(try env.eventRepository.event(id: Fixture.designSummitId) == nil)
    }

    // Offline, a detail refresh fails but the cached copy stays for the screen.
    @Test("refreshEventDetail offline throws .network and keeps the cached event")
    func detailOfflineKeepsCache() async throws {
        let isOnline = Flag(true)
        let env = TestSupport.makeEnvironment(server: RecordedEvently.server(isOnline: isOnline))
        try await env.eventRepository.refreshEventDetail(id: Fixture.designSummitId)

        isOnline.value = false
        await #expect(throws: AppError.network) {
            try await env.eventRepository.refreshEventDetail(id: Fixture.designSummitId)
        }
        #expect(try env.eventRepository.event(id: Fixture.designSummitId)?.address == "24 Mission Avenue")
    }

    // MARK: - RSVP and tickets

    // The two things that make a booking safe and specific.
    @Test("an RSVP sends the Idempotency-Key header and the ticket type's id")
    func rsvpRequest() async throws {
        let server = RecordedEvently.server { method, path, _ in
            method == "POST" && path.hasSuffix("/rsvp") ? .json(Fixture.ticket(kind: "STANDARD"), status: 201) : nil
        }
        let env = TestSupport.makeEnvironment(server: server)
        try await env.eventRepository.refreshEvents()

        let ticket = try await env.rsvpRepository.rsvp(
            eventId: Fixture.designSummitId, ticketOptionId: Fixture.standardOptionId, note: nil, idempotencyKey: "booking-key-0001"
        )

        let request = try #require(server.requests("POST", "events/\(Fixture.designSummitId)/rsvp").first)
        #expect(request.header("Idempotency-Key") == "booking-key-0001")
        #expect(request.header("Content-Type") == "application/json")
        #expect(request.bodyJSON["ticketTypeId"] as? String == Fixture.standardOptionId)
        #expect(request.bodyJSON["attendeeNote"] == nil) // nil is left out
        #expect(ticket.status == .registered)
        #expect(try env.eventRepository.event(id: Fixture.designSummitId)?.isRsvped == true)
    }

    // 409 SOLD_OUT: nothing is cached, and the server's sentence reaches the user.
    @Test("a refused RSVP (409) caches nothing")
    func rsvpRefused() async throws {
        let server = RecordedEvently.server { method, path, _ in
            method == "POST" && path.hasSuffix("/rsvp")
                ? .json(#"{"detail":"This ticket type is sold out.","code":"SOLD_OUT"}"#, status: 409) : nil
        }
        let env = TestSupport.makeEnvironment(server: server)
        try await env.eventRepository.refreshEvents()

        await #expect(throws: AppError.server(message: "This ticket type is sold out.", code: "SOLD_OUT", statusCode: 409)) {
            try await env.rsvpRepository.rsvp(
                eventId: Fixture.designSummitId, ticketOptionId: Fixture.vipOptionId, note: nil, idempotencyKey: "booking-key-0002"
            )
        }
        #expect(try env.ticketRepository.tickets().isEmpty)
        #expect(try env.rsvpRepository.isRsvped(eventId: Fixture.designSummitId) == false)
    }

    // Phase 9A: by TICKET id (an event can have an old cancelled ticket and a
    // new one), and the ticket stays in the list, marked.
    @Test("cancel by ticket id posts /me/tickets/{id}/cancel and the cached ticket becomes cancelled")
    func cancelByTicketId() async throws {
        let server = RecordedEvently.server()
        let env = TestSupport.makeEnvironment(server: server)
        try await env.ticketRepository.refreshTickets()
        #expect(try env.ticketRepository.ticket(id: Fixture.ticketId)?.isActive == true)

        try await env.rsvpRepository.cancelTicket(id: Fixture.ticketId)

        #expect(server.requests("POST", "me/tickets/\(Fixture.ticketId)/cancel").count == 1)
        let ticket = try #require(try env.ticketRepository.ticket(id: Fixture.ticketId))
        #expect(ticket.status == .cancelled)
        #expect(ticket.isActive == false)
        #expect(try env.ticketRepository.tickets().count == 1)
    }

    // Upcoming + past replace the cache: no duplicates, nothing stale.
    @Test("refreshTickets asks for upcoming and past, and refreshing twice doesn't duplicate")
    func refreshTickets() async throws {
        let server = RecordedEvently.server()
        let env = TestSupport.makeEnvironment(server: server)

        try await env.ticketRepository.refreshTickets()
        try await env.ticketRepository.refreshTickets()

        #expect(try env.ticketRepository.tickets().map(\.id) == [Fixture.ticketId])
        let whens = server.requests("GET", "me/tickets").compactMap(\.query)
        #expect(whens.filter { $0 == "when=upcoming" }.count == 2)
        #expect(whens.filter { $0 == "when=past" }.count == 2)
    }

    // A ticket the server no longer returns (another user's, or deleted) goes.
    @Test("refreshTickets removes cached tickets the server doesn't return")
    func refreshTicketsReplaces() async throws {
        let env = TestSupport.makeEnvironment()
        let store = TestSupport.ticketStore(of: env)
        store.insert(TicketEntity(id: "old-ticket", eventId: "e", userName: "", ticketTypeRaw: "free", qrCodeText: "Q", createdAt: TestSupport.referenceDate))
        try store.save()

        try await env.ticketRepository.refreshTickets()

        #expect(try env.ticketRepository.tickets().map(\.id) == [Fixture.ticketId])
    }

    // MARK: - Search

    // No connection: search what's on the phone instead of failing.
    @Test("search offline falls back to cached matches")
    func searchOfflineFallsBack() async throws {
        let isOnline = Flag(true)
        let env = TestSupport.makeEnvironment(server: RecordedEvently.server(isOnline: isOnline))
        try await env.eventRepository.refreshEvents()

        isOnline.value = false
        let byTitle = try await env.searchRepository.search(query: "workshop")
        let byOrganizer = try await env.searchRepository.search(query: "design loop")
        let byCity = try await env.searchRepository.search(query: "OAKLAND")

        // Offline only TITLES etc. match: the summit's description (where the
        // server found "workshop") was never downloaded in a list.
        #expect(byTitle.map(\.id) == [Fixture.learningHabitsId])
        #expect(byOrganizer.map(\.id) == [Fixture.designSummitId])
        #expect(byCity.map(\.title) == ["Live Music in the Park"])
    }

    // MARK: - Saved events and bookmarks

    // Server first: offline, the heart must not lie.
    @Test("setSaved offline throws and leaves the cached flag; online it sends PUT / DELETE")
    func setSaved() async throws {
        let isOnline = Flag(true)
        let server = RecordedEvently.server(isOnline: isOnline)
        let env = TestSupport.makeEnvironment(server: server)
        try await env.eventRepository.refreshEvents()

        isOnline.value = false
        await #expect(throws: AppError.network) {
            try await env.savedEventRepository.setSaved(true, eventId: Fixture.designSummitId)
        }
        #expect(try env.savedEventRepository.isSaved(eventId: Fixture.designSummitId) == false)

        isOnline.value = true
        try await env.savedEventRepository.setSaved(true, eventId: Fixture.designSummitId)
        #expect(try env.savedEventRepository.isSaved(eventId: Fixture.designSummitId))
        #expect(server.requests("PUT", "me/saved-events/\(Fixture.designSummitId)").count == 2) // offline try + this one

        try await env.savedEventRepository.setSaved(false, eventId: Fixture.designSummitId)
        #expect(try env.savedEventRepository.isSaved(eventId: Fixture.designSummitId) == false)
        #expect(server.requests("DELETE", "me/saved-events/\(Fixture.designSummitId)").count == 1)
    }

    @Test("setBookmark offline throws and leaves the cached flag; online it sends PUT / DELETE")
    func setBookmark() async throws {
        let isOnline = Flag(true)
        let server = RecordedEvently.server(isOnline: isOnline)
        let env = TestSupport.makeEnvironment(server: server)
        try await env.scheduleRepository.refreshSchedule(eventId: Fixture.designSummitId)
        let session = try #require(try env.scheduleRepository.sessions(forEvent: Fixture.designSummitId).first)

        isOnline.value = false
        await #expect(throws: AppError.network) {
            try await env.scheduleRepository.setBookmark(true, sessionId: session.id)
        }
        #expect(try env.scheduleRepository.sessions(forEvent: Fixture.designSummitId).first?.isBookmarked == false)

        isOnline.value = true
        try await env.scheduleRepository.setBookmark(true, sessionId: session.id)
        #expect(try env.scheduleRepository.sessions(forEvent: Fixture.designSummitId).first?.isBookmarked == true)

        try await env.scheduleRepository.setBookmark(false, sessionId: session.id)
        #expect(try env.scheduleRepository.sessions(forEvent: Fixture.designSummitId).first?.isBookmarked == false)
        #expect(server.requests("DELETE", "me/bookmarks/\(session.id)").count == 1)
    }

    // Saved on ANOTHER phone shows up here; unsaved elsewhere goes away.
    @Test("refreshSavedEvents follows the server's saved list")
    func refreshSavedEvents() async throws {
        let savedJSON = Fixture.eventsPage("events_page") { items in
            items = items.filter { $0["id"] as? String == Fixture.composeClinicId }
            items[0]["isSaved"] = true
        }
        let server = RecordedEvently.server { method, path, _ in
            method == "GET" && path == "me/saved-events" ? .json(savedJSON) : nil
        }
        let env = TestSupport.makeEnvironment(server: server)
        try await env.eventRepository.refreshEvents()
        try await env.savedEventRepository.setSaved(true, eventId: Fixture.designSummitId) // will be "unsaved elsewhere"

        try await env.savedEventRepository.refreshSavedEvents()

        #expect(try env.savedEventRepository.savedEvents().map(\.id) == [Fixture.composeClinicId])
    }

    // MARK: - Opening the app

    // The profile first, then saved and tickets: a ticket shows the user's
    // name from the profile. Events are left to Discover (which refreshes
    // them when it appears): having both sent GET /events four times per launch.
    @Test("refreshFromServer downloads profile, saved events and tickets, NOT events")
    func refreshFromServer() async throws {
        let server = RecordedEvently.server()
        let env = TestSupport.makeEnvironment(server: server)

        try await env.refreshFromServer()

        #expect(server.requests("GET", "events").isEmpty)
        #expect(try env.profileRepository.profile()?.name == "Alex Morgan")
        #expect(try env.savedEventRepository.savedEvents().isEmpty)
        #expect(try env.ticketRepository.tickets().map(\.userName) == ["Alex Morgan"])
    }

    // MARK: - Login, logout, sign-up

    // PRIVACY: a new login must never see the previous user's tickets, nor
    // get their reminders.
    @Test("login stores the tokens, wipes the previous user's data and cancels reminders")
    func loginWipes() async throws {
        let server = RecordedEvently.server { method, path, _ in
            method == "POST" && path == "auth/login" ? .json(Fixture.tokens(access: "new-access", refresh: "new-refresh")) : nil
        }
        let env = TestSupport.makeEnvironment(server: server)
        // The previous user's data and reminders.
        try await env.eventRepository.refreshEvents()
        try await env.refreshFromServer()
        let summit = try #require(try env.eventRepository.event(id: Fixture.designSummitId))
        await env.reminderRepository.scheduleReminder(for: summit)
        await env.reminderRepository.refreshDailySummary()
        let scheduler = TestSupport.scheduler(of: env)
        #expect(!scheduler.scheduledReminders.isEmpty)

        try await env.authRepository.login(email: "  Attendee@Evently.app ", password: "secret-password")

        #expect(env.authSession.tokens == AuthTokens(accessToken: "new-access", refreshToken: "new-refresh"))
        #expect(try env.eventRepository.upcomingEvents().isEmpty)
        #expect(try env.ticketRepository.tickets().isEmpty)
        #expect(try env.profileRepository.profile() == nil)
        #expect(scheduler.scheduledReminders.isEmpty)
        #expect(scheduler.dailySummaryScheduled == false)
        // Trimmed and lowercased before it's sent.
        #expect(server.requests("POST", "auth/login").first?.bodyText == "password=secret-password&username=attendee%40evently.app")
    }

    // A failed login (wrong password) must not wipe anything.
    @Test("a wrong password keeps the data and the old session")
    func loginFails() async throws {
        let server = RecordedEvently.server { method, path, _ in
            method == "POST" && path == "auth/login" ? .json(Fixture.text("error_401_login"), status: 401) : nil
        }
        let env = TestSupport.makeEnvironment(server: server)
        try await env.eventRepository.refreshEvents()

        await #expect(throws: AppError.server(message: "Incorrect email or password.", code: "UNAUTHORIZED", statusCode: 401)) {
            try await env.authRepository.login(email: "attendee@evently.app", password: "wrong")
        }
        #expect(try env.eventRepository.upcomingEvents().count == 7)
        #expect(env.authSession.tokens == AuthTokens(accessToken: "access-1", refreshToken: "refresh-1"))
    }

    @Test("logout posts the refresh token to auth/logout, forgets the tokens and wipes, even offline")
    func logout() async throws {
        let onlineServer = RecordedEvently.server()
        let online = TestSupport.makeEnvironment(server: onlineServer)
        try await online.refreshFromServer()

        await online.authRepository.logout()

        let request = try #require(onlineServer.requests("POST", "auth/logout").first)
        #expect(request.bodyJSON["refresh_token"] as? String == "refresh-1")
        #expect(request.authorization == nil)
        #expect(online.authSession.isLoggedIn == false)
        #expect(try online.eventRepository.upcomingEvents().isEmpty)
        #expect(try online.ticketRepository.tickets().isEmpty)

        // Offline: the server can't be told, but the phone logs out anyway.
        let offline = TestSupport.makeEnvironment(server: TestSupport.offlineServer())
        let store = TestSupport.eventStore(of: offline)
        store.insert(TestSupport.makeEvent(id: "cached", isSaved: true))
        try store.save()

        await offline.authRepository.logout()

        #expect(offline.authSession.isLoggedIn == false)
        #expect(try offline.eventRepository.upcomingEvents().isEmpty)
    }

    // The server writes notification texts in the user's own time zone.
    @Test("sign-up sends the phone's time zone, then logs in")
    func register() async throws {
        let server = StubServer { _, path, _ in
            path == "auth/register"
                ? .json(Fixture.text("me"), status: 201)
                : .json(Fixture.tokens(access: "a", refresh: "r"))
        }
        let env = TestSupport.makeEnvironment(server: server)

        try await env.authRepository.register(fullName: " Alex Morgan ", email: "Attendee@Evently.app", password: "secret-password")

        let sent = try #require(server.requests("POST", "auth/register").first)
        #expect(sent.bodyJSON["fullName"] as? String == "Alex Morgan")
        #expect(sent.bodyJSON["email"] as? String == "attendee@evently.app")
        #expect(sent.bodyJSON["timeZone"] as? String == TimeZone.current.identifier)
        #expect(sent.authorization == nil)
        #expect(server.requests("POST", "auth/login").count == 1)
        #expect(env.authSession.tokens == AuthTokens(accessToken: "a", refreshToken: "r"))
    }
}
