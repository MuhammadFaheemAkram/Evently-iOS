//
//  OrganizerRepositoryLive.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Offline-first `OrganizerRepository`: serves organizers from the store when
/// present, otherwise fetches from the API and caches the result.
@MainActor
final class OrganizerRepositoryLive: OrganizerRepository {
    private let service: any OrganizerService
    private let store: EventStore

    init(service: any OrganizerService, store: EventStore) {
        self.service = service
        self.store = store
    }

    func organizer(id: String) async throws -> Organizer {
        if let cached = try store.organizer(id: id), !cached.name.isEmpty {
            return OrganizerMapper.domain(from: cached)
        }
        let dto = try await service.organizer(id: id)
        let entity = try store.findOrCreateOrganizer(id: id)
        OrganizerMapper.apply(dto, to: entity)
        try store.save()
        return OrganizerMapper.domain(from: entity)
    }

    func events(forOrganizer organizerId: String) throws -> [Event] {
        try store.events(forOrganizer: organizerId).map(EventMapper.domain(from:))
    }
}
