//
//  LiveRepositories.swift
//  Evently
//
//  Created by BitFuse on 27/11/2026.
//

import Foundation

/// Phase 9B: live seats for one event while someone looks at it.
protocol LiveSeatsRepository: Sendable {
    /// Keeps a live connection open (reconnecting when it drops) until the
    /// caller stops iterating, e.g. its SwiftUI `.task` is cancelled because
    /// the screen went away. Every update is written into the cache.
    func watch(eventId: String) -> AsyncStream<LiveStatus>
}

/// Phase 9B: the notifications the server sent. Online only: the list is
/// short, the server is the record, and nothing else reads it offline.
protocol InboxRepository: Sendable {
    func notifications() async throws -> [InboxItem]
}
