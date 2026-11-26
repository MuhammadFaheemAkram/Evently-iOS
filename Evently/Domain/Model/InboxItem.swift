//
//  InboxItem.swift
//  Evently
//
//  Created by BitFuse on 27/11/2026.
//

import Foundation

/// Phase 9B: a notification the SERVER sent to this user (booking
/// confirmed, reminder, event cancelled), from `GET /me/notifications`.
///
/// Not the same as the reminders this phone schedules itself
/// (`NotificationScheduler`): those never reach the server.
struct InboxItem: Identifiable, Equatable, Sendable {
    let id: String
    /// RSVP_CONFIRMED, EVENT_REMINDER, EVENT_CANCELLED, or a newer kind.
    let kind: String
    let eventId: String
    let title: String
    let body: String
    let sentAt: Date

    /// The small label above the title. Unknown kinds still show.
    var kindLabel: String {
        switch kind {
        case "RSVP_CONFIRMED": return "Booking"
        case "EVENT_REMINDER": return "Reminder"
        case "EVENT_CANCELLED": return "Cancelled"
        default: return "Update" // a kind this app version doesn't know yet
        }
    }
}
