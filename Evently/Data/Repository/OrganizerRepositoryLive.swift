//
//  OrganizerRepositoryLive.swift
//  Evently
//
//  Created by BitFuse on 30/07/2026.
//

import Foundation

/// Organizers from the server (Phase 9A).
@MainActor
final class OrganizerRepositoryLive: OrganizerRepository {
    private let api: EventlyAPI
    private let store: EventStore

    init(api: EventlyAPI, store: EventStore) {
        self.api = api
        self.store = store
    }

    /// Always asks the server (before 9A: the cache first, the network only
    /// if missing), for the organizer AND its events at the same time.
    /// Offline, the cached organizer is returned.
    func organizer(id: String) async throws -> Organizer {
        do {
            async let organizerCall = api.organizer(id: id)
            async let eventsCall = api.organizerEvents(id: id)
            let (dto, events) = try await (organizerCall, eventsCall)
            let entity = try store.findOrCreateOrganizer(id: id)
            OrganizerMapper.apply(dto, to: entity)
            try EventUpsert.upsert(events.items, into: store)
            return OrganizerMapper.domain(from: entity)
        } catch AppError.network {
            guard let cached = try store.organizer(id: id), !cached.name.isEmpty else { throw AppError.network }
            return OrganizerMapper.domain(from: cached)
        }
    }

    func events(forOrganizer organizerId: String) throws -> [Event] {
        try store.events(forOrganizer: organizerId).map(EventMapper.domain(from:))
    }
}
