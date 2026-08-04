//
//  OrganizerDTO.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Wire representation of an organizer, embedded in events and returned by
/// `OrganizerService`.
struct OrganizerDTO: Codable, Sendable, Equatable {
    let id: String
    let name: String
    let bio: String
    let avatarURL: URL?
    let totalEvents: Int
}
