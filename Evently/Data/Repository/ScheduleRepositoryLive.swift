//
//  ScheduleRepositoryLive.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Offline-first `ScheduleRepository`: the API refreshes sessions into the
/// store, and bookmarks are toggled locally.
@MainActor
final class ScheduleRepositoryLive: ScheduleRepository {
    private let service: any ScheduleService
    private let store: ScheduleStore

    init(service: any ScheduleService, store: ScheduleStore) {
        self.service = service
        self.store = store
    }

    func refreshSchedule(eventId: String) async throws {
        let dtos = try await service.schedule(eventId: eventId)
        for dto in dtos {
            let session = try store.findOrCreateSession(id: dto.id)
            ScheduleSessionMapper.apply(dto, to: session)   // preserves isBookmarked
        }
        try store.save()
    }

    func sessions(forEvent eventId: String) throws -> [ScheduleSession] {
        try store.sessions(forEvent: eventId).map(ScheduleSessionMapper.domain(from:))
    }

    func setBookmark(_ isBookmarked: Bool, sessionId: String) throws {
        guard let session = try store.session(id: sessionId) else { throw AppError.notFound }
        session.isBookmarked = isBookmarked
        try store.save()
    }
}
