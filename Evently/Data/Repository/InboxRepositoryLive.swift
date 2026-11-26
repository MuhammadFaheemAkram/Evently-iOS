//
//  InboxRepositoryLive.swift
//  Evently
//
//  Created by BitFuse on 27/11/2026.
//

import Foundation

/// Phase 9B: `GET /me/notifications`, straight to the screen (no cache).
final class InboxRepositoryLive: InboxRepository {
    private let api: EventlyAPI

    init(api: EventlyAPI) {
        self.api = api
    }

    func notifications() async throws -> [InboxItem] {
        try await api.notifications().map { dto in
            InboxItem(
                id: dto.id,
                kind: dto.kind,
                eventId: dto.eventId,
                title: dto.title,
                body: dto.body,
                sentAt: try APIFormat.date(dto.sentAt)
            )
        }
    }
}
