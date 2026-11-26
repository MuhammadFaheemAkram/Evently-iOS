//
//  EventUseCases.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Use cases are thin, named operations that sit between view models and
/// repositories. They keep view models declarative ("refresh events", "save
/// this event") and give each business action a single, testable entry point.
///
/// Reads are snapshot reads from the SwiftData-backed repositories — since the
/// store is the single source of truth, re-reading after a change *is* the
/// observation mechanism in this phase.

/// Pull the latest events from the API into the local store.
@MainActor
struct RefreshEventsUseCase {
    let repository: any EventRepository
    func callAsFunction() async throws {
        try await repository.refreshEvents()
    }
}

/// Current featured events from the store.
@MainActor
struct ObserveFeaturedEventsUseCase {
    let repository: any EventRepository
    func callAsFunction() throws -> [Event] {
        try repository.featuredEvents()
    }
}

/// Current upcoming events, optionally filtered to a single category.
@MainActor
struct ObserveUpcomingEventsUseCase {
    let repository: any EventRepository
    func callAsFunction(category: EventCategory? = nil) throws -> [Event] {
        if let category {
            return try repository.events(in: category)
        }
        return try repository.upcomingEvents()
    }
}

/// Cached event detail from the store (nil if not present yet).
@MainActor
struct GetEventDetailUseCase {
    let repository: any EventRepository
    func callAsFunction(id: String) throws -> Event? {
        try repository.event(id: id)
    }
}

/// Refresh a single event's detail from the API into the store.
@MainActor
struct RefreshEventDetailUseCase {
    let repository: any EventRepository
    @discardableResult
    func callAsFunction(id: String) async throws -> Event {
        try await repository.refreshEventDetail(id: id)
    }
}

/// Save an event for offline access.
@MainActor
struct SaveEventUseCase {
    let repository: any SavedEventRepository
    func callAsFunction(eventId: String) async throws {
        try await repository.setSaved(true, eventId: eventId)
    }
}

/// Remove an event from saved.
@MainActor
struct UnsaveEventUseCase {
    let repository: any SavedEventRepository
    func callAsFunction(eventId: String) async throws {
        try await repository.setSaved(false, eventId: eventId)
    }
}

/// Phase 9B: the next page of upcoming events (Discover's "Load more").
struct LoadMoreUpcomingEventsUseCase {
    let repository: any EventRepository
    var canLoadMore: Bool { repository.canLoadMoreUpcoming }
    func callAsFunction() async throws { try await repository.loadMoreUpcoming() }
}

/// Phase 9B: live seats for one event while a screen shows it.
struct WatchLiveSeatsUseCase {
    let repository: any LiveSeatsRepository
    func callAsFunction(eventId: String) -> AsyncStream<LiveStatus> { repository.watch(eventId: eventId) }
}
