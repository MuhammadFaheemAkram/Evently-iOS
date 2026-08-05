//
//  ReminderRepository.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Owns the *policy* for reminders: whether to schedule (based on the user's
/// notification settings, authorization, and whether the event is still in the
/// future), and delegates the actual scheduling to a `NotificationScheduler`.
///
/// This is the layer the reminder-scheduling tests exercise with a fake
/// scheduler and a fixed clock.
protocol ReminderRepository {
    @discardableResult
    func requestAuthorization() async -> Bool
    func isAuthorized() async -> Bool

    /// Schedule (or refresh) a reminder for the event, honoring settings.
    func scheduleReminder(for event: Event) async
    func cancelReminder(eventId: String) async
    func isReminderScheduled(eventId: String) async -> Bool

    /// Send an immediate RSVP confirmation (if notifications are enabled).
    func sendConfirmation(event: Event, ticket: Ticket) async

    /// Schedule or cancel the daily summary to match the current settings.
    func refreshDailySummary() async
}
