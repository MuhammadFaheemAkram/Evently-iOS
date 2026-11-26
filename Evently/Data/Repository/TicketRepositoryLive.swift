//
//  TicketRepositoryLive.swift
//  Evently
//
//  Created by BitFuse on 30/07/2026.
//

import Foundation

/// The user's tickets from the server, cached (Phase 9A).
@MainActor
final class TicketRepositoryLive: TicketRepository {
    private let api: EventlyAPI
    private let store: TicketStore
    private let profileStore: ProfileStore

    init(api: EventlyAPI, store: TicketStore, profileStore: ProfileStore) {
        self.api = api
        self.store = store
        self.profileStore = profileStore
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

    /// Upcoming and past at the same time; together they replace the cache.
    func refreshTickets() async throws {
        async let upcoming = api.tickets(when: "upcoming")
        async let past = api.tickets(when: "past")
        let all = try await upcoming + past
        let userName = (try? profileStore.profile()?.name) ?? ""
        let entities = try all.map { try TicketMapper.entity(from: $0, userName: userName) }
        try store.deleteAll()
        for entity in entities { store.insert(entity) }
        try store.save()
    }
}
