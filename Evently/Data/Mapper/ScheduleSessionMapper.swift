//
//  ScheduleSessionMapper.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Translates between the session's wire (`ScheduleSessionDTO`), persistence
/// (`ScheduleSessionEntity`), and domain (`ScheduleSession`) representations.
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

    /// Copy DTO fields onto an entity, preserving the per-user `isBookmarked`
    /// flag which the API does not own.
    static func apply(_ dto: ScheduleSessionDTO, to entity: ScheduleSessionEntity) {
        entity.eventId = dto.eventId
        entity.title = dto.title
        entity.speakerName = dto.speakerName
        entity.startTime = dto.startTime
        entity.endTime = dto.endTime
    }
}
