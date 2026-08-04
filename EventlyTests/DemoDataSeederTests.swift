//
//  DemoDataSeederTests.swift
//  EventlyTests
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation
import Testing
@testable import Evently

@MainActor
@Suite("DemoDataSeeder", .serialized)
struct DemoDataSeederTests {

    private func makeSeeder() -> (DemoDataSeeder, EventStore, ScheduleStore, ProfileStore) {
        let ctx = TestSupport.makeContext()
        let eventStore = EventStore(context: ctx)
        let scheduleStore = ScheduleStore(context: ctx)
        let profileStore = ProfileStore(context: ctx)
        let seeder = DemoDataSeeder(
            eventStore: eventStore,
            scheduleStore: scheduleStore,
            profileStore: profileStore
        )
        return (seeder, eventStore, scheduleStore, profileStore)
    }

    @Test("Seeding populates events, schedule, and a profile")
    func seedPopulates() throws {
        let (seeder, eventStore, scheduleStore, profileStore) = makeSeeder()
        try seeder.seedIfNeeded()

        #expect(try eventStore.count() == 10)
        #expect(try eventStore.organizer(id: "org-1")?.name == "TechForward")
        #expect(try scheduleStore.sessions(forEvent: "evt-1").count == 4)
        #expect(try profileStore.profile() != nil)
    }

    @Test("Seeding is idempotent — a second run does not duplicate data")
    func seedIdempotent() throws {
        let (seeder, eventStore, _, _) = makeSeeder()
        try seeder.seedIfNeeded()
        try seeder.seedIfNeeded()

        #expect(try eventStore.count() == 10)
    }

    @Test("Preview environment comes pre-seeded")
    func previewSeeded() throws {
        let env = AppEnvironment.preview()
        #expect(try env.eventRepository.upcomingEvents().count == 10)
    }
}
