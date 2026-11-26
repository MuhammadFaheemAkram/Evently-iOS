//
//  TicketEntity.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation
import SwiftData

/// SwiftData persistence model for a booked ticket.
@Model
final class TicketEntity {
    @Attribute(.unique) var id: String
    var eventId: String
    var userName: String
    var ticketTypeRaw: String
    var qrCodeText: String
    var createdAt: Date
    // Phase 9A: the ticket's state and a copy of its event.
    var statusRaw: String = "registered"
    var eventTitle: String = ""
    var eventStart: Date = Date.distantPast
    var eventEnd: Date = Date.distantPast
    var eventIsOnline: Bool = false
    var eventVenue: String? = nil
    var eventCity: String? = nil
    var isEventCancelled: Bool = false

    init(
        id: String,
        eventId: String,
        userName: String,
        ticketTypeRaw: String,
        qrCodeText: String,
        createdAt: Date
    ) {
        self.id = id
        self.eventId = eventId
        self.userName = userName
        self.ticketTypeRaw = ticketTypeRaw
        self.qrCodeText = qrCodeText
        self.createdAt = createdAt
    }
}
