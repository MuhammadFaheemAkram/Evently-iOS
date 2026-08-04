//
//  Organizer.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// The entity that hosts an event. Rendered on the organizer profile screen and
/// previewed on event detail.
struct Organizer: Identifiable, Sendable, Equatable, Hashable {
    let id: String
    let name: String
    let bio: String
    let avatarURL: URL?
    let totalEvents: Int

    init(id: String, name: String, bio: String, avatarURL: URL? = nil, totalEvents: Int = 0) {
        self.id = id
        self.name = name
        self.bio = bio
        self.avatarURL = avatarURL
        self.totalEvents = totalEvents
    }
}
