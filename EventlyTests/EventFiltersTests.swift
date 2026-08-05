//
//  EventFiltersTests.swift
//  EventlyTests
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation
import Testing
@testable import Evently

@MainActor
@Suite("EventFilters", .serialized)
struct EventFiltersTests {

    private func event(
        category: EventCategory = .technology,
        online: Bool = false,
        price: PriceType = .paid,
        rsvped: Bool = false,
        start: Date = TestSupport.referenceDate
    ) -> Event {
        Event(
            id: "e",
            title: "T",
            description: "D",
            category: category,
            organizer: Organizer(id: "o", name: "N", bio: ""),
            startTime: start,
            endTime: start.addingTimeInterval(3600),
            location: EventLocation(isOnline: online, venue: "V", city: "C"),
            attendeeCount: 1,
            isSaved: false,
            isRsvped: rsvped,
            priceType: price
        )
    }

    @Test("Empty filters match everything")
    func emptyMatchesAll() {
        let filters = EventFilters()
        #expect(!filters.isActive)
        #expect(filters.activeCount == 0)
        #expect(filters.matches(event(), now: TestSupport.referenceDate))
    }

    @Test("Category filter narrows by category")
    func categoryFilter() {
        var filters = EventFilters()
        filters.category = .design
        #expect(filters.isActive)
        #expect(filters.matches(event(category: .design), now: TestSupport.referenceDate))
        #expect(!filters.matches(event(category: .music), now: TestSupport.referenceDate))
    }

    @Test("Price and location filters combine")
    func priceAndLocation() {
        var filters = EventFilters()
        filters.priceType = .free
        filters.isOnline = true
        #expect(filters.activeCount == 2)
        #expect(filters.matches(event(online: true, price: .free), now: TestSupport.referenceDate))
        #expect(!filters.matches(event(online: false, price: .free), now: TestSupport.referenceDate))
        #expect(!filters.matches(event(online: true, price: .paid), now: TestSupport.referenceDate))
    }

    @Test("RSVP status filter")
    func rsvpFilter() {
        var filters = EventFilters()
        filters.rsvpStatus = .going
        #expect(filters.matches(event(rsvped: true), now: TestSupport.referenceDate))
        #expect(!filters.matches(event(rsvped: false), now: TestSupport.referenceDate))

        filters.rsvpStatus = .notGoing
        #expect(filters.matches(event(rsvped: false), now: TestSupport.referenceDate))
        #expect(!filters.matches(event(rsvped: true), now: TestSupport.referenceDate))
    }

    @Test("Date range: today matches same day only")
    func dateToday() {
        var filters = EventFilters()
        filters.dateRange = .today
        let now = TestSupport.referenceDate
        #expect(filters.matches(event(start: now.addingTimeInterval(3600)), now: now))
        #expect(!filters.matches(event(start: now.addingTimeInterval(3 * 86_400)), now: now))
    }
}
