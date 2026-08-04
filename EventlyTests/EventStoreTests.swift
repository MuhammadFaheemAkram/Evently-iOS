//
//  EventStoreTests.swift
//  EventlyTests
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation
import Testing
@testable import Evently

@MainActor
@Suite("EventStore", .serialized)
struct EventStoreTests {

    @Test("Inserted events can be read back")
    func insertAndRead() throws {
        let store = EventStore(context: TestSupport.makeContext())
        store.insert(TestSupport.makeEvent(id: "e1"))
        store.insert(TestSupport.makeEvent(id: "e2"))
        try store.save()

        #expect(try store.count() == 2)
        #expect(try store.event(id: "e1") != nil)
        #expect(try store.event(id: "missing") == nil)
    }

    @Test("Unique id prevents duplicate events")
    func uniqueId() throws {
        let store = EventStore(context: TestSupport.makeContext())
        let a = try store.findOrCreateEvent(id: "dup")
        a.title = "First"
        try store.save()
        let b = try store.findOrCreateEvent(id: "dup")

        #expect(a === b)
        #expect(try store.count() == 1)
    }

    @Test("Featured filter returns only featured events")
    func featuredFilter() throws {
        let store = EventStore(context: TestSupport.makeContext())
        store.insert(TestSupport.makeEvent(id: "f1", isFeatured: true))
        store.insert(TestSupport.makeEvent(id: "n1", isFeatured: false))
        try store.save()

        let featured = try store.featuredEvents()
        #expect(featured.count == 1)
        #expect(featured.first?.id == "f1")
    }

    @Test("Category filter returns matching events")
    func categoryFilter() throws {
        let store = EventStore(context: TestSupport.makeContext())
        store.insert(TestSupport.makeEvent(id: "d1", category: .design))
        store.insert(TestSupport.makeEvent(id: "t1", category: .technology))
        try store.save()

        let design = try store.events(inCategory: EventCategory.design.rawValue)
        #expect(design.map(\.id) == ["d1"])
    }

    @Test("Events sort by start time ascending")
    func sortOrder() throws {
        let store = EventStore(context: TestSupport.makeContext())
        let base = TestSupport.referenceDate
        store.insert(TestSupport.makeEvent(id: "late", start: base.addingTimeInterval(10_000)))
        store.insert(TestSupport.makeEvent(id: "early", start: base))
        try store.save()

        #expect(try store.allEvents().map(\.id) == ["early", "late"])
    }
}
