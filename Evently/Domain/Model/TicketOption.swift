//
//  TicketOption.swift
//  Evently
//
//  Created by BitFuse on 26/11/2026.
//

import Foundation

/// One ticket type an event really sells (Phase 9A), from `GET /events/{id}`:
/// its own server id, an exact price and the seats left.
///
/// Before 9A every event offered the same four fixed types and always had
/// room. Now an event offers only what its organizer set up, and a sold-out
/// type can't be chosen. `Codable` so SwiftData can store the list inside
/// `EventEntity` as a composite attribute (no extra table needed).
struct TicketOption: Identifiable, Codable, Sendable, Equatable, Hashable {
    let id: String
    let type: TicketType
    let price: Decimal
    let currency: String
    let capacity: Int
    let seatsLeft: Int

    var isSoldOut: Bool { seatsLeft <= 0 }

    /// Phase 9B: the same type with a live seat count.
    func withSeatsLeft(_ seatsLeft: Int) -> TicketOption {
        TicketOption(id: id, type: type, price: price, currency: currency, capacity: capacity, seatsLeft: seatsLeft)
    }

    /// "Free" or "$25.00".
    var priceLabel: String {
        price == 0 ? "Free" : price.formatted(.currency(code: currency))
    }
}

/// A ticket's state on the server.
enum TicketStatus: String, Codable, Sendable {
    case registered
    case checkedIn
    case cancelled

    var displayName: String {
        switch self {
        case .registered: return "Registered"
        case .checkedIn: return "Checked in"
        case .cancelled: return "Cancelled"
        }
    }
}
