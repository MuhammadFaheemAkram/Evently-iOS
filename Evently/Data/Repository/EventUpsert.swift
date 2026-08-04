//
//  EventUpsert.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Shared upsert routine for writing event DTOs into the store.
///
/// Both the event refresh and search paths need to merge API events into
/// SwiftData while preserving the per-user `isSaved` / `isRsvped` flags, so the
/// logic lives here rather than being duplicated across repositories.
enum EventUpsert {
    /// Upsert each DTO (and its organizer) into the store, then save.
    @MainActor
    static func upsert(_ dtos: [EventDTO], into store: EventStore) throws {
        for dto in dtos {
            let organizer = try store.findOrCreateOrganizer(id: dto.organizer.id)
            OrganizerMapper.apply(dto.organizer, to: organizer)

            let event = try store.findOrCreateEvent(id: dto.id)
            EventMapper.apply(dto, to: event)   // preserves isSaved / isRsvped
            event.organizer = organizer
        }
        try store.save()
    }
}
