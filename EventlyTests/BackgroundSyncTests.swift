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

    // Phase 9A: the background sync downloads from the (fake) API; the
    // recorded upcoming list has 7 events.
    @Test("Background event sync refreshes events into the store")
    func eventSync() async throws {
        let env = TestSupport.makeEnvironment()
        #expect(try env.eventRepository.upcomingEvents().isEmpty)

        await env.syncEventsInBackground()

        #expect(try env.eventRepository.upcomingEvents().count == 7)
    }

    // Reminders must survive a reboot/reinstall: the refresh re-creates them
    // from what's cached as saved or RSVP'd.
    @Test("Background reminder refresh schedules reminders for saved and RSVP'd events")
    func reminderRefresh() async throws {
        let env = TestSupport.makeEnvironment()
        try await env.eventRepository.refreshEvents()
        try await env.savedEventRepository.setSaved(true, eventId: Fixture.composeClinicId)   // future, saved
        _ = try await env.rsvpRepository.rsvp(
            eventId: Fixture.designSummitId, ticketOptionId: Fixture.vipOptionId, note: nil, idempotencyKey: "key-background-1"
        )

        // Clear anything scheduled during the RSVP so we test the refresh alone.
        let scheduler = TestSupport.scheduler(of: env)
        await scheduler.cancelEventReminder(eventId: Fixture.designSummitId)

        await env.rescheduleRemindersInBackground()

        let ids = Set(scheduler.scheduledReminders.map(\.eventId))
        #expect(ids.contains(Fixture.designSummitId)) // rsvp'd
        #expect(ids.contains(Fixture.composeClinicId)) // saved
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
