//
//  EventMapper.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Translates between the event's wire (`EventDTO`), persistence
/// (`EventEntity`), and domain (`Event`) representations.
///
/// Raw enum strings are decoded defensively (unknown values fall back to a safe
/// default) so a malformed payload can never crash the app.
enum EventMapper {
    static func domain(from entity: EventEntity) -> Event {
        let organizer = entity.organizer.map(OrganizerMapper.domain(from:))
            ?? Organizer(id: "unknown", name: "Unknown organizer", bio: "")

        return Event(
            id: entity.id,
            title: entity.title,
            description: entity.eventDescription,
            category: EventCategory(rawValue: entity.categoryRaw) ?? .technology,
            organizer: organizer,
            startTime: entity.startTime,
            endTime: entity.endTime,
            location: EventLocation(
                isOnline: entity.isOnline,
                venue: entity.venue,
                city: entity.city
            ),
            bannerURL: entity.bannerURL,
            attendeeCount: entity.attendeeCount,
            isSaved: entity.isSaved,
            isRsvped: entity.isRsvped,
            priceType: PriceType(rawValue: entity.priceTypeRaw) ?? .free
        )
    }

    /// Copy DTO fields onto a (new or existing) entity, **preserving** the
    /// per-user `isSaved` / `isRsvped` flags that the API does not own.
    static func apply(_ dto: EventDTO, to entity: EventEntity) {
        entity.title = dto.title
        entity.eventDescription = dto.description
        entity.categoryRaw = dto.category
        entity.startTime = dto.startTime
        entity.endTime = dto.endTime
        entity.isOnline = dto.location.isOnline
        entity.venue = dto.location.venue
        entity.city = dto.location.city
        entity.bannerURL = dto.bannerURL
        entity.attendeeCount = dto.attendeeCount
        entity.priceTypeRaw = dto.priceType
        entity.isFeatured = dto.isFeatured
    }
}
