//
//  TicketStore.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation
import SwiftData

/// SwiftData access for booked tickets.
@MainActor
final class TicketStore {
    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    func allTickets() throws -> [TicketEntity] {
        let descriptor = FetchDescriptor<TicketEntity>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        return try context.fetch(descriptor)
    }

    func ticket(id: String) throws -> TicketEntity? {
        let descriptor = FetchDescriptor<TicketEntity>(
            predicate: #Predicate { $0.id == id }
        )
        return try context.fetch(descriptor).first
    }

    func tickets(forEvent eventId: String) throws -> [TicketEntity] {
        let descriptor = FetchDescriptor<TicketEntity>(
            predicate: #Predicate { $0.eventId == eventId }
        )
        return try context.fetch(descriptor)
    }

    func insert(_ ticket: TicketEntity) {
        context.insert(ticket)
    }

    /// Phase 9A: a refresh replaces every cached ticket with the server's.
    func deleteAll() throws {
        try context.delete(model: TicketEntity.self)
    }

    func deleteTickets(forEvent eventId: String) throws {
        for ticket in try tickets(forEvent: eventId) {
            context.delete(ticket)
        }
    }

    func save() throws {
        if context.hasChanges { try context.save() }
    }
}
