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
protocol EventRepository {
    /// Pull the latest events from the API into the local store.
    func refreshEvents() async throws

    func featuredEvents() throws -> [Event]
    func upcomingEvents() throws -> [Event]
    func events(in category: EventCategory) throws -> [Event]
    func event(id: String) throws -> Event?

    /// Refresh a single event's detail from the API and return it.
    @discardableResult
    func refreshEventDetail(id: String) async throws -> Event
}

/// Manages the user's saved (favorited) events, entirely offline.
protocol SavedEventRepository {
    func savedEvents() throws -> [Event]
    func isSaved(eventId: String) throws -> Bool
    func setSaved(_ isSaved: Bool, eventId: String) throws
}

/// Searches events via the API and tracks recent search terms.
protocol SearchRepository {
    /// Search the API, persist matches offline, and return them with correct
    /// saved/RSVP flags.
    func search(query: String) async throws -> [Event]

    func recentSearches() throws -> [String]
    func addRecentSearch(_ query: String) throws
    func clearRecentSearches() throws
}
