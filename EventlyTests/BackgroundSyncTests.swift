//
//  BackgroundSyncTests.swift
//  EventlyTests
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation
import Testing
@testable import Evently

@MainActor
@Suite("Background sync", .serialized)
struct BackgroundSyncTests {

    @Test("Background event sync refreshes events into the store")
    func eventSync() async throws {
        let env = TestSupport.makeEnvironment()
        #expect(try env.eventRepository.upcomingEvents().isEmpty)

        await env.syncEventsInBackground()

        #expect(try env.eventRepository.upcomingEvents().count == 10)
    }

    @Test("Background reminder refresh schedules reminders for saved and RSVP'd events")
    func reminderRefresh() async throws {
        let env = TestSupport.makeEnvironment()
        try await env.eventRepository.refreshEvents()
        try env.savedEventRepository.setSaved(true, eventId: "evt-9")               // future, saved
        _ = try await env.rsvpRepository.rsvp(eventId: "evt-1", userName: "A", ticketType: .vip, note: nil)

        // Clear anything scheduled during the RSVP so we test the refresh alone.
        let scheduler = TestSupport.scheduler(of: env)
        await scheduler.cancelEventReminder(eventId: "evt-1")

        await env.rescheduleRemindersInBackground()

        let ids = Set(scheduler.scheduledReminders.map(\.eventId))
        #expect(ids.contains("evt-1")) // rsvp'd
        #expect(ids.contains("evt-9")) // saved
        #expect(scheduler.dailySummaryScheduled)
    }

    @Test("The fake coordinator records scheduling requests")
    func coordinatorRecords() {
        let coordinator = FakeBackgroundTaskCoordinator()
        coordinator.registerHandlers()
        coordinator.scheduleEventSync()
        coordinator.scheduleReminderRefresh()

        #expect(coordinator.didRegister)
        #expect(coordinator.eventSyncScheduledCount == 1)
        #expect(coordinator.reminderRefreshScheduledCount == 1)
    }
}
