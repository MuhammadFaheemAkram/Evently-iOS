//
//  ScheduleRepositoryLive.swift
//  Evently
//
//  Created by BitFuse on 30/07/2026.
//

import Foundation

/// An event's sessions and the user's bookmarks, on the server (Phase 9A).
@MainActor
final class ScheduleRepositoryLive: ScheduleRepository {
    private let api: EventlyAPI
    private let store: ScheduleStore

    init(api: EventlyAPI, store: ScheduleStore) {
        self.api = api
        self.store = store
    }

    func refreshSchedule(eventId: String) async throws {
        let dtos = try await api.sessions(eventId: eventId)
        for dto in dtos {
            let session = try store.findOrCreateSession(id: dto.id)
            try ScheduleSessionMapper.apply(dto, eventId: eventId, to: session)
        }
        try store.save()
    }

    func sessions(forEvent eventId: String) throws -> [ScheduleSession] {
        try store.sessions(forEvent: eventId).map(ScheduleSessionMapper.domain(from:))
    }

    /// Server first (PUT / DELETE are idempotent), then the cached flag.
    func setBookmark(_ isBookmarked: Bool, sessionId: String) async throws {
        if isBookmarked {
            try await api.bookmarkSession(id: sessionId)
        } else {
            try await api.removeBookmark(id: sessionId)
        }
        guard let session = try store.session(id: sessionId) else { return }
        session.isBookmarked = isBookmarked
        try store.save()
    }
}
