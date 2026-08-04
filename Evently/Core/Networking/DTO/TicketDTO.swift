//
//  TicketDTO.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Wire representation of a ticket returned after a successful RSVP.
struct TicketDTO: Codable, Sendable, Equatable {
    let id: String
    let eventId: String
    let userName: String
    let ticketType: String
    let qrCodeText: String
    let createdAt: Date
}

/// The payload sent to the (fake) API to RSVP for an event.
struct RsvpRequestDTO: Codable, Sendable, Equatable {
    let eventId: String
    let userName: String
    let ticketType: String
    let attendeeNote: String?
}
