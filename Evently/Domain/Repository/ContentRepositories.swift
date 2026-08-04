//
//  ContentRepositories.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Reads an event's schedule from the offline store, refreshes it from the API,
/// and toggles per-session bookmarks.
protocol ScheduleRepository {
    func refreshSchedule(eventId: String) async throws
    func sessions(forEvent eventId: String) throws -> [ScheduleSession]
    func setBookmark(_ isBookmarked: Bool, sessionId: String) throws
}

/// Reads organizer profiles (offline-first) and their hosted events.
protocol OrganizerRepository {
    func organizer(id: String) async throws -> Organizer
    func events(forOrganizer organizerId: String) throws -> [Event]
}

/// Reads and updates the single demo user profile.
protocol ProfileRepository {
    func profile() throws -> UserProfile
    func updateProfile(_ profile: UserProfile) throws
}
