//
//  RsvpRepositoryLive.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// `RsvpRepository` that books via the API, stores the resulting ticket, and
/// flips the event's `isRsvped` flag so Tickets and Detail stay consistent.
@MainActor
final class RsvpRepositoryLive: RsvpRepository {
    private let service: any EventService
    private let eventStore: EventStore
    private let ticketStore: TicketStore

    init(service: any EventService, eventStore: EventStore, ticketStore: TicketStore) {
        self.service = service
        self.eventStore = eventStore
        self.ticketStore = ticketStore
    }

    @discardableResult
    func rsvp(eventId: String, userName: String, ticketType: TicketType, note: String?) async throws -> Ticket {
        let request = RsvpRequestDTO(
            eventId: eventId,
            userName: userName,
            ticketType: ticketType.rawValue,
            attendeeNote: note
        )
        let dto = try await service.rsvp(request)

        let ticket = TicketMapper.entity(from: dto)
        ticketStore.insert(ticket)
        if let event = try eventStore.event(id: eventId) {
            event.isRsvped = true
        }
        try ticketStore.save()
        try eventStore.save()

        return TicketMapper.domain(from: ticket)
    }

    func cancelRsvp(eventId: String) async throws {
        try await service.cancelRsvp(eventId: eventId)
        try ticketStore.deleteTickets(forEvent: eventId)
        if let event = try eventStore.event(id: eventId) {
            event.isRsvped = false
        }
        try ticketStore.save()
        try eventStore.save()
    }

    func isRsvped(eventId: String) throws -> Bool {
        try eventStore.event(id: eventId)?.isRsvped ?? false
    }
}
