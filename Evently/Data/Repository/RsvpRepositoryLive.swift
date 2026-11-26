//
//  RsvpRepositoryLive.swift
//  Evently
//
//  Created by BitFuse on 30/07/2026.
//

import Foundation

/// Booking and cancelling on the server (Phase 9A).
@MainActor
final class RsvpRepositoryLive: RsvpRepository {
    private let api: EventlyAPI
    private let eventStore: EventStore
    private let ticketStore: TicketStore
    private let profileStore: ProfileStore

    init(api: EventlyAPI, eventStore: EventStore, ticketStore: TicketStore, profileStore: ProfileStore) {
        self.api = api
        self.eventStore = eventStore
        self.ticketStore = ticketStore
        self.profileStore = profileStore
    }

    /// 409s come back with the server's own sentence: SOLD_OUT,
    /// ALREADY_REGISTERED, REGISTRATION_CLOSED.
    @discardableResult
    func rsvp(eventId: String, ticketOptionId: String, note: String?, idempotencyKey: String) async throws -> Ticket {
        let dto = try await api.rsvp(
            eventId: eventId,
            RsvpRequestDTO(ticketTypeId: ticketOptionId, attendeeNote: note),
            idempotencyKey: idempotencyKey
        )
        let ticket = try store(dto)
        if let event = try eventStore.event(id: eventId) {
            event.isRsvped = true
        }
        try eventStore.save()
        return ticket
    }

    func cancelTicket(id: String) async throws {
        let dto = try await api.cancelTicket(id: id)
        try store(dto) // now CANCELLED: it stays in the list, marked
        if let event = try eventStore.event(id: dto.event.id) {
            event.isRsvped = false
        }
        try eventStore.save()
    }

    func isRsvped(eventId: String) throws -> Bool {
        try eventStore.event(id: eventId)?.isRsvped ?? false
    }

    @discardableResult
    private func store(_ dto: TicketDTO) throws -> Ticket {
        let entity: TicketEntity
        if let existing = try ticketStore.ticket(id: dto.id) {
            try TicketMapper.apply(dto, to: existing)
            entity = existing
        } else {
            entity = try TicketMapper.entity(from: dto, userName: (try? profileStore.profile()?.name) ?? "")
            ticketStore.insert(entity)
        }
        try ticketStore.save()
        return TicketMapper.domain(from: entity)
    }
}
