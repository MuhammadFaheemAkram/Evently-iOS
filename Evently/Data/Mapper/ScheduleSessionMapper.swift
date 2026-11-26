//
//  ScheduleSessionMapper.swift
//  Evently
//
//  Created by BitFuse on 30/07/2026.
//

import Foundation

/// `ScheduleSessionEntity` ↔ `ScheduleSession`, and the API's sessions (Phase 9A).
enum ScheduleSessionMapper {
    static func domain(from entity: ScheduleSessionEntity) -> ScheduleSession {
        ScheduleSession(
            id: entity.id,
            eventId: entity.eventId,
            title: entity.title,
            speakerName: entity.speakerName,
            startTime: entity.startTime,
            endTime: entity.endTime,
            isBookmarked: entity.isBookmarked
        )
    }

    /// The bookmark comes from the server too (it's the user's, on any phone).
    static func apply(_ dto: ScheduleSessionDTO, eventId: String, to entity: ScheduleSessionEntity) throws {
        entity.eventId = eventId
        entity.title = dto.title
        entity.speakerName = dto.speakerName ?? ""
        entity.startTime = try APIFormat.date(dto.startsAt)
        entity.endTime = try APIFormat.date(dto.endsAt)
        entity.isBookmarked = dto.isBookmarked ?? false
    }
}
