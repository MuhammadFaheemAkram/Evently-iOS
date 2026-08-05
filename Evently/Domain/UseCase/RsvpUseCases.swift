//
//  RsvpUseCases.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Book an RSVP for an event, producing a ticket and flagging the event.
@MainActor
struct RsvpEventUseCase {
    let repository: any RsvpRepository
    @discardableResult
    func callAsFunction(eventId: String, userName: String, ticketType: TicketType, note: String?) async throws -> Ticket {
        try await repository.rsvp(eventId: eventId, userName: userName, ticketType: ticketType, note: note)
    }
}

/// Cancel an RSVP: removes the ticket and clears the event's RSVP flag.
@MainActor
struct CancelRsvpUseCase {
    let repository: any RsvpRepository
    func callAsFunction(eventId: String) async throws {
        try await repository.cancelRsvp(eventId: eventId)
    }
}
