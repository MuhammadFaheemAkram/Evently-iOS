//
//  PriceType.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Whether an event is free or paid. Kept separate from `TicketType` because a
/// paid event can still offer multiple ticket tiers.
enum PriceType: String, Codable, Sendable, CaseIterable {
    case free
    case paid

    var displayName: String {
        switch self {
        case .free: return "Free"
        case .paid: return "Paid"
        }
    }
}
