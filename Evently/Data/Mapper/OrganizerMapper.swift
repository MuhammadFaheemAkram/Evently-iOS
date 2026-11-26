//
//  OrganizerMapper.swift
//  Evently
//
//  Created by BitFuse on 30/07/2026.
//

import Foundation

/// `OrganizerEntity` ↔ `Organizer`, and the API's organizer JSON (Phase 9A).
enum OrganizerMapper {
    static func domain(from entity: OrganizerEntity) -> Organizer {
        Organizer(
            id: entity.id,
            name: entity.name,
            bio: entity.bio,
            avatarURL: entity.avatarURL,
            totalEvents: entity.totalEvents
        )
    }

    /// The short form inside an event of a list: name and avatar only, so
    /// the bio and count already cached stay.
    static func apply(_ dto: OrganizerSummaryDTO, to entity: OrganizerEntity) {
        entity.name = dto.name
        entity.avatarURL = dto.avatarUrl.flatMap(URL.init(string:))
    }

    static func apply(_ dto: OrganizerDTO, to entity: OrganizerEntity) {
        entity.name = dto.name
        entity.bio = dto.bio ?? ""
        entity.avatarURL = dto.avatarUrl.flatMap(URL.init(string:))
        entity.totalEvents = dto.upcomingEventCount ?? 0
    }
}
