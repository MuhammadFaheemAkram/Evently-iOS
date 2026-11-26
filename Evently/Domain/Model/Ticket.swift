//
//  Ticket.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// A booking produced when a user RSVPs. `qrCodeText` is the payload a QR view
/// renders on the Tickets screen (a placeholder in this app).
struct Ticket: Identifiable, Sendable, Equatable, Hashable {
    let id: String
    let eventId: String
    let userName: String
    let ticketType: TicketType
    /// The ticket's code from the server, shown as the QR code.
    let qrCodeText: String
    let createdAt: Date
    // Phase 9A: a ticket from the server carries its event and its state, so
    // the Tickets screen no longer depends on the event still being cached
    // (before, a past event's ticket could lose its title).
    let status: TicketStatus
    let eventTitle: String
    let eventStart: Date
    let eventEnd: Date
    let eventLocation: EventLocation
    /// The organizer cancelled the EVENT (the ticket is then void too).
    let isEventCancelled: Bool

    init(
        id: String,
        eventId: String,
        userName: String,
        ticketType: TicketType,
        qrCodeText: String,
        createdAt: Date,
        status: TicketStatus = .registered,
        eventTitle: String = "",
        eventStart: Date = .distantPast,
        eventEnd: Date = .distantPast,
        eventLocation: EventLocation = EventLocation(isOnline: false),
        isEventCancelled: Bool = false
    ) {
        self.id = id
        self.eventId = eventId
        self.userName = userName
        self.ticketType = ticketType
        self.qrCodeText = qrCodeText
        self.createdAt = createdAt
        self.status = status
        self.eventTitle = eventTitle
        self.eventStart = eventStart
        self.eventEnd = eventEnd
        self.eventLocation = eventLocation
        self.isEventCancelled = isEventCancelled
    }

    /// Still a valid ticket (not cancelled by the user or the organizer).
    var isActive: Bool { status != .cancelled && !isEventCancelled }
}
