//
//  Fakes.swift
//  EventlyTests
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation
@testable import Evently

/// Records notification scheduling instead of touching `UserNotifications`, so
/// reminder policy can be asserted deterministically.
@MainActor
final class FakeNotificationScheduler: NotificationScheduler {
    var authorization: NotificationAuthorizationStatus = .authorized
    private(set) var authorizationRequested = false
    private(set) var scheduledReminders: [EventReminder] = []
    private(set) var sentConfirmations: [RsvpConfirmation] = []
    private(set) var dailySummaryScheduled = false

    func authorizationStatus() async -> NotificationAuthorizationStatus { authorization }

    @discardableResult
    func requestAuthorization() async -> Bool {
        authorizationRequested = true
        authorization = .authorized
        return true
    }

    func scheduleEventReminder(_ reminder: EventReminder) async {
        scheduledReminders.removeAll { $0.eventId == reminder.eventId }
        scheduledReminders.append(reminder)
    }

    func cancelEventReminder(eventId: String) async {
        scheduledReminders.removeAll { $0.eventId == eventId }
    }

    func sendRsvpConfirmation(_ confirmation: RsvpConfirmation) async {
        sentConfirmations.append(confirmation)
    }

    func scheduleDailySummary(hour: Int, minute: Int) async { dailySummaryScheduled = true }
    func cancelDailySummary() async { dailySummaryScheduled = false }

    func pendingReminderEventIds() async -> [String] { scheduledReminders.map(\.eventId) }
}

/// Records background scheduling instead of touching `BGTaskScheduler`.
@MainActor
final class FakeBackgroundTaskCoordinator: BackgroundTaskCoordinator {
    private(set) var didRegister = false
    private(set) var eventSyncScheduledCount = 0
    private(set) var reminderRefreshScheduledCount = 0

    func registerHandlers() { didRegister = true }
    func scheduleEventSync() { eventSyncScheduledCount += 1 }
    func scheduleReminderRefresh() { reminderRefreshScheduledCount += 1 }
}
