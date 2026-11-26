//
//  EventRepositoryLive.swift
//  Evently
//
//  Created by BitFuse on 30/07/2026.
//

import Foundation

/// Events from the Evently API, cached in SwiftData (Phase 9A).
///
/// Reads come from the cache (instant, offline); `refresh…` downloads.
@MainActor
final class EventRepositoryLive: EventRepository {
    private let api: EventlyAPI
    private let store: EventStore

    /// Phase 9B: small on purpose. The demo data has 7 public events, so with
    /// 5 per page "Load more" really appears. A real app would use ~20.
    static let upcomingPageSize = 5

    /// Phase 9B: where the next page of upcoming events starts; nil = no
    /// more pages. In memory only: after a relaunch the list starts at page 1.
    private var upcomingCursor: String?
    /// Counts refreshes, so a "Load more" answer that arrives AFTER a
    /// refresh started again from page 1 is not used (its cursor is stale).
    /// (Android guards the same race with a Mutex.)
    private var listGeneration = 0
    private var isLoadingMore = false

    init(api: EventlyAPI, store: EventStore) {
        self.api = api
        self.store = store
    }

    /// Featured and upcoming, requested AT THE SAME TIME (`async let`).
    ///
    /// Then the cache is made to match: events the server no longer lists
    /// (past, cancelled, unpublished) are removed, unless the user saved or
    /// booked them (their screens still need them).
    func refreshEvents() async throws {
        async let featuredPage = api.events(featured: true)
        async let upcomingPage = api.events(limit: Self.upcomingPageSize)
        listGeneration += 1
        let (featured, upcoming) = try await (featuredPage, upcomingPage)

        try EventUpsert.upsert(upcoming.items, into: store)
        try EventUpsert.upsert(featured.items, into: store)

        let featuredIds = Set(featured.items.map(\.id))
        let listedIds = featuredIds.union(upcoming.items.map(\.id))
        for event in try store.allEvents() {
            event.isFeatured = featuredIds.contains(event.id)
            if !listedIds.contains(event.id) && !event.isSaved && !event.isRsvped {
                store.delete(event)
            }
        }
        try store.save()
        upcomingCursor = upcoming.nextCursor // a refresh starts again from page 1
    }

    var canLoadMoreUpcoming: Bool { upcomingCursor != nil }

    /// CURSOR paging (backend Phase 4). `nextCursor` says "continue after the
    /// (start time, id) of the last event you got", so an event added or
    /// removed meanwhile can't make the next page skip or repeat one, which
    /// OFFSET paging ("skip 5") would.
    func loadMoreUpcoming() async throws {
        // Two quick taps would otherwise send the same cursor twice.
        guard let cursor = upcomingCursor, !isLoadingMore else { return }
        isLoadingMore = true
        defer { isLoadingMore = false }

        let generation = listGeneration
        let page = try await api.events(limit: Self.upcomingPageSize, cursor: cursor)
        guard generation == listGeneration else { return } // a refresh started meanwhile

        try EventUpsert.upsert(page.items, into: store)
        try store.save()
        upcomingCursor = page.nextCursor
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

    /// The full event: description, address, ticket types with seats left.
    /// A 404 means it's gone (cancelled or unpublished): the cached copy goes too.
    @discardableResult
    func refreshEventDetail(id: String) async throws -> Event {
        do {
            let dto = try await api.event(id: id)
            try EventUpsert.upsert(dto, into: store)
        } catch AppError.server(_, _, 404) {
            if let cached = try store.event(id: id) {
                store.delete(cached)
                try store.save()
            }
            throw AppError.notFound
        }
        guard let event = try event(id: id) else { throw AppError.notFound }
        return event
    }
}
