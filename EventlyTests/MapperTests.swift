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

    @Test("Unknown raw category falls back to a safe default")
    func unknownCategoryFallback() {
        let entity = TestSupport.makeEvent(id: "e1")
        entity.categoryRaw = "not-a-real-category"
        let event = EventMapper.domain(from: entity)
        #expect(event.category == .technology)
    }

    @Test("Ticket DTO maps to entity and back to domain")
    func ticketRoundTrip() {
        let dto = TicketDTO(
            id: "t1",
            eventId: "e1",
            userName: "Alex",
            ticketType: TicketType.vip.rawValue,
            qrCodeText: "QR",
            createdAt: TestSupport.referenceDate
        )
        let entity = TicketMapper.entity(from: dto)
        let ticket = TicketMapper.domain(from: entity)

        #expect(ticket.id == "t1")
        #expect(ticket.ticketType == .vip)
        #expect(ticket.qrCodeText == "QR")
    }

    @Test("EventDTO JSON decodes with ISO-8601 dates")
    func dtoDecoding() throws {
        let json = """
        [{
          "id": "e1", "title": "T", "description": "D", "category": "music",
          "organizer": { "id": "o1", "name": "N", "bio": "B", "avatarURL": null, "totalEvents": 1 },
          "startTime": "2026-08-20T16:00:00Z", "endTime": "2026-08-20T18:00:00Z",
          "location": { "isOnline": false, "venue": "V", "city": "C" },
          "bannerURL": null, "attendeeCount": 10, "priceType": "paid", "isFeatured": true
        }]
        """
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let dtos = try decoder.decode([EventDTO].self, from: Data(json.utf8))

        #expect(dtos.count == 1)
        #expect(dtos[0].category == "music")
        #expect(dtos[0].isFeatured)
        #expect(dtos[0].location.city == "C")
    }
}
