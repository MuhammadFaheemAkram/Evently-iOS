//
//  TicketType.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// The ticket tiers a user can select when they RSVP.
enum TicketType: String, CaseIterable, Identifiable, Codable, Sendable {
    case free
    case standard
    case vip
    case workshop

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .free: return "Free"
        case .standard: return "Standard"
        case .vip: return "VIP"
        case .workshop: return "Workshop Pass"
        }
    }

    var iconSystemName: String {
        switch self {
        case .free: return "ticket"
        case .standard: return "ticket.fill"
        case .vip: return "star.fill"
        case .workshop: return "hammer.fill"
        }
    }
}
