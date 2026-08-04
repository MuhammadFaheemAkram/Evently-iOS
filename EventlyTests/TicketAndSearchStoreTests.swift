//
//  TicketAndSearchStoreTests.swift
//  EventlyTests
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation
import Testing
@testable import Evently

@MainActor
@Suite("TicketStore", .serialized)
struct TicketStoreTests {

    private func makeTicket(id: String, eventId: String) -> TicketEntity {
        TicketEntity(
            id: id,
            eventId: eventId,
            userName: "Alex",
            ticketTypeRaw: TicketType.standard.rawValue,
            qrCodeText: "QR-\(id)",
            createdAt: TestSupport.referenceDate
        )
    }

    @Test("Insert and fetch tickets")
    func insertAndFetch() throws {
        let store = TicketStore(context: TestSupport.makeContext())
        store.insert(makeTicket(id: "t1", eventId: "e1"))
        store.insert(makeTicket(id: "t2", eventId: "e2"))
        try store.save()

        #expect(try store.allTickets().count == 2)
        #expect(try store.tickets(forEvent: "e1").map(\.id) == ["t1"])
    }

    @Test("Delete tickets for an event")
    func deleteForEvent() throws {
        let store = TicketStore(context: TestSupport.makeContext())
        store.insert(makeTicket(id: "t1", eventId: "e1"))
        store.insert(makeTicket(id: "t2", eventId: "e1"))
        store.insert(makeTicket(id: "t3", eventId: "e2"))
        try store.save()

        try store.deleteTickets(forEvent: "e1")
        try store.save()

        #expect(try store.allTickets().map(\.id) == ["t3"])
    }
}

@MainActor
@Suite("RecentSearchStore", .serialized)
struct RecentSearchStoreTests {

    @Test("Adding the same query twice does not duplicate it")
    func dedupe() throws {
        let store = RecentSearchStore(context: TestSupport.makeContext())
        try store.add(query: "swift", at: TestSupport.referenceDate)
        try store.add(query: "swift", at: TestSupport.referenceDate.addingTimeInterval(60))
        try store.save()

        #expect(try store.recentSearches().count == 1)
    }

    @Test("Recent searches are most-recent-first")
    func ordering() throws {
        let store = RecentSearchStore(context: TestSupport.makeContext())
        try store.add(query: "old", at: TestSupport.referenceDate)
        try store.add(query: "new", at: TestSupport.referenceDate.addingTimeInterval(100))
        try store.save()

        #expect(try store.recentSearches().map(\.query) == ["new", "old"])
    }

    @Test("Clear removes all recent searches")
    func clear() throws {
        let store = RecentSearchStore(context: TestSupport.makeContext())
        try store.add(query: "a", at: TestSupport.referenceDate)
        try store.save()

        try store.clear()
        try store.save()

        #expect(try store.recentSearches().isEmpty)
    }
}

@MainActor
@Suite("ScheduleStore", .serialized)
struct ScheduleStoreTests {

    @Test("Bookmark toggle persists on a session")
    func bookmarkPersists() throws {
        let store = ScheduleStore(context: TestSupport.makeContext())
        let session = try store.findOrCreateSession(id: "s1")
        session.eventId = "e1"
        session.title = "Keynote"
        try store.save()

        try #require(try store.session(id: "s1")).isBookmarked = true
        try store.save()

        #expect(try store.session(id: "s1")?.isBookmarked == true)
        #expect(try store.sessions(forEvent: "e1").count == 1)
    }
}
