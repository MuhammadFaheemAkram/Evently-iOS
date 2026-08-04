//
//  SavedEventRepositoryLive.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Fully-offline `SavedEventRepository` backed by the `isSaved` flag on
/// `EventEntity`.
@MainActor
final class SavedEventRepositoryLive: SavedEventRepository {
    private let store: EventStore

    init(store: EventStore) {
        self.store = store
    }

    func savedEvents() throws -> [Event] {
        try store.savedEvents().map(EventMapper.domain(from:))
    }

    func isSaved(eventId: String) throws -> Bool {
        try store.event(id: eventId)?.isSaved ?? false
    }

    func setSaved(_ isSaved: Bool, eventId: String) throws {
        guard let event = try store.event(id: eventId) else { throw AppError.notFound }
        event.isSaved = isSaved
        try store.save()
    }
}
