//
//  SavedEventRepositoryLive.swift
//  Evently
//
//  Created by BitFuse on 30/07/2026.
//

import Foundation

/// Saved events on the server (Phase 9A). The flag lives on the cached
/// event row (`isSaved`), as on Android: the server sends it with every event.
@MainActor
final class SavedEventRepositoryLive: SavedEventRepository {
    private let api: EventlyAPI
    private let store: EventStore

    init(api: EventlyAPI, store: EventStore) {
        self.api = api
        self.store = store
    }

    func savedEvents() throws -> [Event] {
        try store.savedEvents().map(EventMapper.domain(from:))
    }

    func isSaved(eventId: String) throws -> Bool {
        try store.event(id: eventId)?.isSaved ?? false
    }

    /// Server first; the cached flag changes only after the 204.
    func setSaved(_ isSaved: Bool, eventId: String) async throws {
        if isSaved {
            try await api.saveEvent(id: eventId)
        } else {
            try await api.unsaveEvent(id: eventId)
        }
        guard let event = try store.event(id: eventId) else { return }
        event.isSaved = isSaved
        try store.save()
    }

    /// The server's saved list; events saved on ANOTHER phone appear too.
    func refreshSavedEvents() async throws {
        let page = try await api.savedEvents()
        try EventUpsert.upsert(page.items, into: store)
        let savedIds = Set(page.items.map(\.id))
        for event in try store.savedEvents() where !savedIds.contains(event.id) {
            event.isSaved = false // unsaved elsewhere
        }
        try store.save()
    }
}
