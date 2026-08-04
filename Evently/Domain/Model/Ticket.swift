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
    let qrCodeText: String
    let createdAt: Date

    init(
        id: String,
        eventId: String,
        userName: String,
        ticketType: TicketType,
        qrCodeText: String,
        createdAt: Date
    ) {
        self.id = id
        self.eventId = eventId
        self.userName = userName
        self.ticketType = ticketType
        self.qrCodeText = qrCodeText
        self.createdAt = createdAt
    }
}
