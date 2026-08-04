//
//  BookingRepositories.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Handles RSVP booking and cancellation, keeping the event's `isRsvped` flag
/// and the user's tickets in sync.
protocol RsvpRepository {
    @discardableResult
    func rsvp(eventId: String, userName: String, ticketType: TicketType, note: String?) async throws -> Ticket
    func cancelRsvp(eventId: String) async throws
    func isRsvped(eventId: String) throws -> Bool
}

/// Reads the user's booked tickets from the offline store.
protocol TicketRepository {
    func tickets() throws -> [Ticket]
    func ticket(id: String) throws -> Ticket?
    func tickets(forEvent eventId: String) throws -> [Ticket]
}
