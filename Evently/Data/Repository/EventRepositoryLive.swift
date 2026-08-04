//
//  EventRepositoryLive.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Offline-first `EventRepository`: the API refreshes the SwiftData store, and
/// every read is served from the store so the app works without a connection.
@MainActor
final class EventRepositoryLive: EventRepository {
    private let service: any EventService
    private let store: EventStore

    init(service: any EventService, store: EventStore) {
        self.service = service
        self.store = store
    }

    func refreshEvents() async throws {
        // `upcomingEvents()` returns the full catalog (with `isFeatured` flags),
        // so one call keeps both featured and upcoming lists in sync.
        let dtos = try await service.upcomingEvents()
        try EventUpsert.upsert(dtos, into: store)
    }

    func featuredEvents() throws -> [Event] {
        try store.featuredEvents().map(EventMapper.domain(from:))
    }

    func upcomingEvents() throws -> [Event] {
        try store.allEvents().map(EventMapper.domain(from:))
    }

    func events(in category: EventCategory) throws -> [Event] {
        try store.events(inCategory: category.rawValue).map(EventMapper.domain(from:))
    }

    func event(id: String) throws -> Event? {
        try store.event(id: id).map(EventMapper.domain(from:))
    }

    @discardableResult
    func refreshEventDetail(id: String) async throws -> Event {
        let dto = try await service.eventDetail(id: id)
        try EventUpsert.upsert([dto], into: store)
        guard let event = try event(id: id) else { throw AppError.notFound }
        return event
    }
}
