//
//  OrganizerMapper.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Translates between the organizer's wire (`OrganizerDTO`), persistence
/// (`OrganizerEntity`), and domain (`Organizer`) representations.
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

    static func domain(from dto: OrganizerDTO) -> Organizer {
        Organizer(
            id: dto.id,
            name: dto.name,
            bio: dto.bio,
            avatarURL: dto.avatarURL,
            totalEvents: dto.totalEvents
        )
    }

    /// Copy DTO fields onto a (new or existing) entity for upsert.
    static func apply(_ dto: OrganizerDTO, to entity: OrganizerEntity) {
        entity.name = dto.name
        entity.bio = dto.bio
        entity.avatarURL = dto.avatarURL
        entity.totalEvents = dto.totalEvents
    }
}
