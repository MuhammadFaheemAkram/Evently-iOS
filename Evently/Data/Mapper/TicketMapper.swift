//
//  TicketMapper.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Translates between the ticket's wire (`TicketDTO`), persistence
/// (`TicketEntity`), and domain (`Ticket`) representations.
enum TicketMapper {
    static func domain(from entity: TicketEntity) -> Ticket {
        Ticket(
            id: entity.id,
            eventId: entity.eventId,
            userName: entity.userName,
            ticketType: TicketType(rawValue: entity.ticketTypeRaw) ?? .standard,
            qrCodeText: entity.qrCodeText,
            createdAt: entity.createdAt
        )
    }

    static func entity(from dto: TicketDTO) -> TicketEntity {
        TicketEntity(
            id: dto.id,
            eventId: dto.eventId,
            userName: dto.userName,
            ticketTypeRaw: dto.ticketType,
            qrCodeText: dto.qrCodeText,
            createdAt: dto.createdAt
        )
    }
}
