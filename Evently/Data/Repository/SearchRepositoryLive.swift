//
//  SearchRepositoryLive.swift
//  Evently
//
//  Created by BitFuse on 30/07/2026.
//

import Foundation

/// Search on the server (Phase 9A): PostgreSQL full-text search, so
/// "workshops" also finds "Workshop". Offline, it falls back to matching the
/// cached events on the phone, as the Android app does.
@MainActor
final class SearchRepositoryLive: SearchRepository {
    private let api: EventlyAPI
    private let store: EventStore
    private let recentSearchStore: RecentSearchStore
    private let clock: any Clock

    init(api: EventlyAPI, store: EventStore, recentSearchStore: RecentSearchStore, clock: any Clock) {
        self.api = api
        self.store = store
        self.recentSearchStore = recentSearchStore
        self.clock = clock
    }

    func search(query: String) async throws -> [Event] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        do {
            let page = try await api.events(query: trimmed)
            try EventUpsert.upsert(page.items, into: store)
            // Read back from the cache, in the server's order (best match first).
            return try page.items.compactMap { try store.event(id: $0.id) }.map(EventMapper.domain(from:))
        } catch AppError.network {
            return try cachedMatches(trimmed)
        }
    }

    /// The pre-9A search, over cached events only.
    private func cachedMatches(_ query: String) throws -> [Event] {
        let needle = query.lowercased()
        return try store.allEvents()
            .map(EventMapper.domain(from:))
            .filter { event in
                needle.isEmpty
                    || event.title.lowercased().contains(needle)
                    || event.description.lowercased().contains(needle)
                    || event.organizer.name.lowercased().contains(needle)
                    || (event.location.city?.lowercased().contains(needle) ?? false)
            }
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
