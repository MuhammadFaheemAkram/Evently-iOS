//
//  TicketRepositoryLive.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Fully-offline `TicketRepository` reading booked tickets from SwiftData.
@MainActor
final class TicketRepositoryLive: TicketRepository {
    private let store: TicketStore

    init(store: TicketStore) {
        self.store = store
    }

    func tickets() throws -> [Ticket] {
        try store.allTickets().map(TicketMapper.domain(from:))
    }

    func ticket(id: String) throws -> Ticket? {
        try store.ticket(id: id).map(TicketMapper.domain(from:))
    }

    func tickets(forEvent eventId: String) throws -> [Ticket] {
        try store.tickets(forEvent: eventId).map(TicketMapper.domain(from:))
    }
}
