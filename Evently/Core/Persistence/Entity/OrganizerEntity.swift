//
//  OrganizerEntity.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation
import SwiftData

/// SwiftData persistence model for an organizer.
///
/// Kept separate from the domain `Organizer` (a `Sendable` struct) so the
/// storage schema can evolve independently. `id` is unique so upserts replace
/// rather than duplicate.
@Model
final class OrganizerEntity {
    @Attribute(.unique) var id: String
    var name: String
    var bio: String
    var avatarURL: URL?
    var totalEvents: Int

    /// Events hosted by this organizer. The inverse is declared here so the
    /// relationship is defined on exactly one side.
    @Relationship(deleteRule: .nullify, inverse: \EventEntity.organizer)
    var events: [EventEntity]

    init(
        id: String,
        name: String,
        bio: String,
        avatarURL: URL? = nil,
        totalEvents: Int = 0,
        events: [EventEntity] = []
    ) {
        self.id = id
        self.name = name
        self.bio = bio
        self.avatarURL = avatarURL
        self.totalEvents = totalEvents
        self.events = events
    }
}
