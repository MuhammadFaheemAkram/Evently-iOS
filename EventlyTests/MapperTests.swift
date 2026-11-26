//
//  MapperTests.swift
//  EventlyTests
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation
import Testing
@testable import Evently

@MainActor
@Suite("Mappers", .serialized)
struct MapperTests {

    @Test("Event entity maps to domain with location and organizer")
    func eventEntityToDomain() throws {
        let store = EventStore(context: TestSupport.makeContext())
        let organizer = try store.findOrCreateOrganizer(id: "org-1")
        organizer.name = "TechForward"
        organizer.totalEvents = 3

        let entity = TestSupport.makeEvent(id: "e1", title: "iOS Summit", isSaved: true)
        entity.isOnline = false
        entity.venue = "Moscone"
        entity.city = "San Francisco"
        entity.organizer = organizer
        store.insert(entity)
        try store.save()

        let event = EventMapper.domain(from: entity)
        #expect(event.title == "iOS Summit")
        #expect(event.isSaved)
        #expect(event.organizer.name == "TechForward")
        #expect(event.location.displayLabel == "Moscone · San Francisco")
    }

    // A cached row with a category this version doesn't know (written by a
    // newer app, say) must still show: it falls back to Community.
    @Test("Unknown raw category falls back to a safe default")
    func unknownCategoryFallback() {
        let entity = TestSupport.makeEvent(id: "e1")
        entity.categoryRaw = "not-a-real-category"
        let event = EventMapper.domain(from: entity)
        #expect(event.category == .community)
    }

    // Phase 9A: a ticket is the server's JSON → SwiftData row → domain value.
    @Test("Ticket JSON maps to entity and back to domain")
    func ticketRoundTrip() throws {
        let dtos = try JSONDecoder().decode([TicketDTO].self, from: Data(Fixture.text("tickets_upcoming").utf8))
        let entity = try TicketMapper.entity(from: try #require(dtos.first), userName: "Alex Morgan")
        let ticket = TicketMapper.domain(from: entity)

        #expect(ticket.id == Fixture.ticketId)
        #expect(ticket.eventId == Fixture.androidBuildersId)
        #expect(ticket.ticketType == .free)
        #expect(ticket.qrCodeText == "ken3gcLn6WHjx-McoqPtaw")
        #expect(ticket.userName == "Alex Morgan")
        #expect(ticket.status == .registered)
        #expect(ticket.isActive)
    }

    // The list JSON the app reads most often, decoded with the app's own DTO.
    @Test("Event list JSON decodes with ISO-8601 dates")
    func dtoDecoding() throws {
        let page = try JSONDecoder().decode(EventPageDTO.self, from: Data(Fixture.text("events_page").utf8))

        #expect(page.items.count == 7)
        #expect(page.nextCursor == nil)
        let summit = page.items[0]
        #expect(summit.category == "DESIGN")
        #expect(summit.isFeatured == true)
        #expect(summit.city == "San Francisco")
        #expect(try APIFormat.date(summit.startsAt) == ISO8601DateFormatter().date(from: "2026-11-27T18:00:00Z"))
    }
}
