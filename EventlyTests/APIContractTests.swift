//
//  APIContractTests.swift
//  EventlyTests
//
//  Created by BitFuse on 26/11/2026.
//

import Foundation
import Testing
@testable import Evently

/// Phase 9A CONTRACT tests: JSON recorded from the real Evently API, read
/// through the app's own DTOs and mappers (JSON → DTO → SwiftData row →
/// domain value). If the server's format changes, these fail first, with
/// the field that broke, instead of a blank screen in the app.
@MainActor
@Suite("API contract (recorded JSON)")
struct APIContractTests {

    private static func date(_ text: String) -> Date {
        ISO8601DateFormatter().date(from: text)!
    }

    /// Recorded list JSON → cached events → domain, the way every list does it.
    private func decodeEvents(_ json: String) throws -> [Event] {
        let page = try JSONDecoder().decode(EventPageDTO.self, from: Data(json.utf8))
        let store = EventStore(context: TestSupport.makeContext())
        try EventUpsert.upsert(page.items, into: store)
        return try page.items.map { try #require(try store.event(id: $0.id)) }.map(EventMapper.domain(from:))
    }

    /// Recorded detail JSON → cached event → domain.
    private func decodeDetail(_ json: String) throws -> Event {
        let dto = try JSONDecoder().decode(EventDetailDTO.self, from: Data(json.utf8))
        let store = EventStore(context: TestSupport.makeContext())
        try EventUpsert.upsert(dto, into: store)
        return EventMapper.domain(from: try #require(try store.event(id: dto.id)))
    }

    // MARK: - Events

    @Test("events_page: 7 events with categories, UTC dates, prices and seats")
    func eventsPage() throws {
        let events = try decodeEvents(Fixture.text("events_page"))

        #expect(events.count == 7)
        #expect(events.map(\.category) == [.design, .business, .health, .technology, .music, .education, .sports])
        let summit = events[0]
        #expect(summit.id == Fixture.designSummitId)
        #expect(summit.startTime == Self.date("2026-11-27T18:00:00Z"))
        #expect(summit.endTime == Self.date("2026-11-27T23:00:00Z"))
        #expect(summit.priceType == .paid)
        #expect(summit.seatsLeft == 44)
        #expect(summit.attendeeCount == 96)
        #expect(summit.isFeatured)
        #expect(summit.organizer.name == "Design Loop")
        #expect(summit.bannerURL == URL(string: "https://example.com/events/design-systems-summit.jpg"))
        #expect(summit.location.displayLabel == "Downtown Studio · San Francisco")
        // A summary has no description, address or ticket types.
        #expect(summit.description.isEmpty)
        #expect(summit.address == nil)
        #expect(summit.ticketOptions.isEmpty)
        #expect(events.first { $0.title == "Community Health Fair" }?.priceType == .free)
    }

    // locationType is ONLINE / OFFLINE / HYBRID; only ONLINE has no venue to go to.
    @Test("ONLINE is online; OFFLINE and HYBRID are not")
    func locationTypes() throws {
        let events = try decodeEvents(Fixture.text("events_page"))

        let compose = try #require(events.first { $0.id == Fixture.composeClinicId })
        let hybrid = try #require(events.first { $0.id == Fixture.learningHabitsId })
        #expect(compose.location.isOnline)
        #expect(compose.location.city == nil) // null in the JSON
        #expect(hybrid.location.isOnline == false)
        #expect(hybrid.location.venue == "Library Lab")
    }

    @Test("events_featured: the 2 featured events")
    func featured() throws {
        let events = try decodeEvents(Fixture.text("events_featured"))
        #expect(events.map(\.id) == [Fixture.designSummitId, Fixture.composeClinicId])
        let allFeatured = events.allSatisfy { $0.isFeatured }
        #expect(allFeatured)
    }

    @Test("event_detail: description, address, organizer bio and ticket types with exact prices")
    func eventDetail() throws {
        let summit = try decodeDetail(Fixture.text("event_detail"))

        #expect(summit.description.hasPrefix("A focused workshop on scalable components"))
        #expect(summit.address == "24 Mission Avenue")
        #expect(summit.organizer.bio == "Workshops and talks for product designers and design systems teams.")
        #expect(summit.organizer.totalEvents == 1)

        #expect(summit.ticketOptions.count == 2)
        let standard = summit.ticketOptions[0]
        #expect(standard.id == Fixture.standardOptionId)
        #expect(standard.type == .standard)
        #expect(standard.price == Decimal(string: "49.00"))   // exact: Decimal, never Double
        #expect(standard.currency == "USD")
        #expect(standard.capacity == 120)
        #expect(standard.seatsLeft == 40)
        let vip = summit.ticketOptions[1]
        #expect(vip.type == .vip)
        #expect(vip.price == Decimal(string: "149.00"))
        #expect(vip.seatsLeft == 4)
        #expect(!vip.isSoldOut)
    }

    // As TEXT "149.00" < "49.00"; the cheapest must come first as a NUMBER.
    @Test("Ticket options are sorted by price as numbers, not as text")
    func ticketOptionsSortedByNumber() throws {
        let reversed = Fixture.eventDetail(ticketTypes: { types in types.reverse() }) // VIP first, as sent
        let summit = try decodeDetail(reversed)

        #expect(summit.ticketOptions.map(\.type) == [.standard, .vip])
        #expect(summit.ticketOptions.map(\.price) == [Decimal(string: "49.00")!, Decimal(string: "149.00")!])
    }

    // A NEWER server may add a category or ticket kind: the list must still
    // load, with a safe fallback, instead of failing as a whole.
    @Test("Unknown category falls back to community, unknown ticket kind to standard")
    func unknownEnumsFallBack() throws {
        let json = Fixture.eventDetail { detail in
            detail["category"] = "GAMING"
            var types = detail["ticketTypes"] as! [[String: Any]]
            types[1]["kind"] = "EARLY_BIRD"
            detail["ticketTypes"] = types
        }
        let summit = try decodeDetail(json)

        #expect(summit.category == .community)
        #expect(summit.ticketOptions.map(\.type) == [.standard, .standard])
    }

    // MARK: - Schedule, organizer, profile

    @Test("sessions: 3 sessions with speakers and bookmarks")
    func sessions() async throws {
        let env = TestSupport.makeEnvironment()
        try await env.scheduleRepository.refreshSchedule(eventId: Fixture.designSummitId)
        let sessions = try env.scheduleRepository.sessions(forEvent: Fixture.designSummitId)

        #expect(sessions.map(\.speakerName) == ["Design Loop", "Maya Chen", "Jordan Lee"])
        #expect(sessions[1].startTime == Self.date("2026-11-27T18:45:00Z"))
        #expect(sessions[1].endTime == Self.date("2026-11-27T19:45:00Z"))
        #expect(sessions.allSatisfy { !$0.isBookmarked && $0.eventId == Fixture.designSummitId })
    }

    @Test("organizer and organizer_events: Design Loop and its one event")
    func organizer() async throws {
        let env = TestSupport.makeEnvironment()
        let organizer = try await env.organizerRepository.organizer(id: Fixture.designLoopId)

        #expect(organizer.id == Fixture.designLoopId)
        #expect(organizer.name == "Design Loop")
        #expect(organizer.avatarURL == URL(string: "https://example.com/organizers/design-loop.png"))
        #expect(organizer.totalEvents == 1)
        #expect(try env.organizerRepository.events(forOrganizer: Fixture.designLoopId).map(\.title) == ["Design Systems Summit"])
    }

    // me.json has extra fields (role, isActive, createdAt) the app ignores.
    @Test("me: the logged-in user")
    func me() async throws {
        let env = TestSupport.makeEnvironment()
        let profile = try await env.profileRepository.refreshProfile()

        #expect(profile.name == "Alex Morgan")
        #expect(profile.email == "attendee@evently.app")
        #expect(profile.avatarURL == nil)
        let dto = try JSONDecoder().decode(UserDTO.self, from: Data(Fixture.text("me").utf8))
        #expect(dto.timeZone == "Asia/Karachi")
    }

    @Test("saved_events: an empty page decodes")
    func savedEvents() throws {
        let page = try JSONDecoder().decode(EventPageDTO.self, from: Data(Fixture.text("saved_events").utf8))
        #expect(page.items.isEmpty)
        #expect(page.limit == 100)
    }

    @Test("search_workshop: 2 results, best match first")
    func search() throws {
        let results = try decodeEvents(Fixture.text("search_workshop"))
        #expect(results.map(\.id) == [Fixture.designSummitId, Fixture.learningHabitsId])
    }

    // MARK: - Tickets

    // createdAt has MICROseconds ("…50.739074Z"): the date parser must accept them.
    @Test("tickets_upcoming: a REGISTERED ticket carrying its event; fractional-second dates")
    func ticketsUpcoming() throws {
        let dtos = try JSONDecoder().decode([TicketDTO].self, from: Data(Fixture.text("tickets_upcoming").utf8))
        let ticket = TicketMapper.domain(from: try TicketMapper.entity(from: try #require(dtos.first), userName: "Alex Morgan"))

        #expect(ticket.id == Fixture.ticketId)
        #expect(ticket.status == .registered)
        #expect(ticket.isActive)
        #expect(ticket.ticketType == .free)
        #expect(ticket.qrCodeText == "ken3gcLn6WHjx-McoqPtaw")
        #expect(ticket.eventId == Fixture.androidBuildersId)
        #expect(ticket.eventTitle == "Android Builders Connect")
        #expect(ticket.eventStart == Self.date("2026-11-25T18:00:00Z"))
        #expect(ticket.eventEnd == Self.date("2026-11-25T21:00:00Z"))
        #expect(ticket.eventLocation == EventLocation(isOnline: false, venue: "Innovation Hub", city: "San Francisco"))
        #expect(!ticket.isEventCancelled)
        let created = Self.date("2026-11-24T20:59:50Z").addingTimeInterval(0.739074)
        #expect(abs(ticket.createdAt.timeIntervalSince(created)) < 0.001)
    }

    @Test("ticket_cancelled: CANCELLED is not active")
    func ticketCancelled() throws {
        let dto = try JSONDecoder().decode(TicketDTO.self, from: Data(Fixture.text("ticket_cancelled").utf8))
        let ticket = TicketMapper.domain(from: try TicketMapper.entity(from: dto, userName: ""))

        #expect(ticket.status == .cancelled)
        #expect(ticket.isActive == false)
    }

    // The ORGANIZER cancelled the event: the ticket is void though still "REGISTERED".
    @Test("A ticket whose event was cancelled is not active")
    func eventCancelled() throws {
        var ticket = (Fixture.object("tickets_upcoming") as! [[String: Any]])[0]
        var event = ticket["event"] as! [String: Any]
        event["status"] = "CANCELLED"
        event["cancellationReason"] = "Venue unavailable."
        ticket["event"] = event
        let dto = try JSONDecoder().decode(TicketDTO.self, from: Data(Fixture.text(of: ticket).utf8))
        let domain = TicketMapper.domain(from: try TicketMapper.entity(from: dto, userName: ""))

        #expect(domain.status == .registered)
        #expect(domain.isEventCancelled)
        #expect(domain.isActive == false)
    }

    @Test("tickets_past: an empty list decodes")
    func ticketsPast() throws {
        #expect(try JSONDecoder().decode([TicketDTO].self, from: Data(Fixture.text("tickets_past").utf8)).isEmpty)
    }

    // MARK: - Errors

    @Test("error_401_login and error_404_event decode as the API's error shape")
    func errors() throws {
        let unauthorized = try JSONDecoder().decode(APIErrorDTO.self, from: Data(Fixture.text("error_401_login").utf8))
        #expect(unauthorized.detail == "Incorrect email or password.")
        #expect(unauthorized.code == "UNAUTHORIZED")
        #expect(unauthorized.requestId != nil)

        let notFound = try JSONDecoder().decode(APIErrorDTO.self, from: Data(Fixture.text("error_404_event").utf8))
        #expect(notFound.code == "NOT_FOUND")
    }

    // MARK: - Phase 9B

    @Test("settings.json decodes; a null city becomes empty on the phone")
    func settingsContract() throws {
        let dto = try JSONDecoder().decode(SettingsDTO.self, from: Data(Fixture.text("settings").utf8))
        #expect(dto.notificationsEnabled)
        #expect(dto.reminderMinutesBefore == 60)
        #expect(dto.preferredCity == nil)
    }

    @Test("notifications.json decodes with its date")
    func notificationsContract() throws {
        let list = try JSONDecoder().decode([SentNotificationDTO].self, from: Data(Fixture.text("notifications").utf8))
        let first = try #require(list.first)
        #expect(first.kind == "RSVP_CONFIRMED")
        #expect((try? APIFormat.date(first.sentAt)) != nil) // microseconds in the timestamp
    }

    @Test("events_page_1.json has a cursor; events_page_2.json ends the list")
    func pagesContract() throws {
        let first = try JSONDecoder().decode(EventPageDTO.self, from: Data(Fixture.text("events_page_1").utf8))
        let second = try JSONDecoder().decode(EventPageDTO.self, from: Data(Fixture.text("events_page_2").utf8))
        #expect(first.items.count == 5)
        #expect(first.nextCursor != nil)
        #expect(second.items.count == 2)
        #expect(second.nextCursor == nil)
        #expect(Set(first.items.map(\.id)).isDisjoint(with: second.items.map(\.id))) // no repeats
    }
}
