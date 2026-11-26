//
//  ContentRepositories.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Reads an event's schedule from the offline store, refreshes it from the API,
/// and toggles per-session bookmarks.
protocol ScheduleRepository: Sendable {
    func refreshSchedule(eventId: String) async throws
    func sessions(forEvent eventId: String) throws -> [ScheduleSession]
    /// Phase 9A: `PUT` / `DELETE /me/bookmarks/{sessionId}`.
    func setBookmark(_ isBookmarked: Bool, sessionId: String) async throws
}

/// Reads organizer profiles (offline-first) and their hosted events.
protocol OrganizerRepository: Sendable {
    func organizer(id: String) async throws -> Organizer
    func events(forOrganizer organizerId: String) throws -> [Event]
}

/// Reads and updates the single demo user profile.
protocol ProfileRepository: Sendable {
    /// The cached profile (nil before the first download).
    func profile() throws -> UserProfile?
    /// Phase 9A: `GET /auth/me` into the cache.
    @discardableResult
    func refreshProfile() async throws -> UserProfile
    /// Phase 9A: `PATCH /auth/me` (name and avatar; the email is read-only).
    func updateProfile(_ profile: UserProfile) async throws
}
