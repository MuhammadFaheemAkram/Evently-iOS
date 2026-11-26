//
//  EventMapper.swift
//  Evently
//
//  Created by BitFuse on 30/07/2026.
//

import Foundation

/// `EventEntity` ↔ `Event`, and the API's event JSON → `EventEntity` (Phase 9A).
enum EventMapper {
    static func domain(from entity: EventEntity) -> Event {
        let organizer = entity.organizer.map(OrganizerMapper.domain(from:))
            ?? Organizer(id: "unknown", name: "Unknown organizer", bio: "")

        return Event(
            id: entity.id,
            title: entity.title,
            description: entity.eventDescription,
            category: EventCategory(rawValue: entity.categoryRaw) ?? .community,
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
            priceType: PriceType(rawValue: entity.priceTypeRaw) ?? .free,
            isFeatured: entity.isFeatured,
            seatsLeft: entity.seatsLeft,
            address: entity.address,
            ticketOptions: entity.ticketOptions
        )
    }

    /// A list item. Leaves description, address and ticket types alone: a
    /// summary has none, and blanking them would empty a detail screen that
    /// was already loaded (Android: `EventDao.upsertSummaries`).
    static func apply(_ dto: EventSummaryDTO, to entity: EventEntity) throws {
        entity.title = dto.title
        entity.categoryRaw = APIFormat.category(dto.category)
        entity.startTime = try APIFormat.date(dto.startsAt)
        entity.endTime = try APIFormat.date(dto.endsAt)
        entity.isOnline = dto.locationType == "ONLINE"
        entity.venue = dto.venueName
        entity.city = dto.city
        entity.bannerURL = dto.bannerUrl.flatMap(URL.init(string:))
        entity.attendeeCount = dto.attendeeCount
        entity.seatsLeft = dto.seatsLeft
        entity.priceTypeRaw = dto.priceType.lowercased()
        if let isFeatured = dto.isFeatured { entity.isFeatured = isFeatured }
        // The server knows the user's saved / RSVP state (a token was sent).
        if let isSaved = dto.isSaved { entity.isSaved = isSaved }
        if let isRsvped = dto.isRsvped { entity.isRsvped = isRsvped }
    }

    /// The full event: everything, including what a summary leaves out.
    static func apply(_ dto: EventDetailDTO, to entity: EventEntity) throws {
        entity.title = dto.title
        entity.categoryRaw = APIFormat.category(dto.category)
        entity.startTime = try APIFormat.date(dto.startsAt)
        entity.endTime = try APIFormat.date(dto.endsAt)
        entity.isOnline = dto.locationType == "ONLINE"
        entity.venue = dto.venueName
        entity.city = dto.city
        entity.bannerURL = dto.bannerUrl.flatMap(URL.init(string:))
        entity.attendeeCount = dto.attendeeCount
        entity.seatsLeft = dto.seatsLeft
        entity.priceTypeRaw = dto.priceType.lowercased()
        if let isFeatured = dto.isFeatured { entity.isFeatured = isFeatured }
        if let isSaved = dto.isSaved { entity.isSaved = isSaved }
        if let isRsvped = dto.isRsvped { entity.isRsvped = isRsvped }
        entity.eventDescription = dto.description ?? ""
        entity.address = dto.address
        // Cheapest first, compared as NUMBERS ("100.00" < "25.00" as text).
        entity.ticketOptions = try (dto.ticketTypes ?? [])
            .map(TicketOptionMapper.domain(from:))
            .sorted { $0.price < $1.price }
        entity.hasDetails = true
    }
}

enum TicketOptionMapper {
    static func domain(from dto: TicketTypeDTO) throws -> TicketOption {
        TicketOption(
            id: dto.id,
            type: APIFormat.ticketType(dto.kind),
            price: try APIFormat.decimal(dto.price),
            currency: dto.currency,
            capacity: dto.capacity,
            seatsLeft: dto.seatsLeft
        )
    }
}
