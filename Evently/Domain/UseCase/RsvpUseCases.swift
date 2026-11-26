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
    func callAsFunction(eventId: String, ticketOptionId: String, note: String?, idempotencyKey: String) async throws -> Ticket {
        try await repository.rsvp(eventId: eventId, ticketOptionId: ticketOptionId, note: note, idempotencyKey: idempotencyKey)
    }
}

/// Cancel an RSVP: removes the ticket and clears the event's RSVP flag.
@MainActor
struct CancelRsvpUseCase {
    let repository: any RsvpRepository
    /// Phase 9A: by TICKET id (an event can have a cancelled and a new ticket).
    func callAsFunction(ticketId: String) async throws {
        try await repository.cancelTicket(id: ticketId)
    }
}
