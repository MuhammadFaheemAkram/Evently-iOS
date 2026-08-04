//
//  EventDetailSupportUseCases.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Fetch an organizer (offline-first: cached if present, else from the API).
@MainActor
struct GetOrganizerUseCase {
    let repository: any OrganizerRepository
    func callAsFunction(id: String) async throws -> Organizer {
        try await repository.organizer(id: id)
    }
}

/// Current stored schedule sessions for an event.
@MainActor
struct ObserveEventScheduleUseCase {
    let repository: any ScheduleRepository
    func callAsFunction(eventId: String) throws -> [ScheduleSession] {
        try repository.sessions(forEvent: eventId)
    }
}

/// Refresh an event's schedule from the API into the store.
@MainActor
struct RefreshEventScheduleUseCase {
    let repository: any ScheduleRepository
    func callAsFunction(eventId: String) async throws {
        try await repository.refreshSchedule(eventId: eventId)
    }
}
