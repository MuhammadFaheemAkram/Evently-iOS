//
//  EventUpsert.swift
//  Evently
//
//  Created by BitFuse on 30/07/2026.
//

import Foundation

/// The ONE place that writes the server's events into SwiftData (Phase 9A;
/// Android: `EventCache`). Every list and detail goes through here, so the
/// rules live in one spot:
/// - a summary never blanks a loaded detail (description, address, tickets);
/// - the organizer row is shared by all its events;
/// - the user's flags (saved, RSVP) come from the server.
@MainActor
enum EventUpsert {
    static func upsert(_ dtos: [EventSummaryDTO], into store: EventStore) throws {
        for dto in dtos {
            let organizer = try store.findOrCreateOrganizer(id: dto.organizer.id)
            OrganizerMapper.apply(dto.organizer, to: organizer)
            let event = try store.findOrCreateEvent(id: dto.id)
            try EventMapper.apply(dto, to: event)
            event.organizer = organizer
        }
        try store.save()
    }

    static func upsert(_ dto: EventDetailDTO, into store: EventStore) throws {
        let organizer = try store.findOrCreateOrganizer(id: dto.organizer.id)
        OrganizerMapper.apply(dto.organizer, to: organizer)
        let event = try store.findOrCreateEvent(id: dto.id)
        try EventMapper.apply(dto, to: event)
        event.organizer = organizer
        try store.save()
    }
}
