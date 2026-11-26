//
//  BookingRepositories.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Handles RSVP booking and cancellation, keeping the event's `isRsvped` flag
/// and the user's tickets in sync.
protocol RsvpRepository: Sendable {
    @discardableResult
    /// Phase 9A: books the event's ticket type `ticketOptionId`. The SAME
    /// `idempotencyKey` on a retry returns the same ticket instead of a second.
    func rsvp(eventId: String, ticketOptionId: String, note: String?, idempotencyKey: String) async throws -> Ticket
    /// Phase 9A: cancels by TICKET id (`POST /me/tickets/{id}/cancel`).
    func cancelTicket(id: String) async throws
    func isRsvped(eventId: String) throws -> Bool
}

/// Reads the user's booked tickets from the offline store.
protocol TicketRepository: Sendable {
    func tickets() throws -> [Ticket]
    func ticket(id: String) throws -> Ticket?
    func tickets(forEvent eventId: String) throws -> [Ticket]
    /// Phase 9A: `GET /me/tickets?when=upcoming` and `past`, into the cache.
    func refreshTickets() async throws
}
