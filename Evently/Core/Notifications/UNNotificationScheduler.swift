//
//  UNNotificationScheduler.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation
import UserNotifications

/// `NotificationScheduler` backed by `UserNotifications`. This is the only type
/// that talks to `UNUserNotificationCenter`; everything else uses the protocol.
struct UNNotificationScheduler: NotificationScheduler {
    private var center: UNUserNotificationCenter { .current() }

    func authorizationStatus() async -> NotificationAuthorizationStatus {
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .notDetermined: return .notDetermined
        case .denied: return .denied
        default: return .authorized
        }
    }

    @discardableResult
    func requestAuthorization() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    func scheduleEventReminder(_ reminder: EventReminder) async {
        let content = UNMutableNotificationContent()
        content.title = reminder.title
        content.body = reminder.body
        content.sound = .default

        let components = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute],
            from: reminder.fireDate
        )
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let request = UNNotificationRequest(
            identifier: NotificationID.eventReminder(reminder.eventId),
            content: content,
            trigger: trigger
        )
        try? await center.add(request)
    }

    func cancelEventReminder(eventId: String) async {
        center.removePendingNotificationRequests(withIdentifiers: [NotificationID.eventReminder(eventId)])
    }

    func sendRsvpConfirmation(_ confirmation: RsvpConfirmation) async {
        let content = UNMutableNotificationContent()
        content.title = "You're going! 🎟️"
        content.body = "\(confirmation.ticketType) ticket confirmed for \(confirmation.title)."
        content.sound = .default

        // Fire shortly after booking so it reads as a confirmation.
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        let request = UNNotificationRequest(
            identifier: NotificationID.rsvpConfirmation(confirmation.eventId),
            content: content,
            trigger: trigger
        )
        try? await center.add(request)
    }

    func scheduleDailySummary(hour: Int, minute: Int) async {
        let content = UNMutableNotificationContent()
        content.title = "Your day on Evently"
        content.body = "Check today's events and your upcoming tickets."
        content.sound = .default

        var components = DateComponents()
        components.hour = hour
        components.minute = minute
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        let request = UNNotificationRequest(
            identifier: NotificationID.dailySummary,
            content: content,
            trigger: trigger
        )
        try? await center.add(request)
    }

    func cancelDailySummary() async {
        center.removePendingNotificationRequests(withIdentifiers: [NotificationID.dailySummary])
    }

    func pendingReminderEventIds() async -> [String] {
        let requests = await center.pendingNotificationRequests()
        return requests.compactMap { NotificationID.eventId(fromReminder: $0.identifier) }
    }
}
