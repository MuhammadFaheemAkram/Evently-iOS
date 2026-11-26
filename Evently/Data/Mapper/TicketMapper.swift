//
//  TicketMapper.swift
//  Evently
//
//  Created by BitFuse on 30/07/2026.
//

import Foundation

/// `TicketEntity` ↔ `Ticket`, and the API's ticket JSON (Phase 9A).
enum TicketMapper {
    static func domain(from entity: TicketEntity) -> Ticket {
        Ticket(
            id: entity.id,
            eventId: entity.eventId,
            userName: entity.userName,
            ticketType: TicketType(rawValue: entity.ticketTypeRaw) ?? .standard,
            qrCodeText: entity.qrCodeText,
            createdAt: entity.createdAt,
            status: TicketStatus(rawValue: entity.statusRaw) ?? .registered,
            eventTitle: entity.eventTitle,
            eventStart: entity.eventStart,
            eventEnd: entity.eventEnd,
            eventLocation: EventLocation(isOnline: entity.eventIsOnline, venue: entity.eventVenue, city: entity.eventCity),
            isEventCancelled: entity.isEventCancelled
        )
    }

    /// `userName`: the server's ticket has no name on it; the logged-in
    /// user's name is shown, as on the old fake tickets.
    static func entity(from dto: TicketDTO, userName: String) throws -> TicketEntity {
        let entity = TicketEntity(
            id: dto.id,
            eventId: dto.event.id,
            userName: userName,
            ticketTypeRaw: APIFormat.ticketType(dto.ticketType.kind).rawValue,
            qrCodeText: dto.code,
            createdAt: try APIFormat.date(dto.createdAt)
        )
        try apply(dto, to: entity)
        return entity
    }

    static func apply(_ dto: TicketDTO, to entity: TicketEntity) throws {
        entity.statusRaw = APIFormat.ticketStatus(dto.status).rawValue
        entity.eventTitle = dto.event.title
        entity.eventStart = try APIFormat.date(dto.event.startsAt)
        entity.eventEnd = try APIFormat.date(dto.event.endsAt)
        entity.eventIsOnline = dto.event.locationType == "ONLINE"
        entity.eventVenue = dto.event.venueName
        entity.eventCity = dto.event.city
        entity.isEventCancelled = dto.event.status == "CANCELLED"
    }
}
