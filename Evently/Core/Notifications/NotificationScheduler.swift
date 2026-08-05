//
//  NotificationScheduler.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Authorization state for local notifications, decoupled from `UNAuthorizationStatus`.
enum NotificationAuthorizationStatus: Sendable, Equatable {
    case notDetermined
    case authorized
    case denied
}

/// A one-off reminder to fire before an event starts.
struct EventReminder: Equatable, Sendable {
    let eventId: String
    let title: String
    let body: String
    let fireDate: Date
}

/// An immediate confirmation shown right after a successful RSVP.
struct RsvpConfirmation: Equatable, Sendable {
    let eventId: String
    let title: String
    let ticketType: String
}

/// Abstraction over local-notification scheduling.
///
/// Keeping the UI/data layers behind this protocol (rather than calling
/// `UNUserNotificationCenter` directly) means the reminder *logic* — when to
/// schedule, when to skip — can be unit-tested with a fake, and a different
/// backend could replace `UserNotifications` without touching callers.
protocol NotificationScheduler {
    func authorizationStatus() async -> NotificationAuthorizationStatus
    @discardableResult
    func requestAuthorization() async -> Bool

    func scheduleEventReminder(_ reminder: EventReminder) async
    func cancelEventReminder(eventId: String) async

    func sendRsvpConfirmation(_ confirmation: RsvpConfirmation) async

    func scheduleDailySummary(hour: Int, minute: Int) async
    func cancelDailySummary() async

    /// Event ids that currently have a pending reminder.
    func pendingReminderEventIds() async -> [String]
}

/// Shared notification identifier conventions.
enum NotificationID {
    static let dailySummary = "evently.daily-summary"
    static func eventReminder(_ eventId: String) -> String { "evently.event-reminder.\(eventId)" }
    static func rsvpConfirmation(_ eventId: String) -> String { "evently.rsvp-confirmation.\(eventId)" }

    static func eventId(fromReminder identifier: String) -> String? {
        let prefix = "evently.event-reminder."
        guard identifier.hasPrefix(prefix) else { return nil }
        return String(identifier.dropFirst(prefix.count))
    }
}
