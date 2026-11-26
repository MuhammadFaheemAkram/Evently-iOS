//
//  EventRepositories.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Reads events from the offline store and refreshes them from the API.
///
/// Reads are synchronous (they hit SwiftData on the main actor); refreshes are
/// `async` because they simulate the network. The UI observes the store, so a
/// refresh updates the store and the reads reflect it.
protocol EventRepository: Sendable {
    /// Pull the latest events from the API into the local store.
    /// Phase 9B: the upcoming list starts again from page 1.
    func refreshEvents() async throws

    /// Phase 9B: the server has another page of upcoming events.
    var canLoadMoreUpcoming: Bool { get }
    /// Phase 9B: the next page, with the server's cursor.
    func loadMoreUpcoming() async throws

    func featuredEvents() throws -> [Event]
    func upcomingEvents() throws -> [Event]
    func events(in category: EventCategory) throws -> [Event]
    func event(id: String) throws -> Event?

    /// Refresh a single event's detail from the API and return it.
    @discardableResult
    func refreshEventDetail(id: String) async throws -> Event
}

/// Manages the user's saved (favorited) events, entirely offline.
protocol SavedEventRepository: Sendable {
    func savedEvents() throws -> [Event]
    func isSaved(eventId: String) throws -> Bool
    /// Phase 9A: server first (`PUT` / `DELETE /me/saved-events/{id}`).
    func setSaved(_ isSaved: Bool, eventId: String) async throws
    /// Phase 9A: `GET /me/saved-events` into the cache.
    func refreshSavedEvents() async throws
}

/// Searches events via the API and tracks recent search terms.
protocol SearchRepository: Sendable {
    /// Search the API, persist matches offline, and return them with correct
    /// saved/RSVP flags.
    func search(query: String) async throws -> [Event]

    func recentSearches() throws -> [String]
    func addRecentSearch(_ query: String) throws
    func clearRecentSearches() throws
}
