//
//  ReminderRepositoryLive.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// `ReminderRepository` implementation. All the "should we schedule this?"
/// decisions live here so they can be tested with a fake scheduler.
@MainActor
final class ReminderRepositoryLive: ReminderRepository {
    private let scheduler: any NotificationScheduler
    private let settings: SettingsStore
    private let clock: any Clock

    /// Hour of day (24h) the daily summary fires.
    private let dailySummaryHour = 9

    init(scheduler: any NotificationScheduler, settings: SettingsStore, clock: any Clock) {
        self.scheduler = scheduler
        self.settings = settings
        self.clock = clock
    }

    @discardableResult
    func requestAuthorization() async -> Bool {
        await scheduler.requestAuthorization()
    }

    func isAuthorized() async -> Bool {
        await scheduler.authorizationStatus() == .authorized
    }

    func scheduleReminder(for event: Event) async {
        guard settings.notificationsEnabled else { return }

        let leadMinutes = settings.reminderLead.rawValue
        let fireDate = event.startTime.addingTimeInterval(-Double(leadMinutes) * 60)

        // Don't schedule reminders that would fire in the past.
        guard fireDate > clock.now else {
            await scheduler.cancelEventReminder(eventId: event.id)
            return
        }

        let reminder = EventReminder(
            eventId: event.id,
            title: "Starting soon: \(event.title)",
            body: "\(event.location.displayLabel) · \(RelativeTime.dayAndTime(event.startTime))",
            fireDate: fireDate
        )
        await scheduler.scheduleEventReminder(reminder)
    }

    func cancelReminder(eventId: String) async {
        await scheduler.cancelEventReminder(eventId: eventId)
    }

    func isReminderScheduled(eventId: String) async -> Bool {
        await scheduler.pendingReminderEventIds().contains(eventId)
    }

    func sendConfirmation(event: Event, ticket: Ticket) async {
        guard settings.notificationsEnabled else { return }
        await scheduler.sendRsvpConfirmation(
            RsvpConfirmation(
                eventId: event.id,
                title: event.title,
                ticketType: ticket.ticketType.displayName
            )
        )
    }

    func refreshDailySummary() async {
        if settings.notificationsEnabled {
            await scheduler.scheduleDailySummary(hour: dailySummaryHour, minute: 0)
        } else {
            await scheduler.cancelDailySummary()
        }
    }
}
