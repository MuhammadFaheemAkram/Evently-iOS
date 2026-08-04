//
//  SearchRepositoryLive.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// `SearchRepository` that queries the API, persists matches offline (so their
/// saved/RSVP state is correct and cached), and records recent terms.
@MainActor
final class SearchRepositoryLive: SearchRepository {
    private let service: any EventService
    private let store: EventStore
    private let recentSearchStore: RecentSearchStore
    private let clock: any Clock

    init(
        service: any EventService,
        store: EventStore,
        recentSearchStore: RecentSearchStore,
        clock: any Clock
    ) {
        self.service = service
        self.store = store
        self.recentSearchStore = recentSearchStore
        self.clock = clock
    }

    func search(query: String) async throws -> [Event] {
        let dtos = try await service.searchEvents(query: query)
        try EventUpsert.upsert(dtos, into: store)
        // Read the matched events back from the store so flags are authoritative.
        let ids = Set(dtos.map(\.id))
        return try store.allEvents()
            .filter { ids.contains($0.id) }
            .map(EventMapper.domain(from:))
    }

    func recentSearches() throws -> [String] {
        try recentSearchStore.recentSearches().map(\.query)
    }

    func addRecentSearch(_ query: String) throws {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        try recentSearchStore.add(query: trimmed, at: clock.now)
        try recentSearchStore.save()
    }

    func clearRecentSearches() throws {
        try recentSearchStore.clear()
        try recentSearchStore.save()
    }
}
