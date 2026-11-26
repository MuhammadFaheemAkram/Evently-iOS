//
//  APIFormat.swift
//  Evently
//
//  Created by BitFuse on 26/11/2026.
//

import Foundation

/// The API's wire formats (Phase 9A). Unknown enum values FALL BACK instead
/// of failing: a newer server with a new category must not break the list
/// (the same rule as the Android app's mappers).
enum APIFormat {
    /// "2026-11-25T18:00:00Z" and "2026-11-24T20:59:50.739074Z" (fractions).
    static func date(_ text: String) throws -> Date {
        let withFractions = ISO8601DateFormatter()
        withFractions.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = withFractions.date(from: text) { return date }
        if let date = ISO8601DateFormatter().date(from: text) { return date }
        throw AppError.decoding
    }

    /// "25.00" → exact `Decimal` (POSIX: a "." whatever the phone's region).
    static func decimal(_ text: String) throws -> Decimal {
        guard let value = Decimal(string: text, locale: Locale(identifier: "en_US_POSIX")) else {
            throw AppError.decoding
        }
        return value
    }

    /// "TECHNOLOGY" → "technology"; unknown → "community".
    static func category(_ raw: String) -> String {
        EventCategory(rawValue: raw.lowercased())?.rawValue ?? EventCategory.community.rawValue
    }

    /// FREE, STANDARD, VIP, WORKSHOP_PASS; unknown → standard.
    static func ticketType(_ kind: String) -> TicketType {
        switch kind {
        case "FREE": return .free
        case "VIP": return .vip
        case "WORKSHOP_PASS": return .workshop
        default: return .standard
        }
    }

    static func ticketStatus(_ raw: String) -> TicketStatus {
        switch raw {
        case "CANCELLED": return .cancelled
        case "CHECKED_IN": return .checkedIn
        default: return .registered
        }
    }
}
