//
//  ReminderRepositoryTests.swift
//  EventlyTests
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation
import Testing
@testable import Evently

@MainActor
@Suite("ReminderRepository", .serialized)
struct ReminderRepositoryTests {

    private func make(
        notificationsEnabled: Bool = true,
        lead: ReminderLeadTime = .oneHour,
        now: Date = TestSupport.referenceDate
    ) -> (ReminderRepositoryLive, FakeNotificationScheduler) {
        let settings = TestSupport.makeSettingsStore()
        settings.setNotificationsEnabled(notificationsEnabled)
        settings.setReminderLead(lead)
        let scheduler = FakeNotificationScheduler()
        let repo = ReminderRepositoryLive(scheduler: scheduler, settings: settings, clock: FixedClock(now: now))
        return (repo, scheduler)
    }

    private func futureEvent(id: String = "evt-1", start: Date) -> Event {
        Event(
            id: id, title: "iOS Dev Summit", description: "D", category: .technology,
            organizer: Organizer(id: "o", name: "N", bio: ""),
            startTime: start, endTime: start.addingTimeInterval(3600),
            location: EventLocation(isOnline: false, venue: "V", city: "C"),
            attendeeCount: 1, priceType: .paid
        )
    }

    @Test("Schedules a reminder at lead time before a future event")
    func schedulesFuture() async {
        let (repo, scheduler) = make(lead: .oneHour)
        let start = TestSupport.referenceDate.addingTimeInterval(3 * 86_400)
        await repo.scheduleReminder(for: futureEvent(start: start))

        #expect(scheduler.scheduledReminders.count == 1)
        let reminder = scheduler.scheduledReminders[0]
        #expect(reminder.eventId == "evt-1")
        #expect(reminder.fireDate == start.addingTimeInterval(-3600)) // 1h before
    }

    @Test("Does not schedule when notifications are disabled")
    func skipsWhenDisabled() async {
        let (repo, scheduler) = make(notificationsEnabled: false)
        let start = TestSupport.referenceDate.addingTimeInterval(3 * 86_400)
        await repo.scheduleReminder(for: futureEvent(start: start))

        #expect(scheduler.scheduledReminders.isEmpty)
    }

    @Test("Does not schedule a reminder that would fire in the past")
    func skipsPast() async {
        let (repo, scheduler) = make(lead: .oneHour)
        // Event already started relative to `now`.
        let start = TestSupport.referenceDate.addingTimeInterval(-86_400)
        await repo.scheduleReminder(for: futureEvent(start: start))

        #expect(scheduler.scheduledReminders.isEmpty)
    }

    @Test("Cancel removes a scheduled reminder")
    func cancels() async {
        let (repo, scheduler) = make()
        let start = TestSupport.referenceDate.addingTimeInterval(3 * 86_400)
        await repo.scheduleReminder(for: futureEvent(start: start))
        #expect(await repo.isReminderScheduled(eventId: "evt-1"))

        await repo.cancelReminder(eventId: "evt-1")
        #expect(scheduler.scheduledReminders.isEmpty)
        #expect(await repo.isReminderScheduled(eventId: "evt-1") == false)
    }

    @Test("Confirmation is sent only when notifications are enabled")
    func confirmation() async {
        let event = futureEvent(start: TestSupport.referenceDate.addingTimeInterval(86_400))
        let ticket = Ticket(id: "t", eventId: "evt-1", userName: "A", ticketType: .vip, qrCodeText: "Q", createdAt: TestSupport.referenceDate)

        let (repoOn, schedulerOn) = make(notificationsEnabled: true)
        await repoOn.sendConfirmation(event: event, ticket: ticket)
        #expect(schedulerOn.sentConfirmations.count == 1)

        let (repoOff, schedulerOff) = make(notificationsEnabled: false)
        await repoOff.sendConfirmation(event: event, ticket: ticket)
        #expect(schedulerOff.sentConfirmations.isEmpty)
    }

    @Test("Daily summary follows the notifications setting")
    func dailySummary() async {
        let (repoOn, schedulerOn) = make(notificationsEnabled: true)
        await repoOn.refreshDailySummary()
        #expect(schedulerOn.dailySummaryScheduled)

        let (repoOff, schedulerOff) = make(notificationsEnabled: false)
        await repoOff.refreshDailySummary()
        #expect(schedulerOff.dailySummaryScheduled == false)
    }
}
