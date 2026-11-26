//
//  APIDTOs.swift
//  Evently
//
//  Created by BitFuse on 26/11/2026.
//

import Foundation

// Phase 9A: the Evently API's JSON (FastAPI, `~/BitFuse/Python/evently-api`).
// Field names are the API's camelCase, except the OAuth2 token response
// (snake_case, by the OAuth2 standard). Enums stay Strings here and are
// mapped with a fallback, so a NEWER server with a new category can't break
// a whole list. Money is a String ("25.00"), never a Double.

// MARK: - Errors

/// Every error has this shape: {"detail", "code", "requestId", "errors"}.
struct APIErrorDTO: Decodable {
    let detail: String
    let code: String
    let requestId: String?
    let errors: [FieldErrorDTO]?
}

struct FieldErrorDTO: Decodable {
    let field: String?
    let location: String?
    let message: String
}

// MARK: - Auth

/// POST /auth/login and /auth/refresh.
struct TokenResponseDTO: Decodable {
    let accessToken: String
    let refreshToken: String
    let expiresIn: Int

    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case refreshToken = "refresh_token"
        case expiresIn = "expires_in"
    }
}

/// POST /auth/refresh and /auth/logout.
struct RefreshRequestDTO: Encodable {
    let refreshToken: String

    enum CodingKeys: String, CodingKey {
        case refreshToken = "refresh_token"
    }
}

/// POST /auth/register. The phone's time zone is sent: the server writes
/// notification texts ("Mon 07 Dec, 18:00") in the user's zone.
struct RegisterRequestDTO: Encodable {
    let email: String
    let password: String
    let fullName: String
    let timeZone: String
}

/// GET and PATCH /auth/me.
struct UserDTO: Decodable {
    let id: String
    let email: String
    let fullName: String
    let avatarUrl: String?
    let timeZone: String?
}

/// PATCH /auth/me. `avatarUrl: nil` is left out of the JSON (synthesized
/// `Encodable` skips nil), so an empty avatar field never clears the server's.
struct UpdateMeRequestDTO: Encodable {
    let fullName: String
    let avatarUrl: String?
}

// MARK: - Events

struct OrganizerSummaryDTO: Codable {
    let id: String
    let name: String
    let avatarUrl: String?
}

/// GET /organizers/{id}, and inside an event's detail.
struct OrganizerDTO: Decodable {
    let id: String
    let name: String
    let bio: String?
    let avatarUrl: String?
    let upcomingEventCount: Int?
}

/// One event in a list (GET /events, /me/saved-events, /organizers/{id}/events).
/// A summary has NO description and NO address: it must not overwrite those
/// on a cached detail (see `EventUpsert`).
struct EventSummaryDTO: Decodable {
    let id: String
    let title: String
    let category: String
    let startsAt: String
    let endsAt: String
    let locationType: String
    let venueName: String?
    let city: String?
    let bannerUrl: String?
    let isFeatured: Bool?
    let organizer: OrganizerSummaryDTO
    let priceType: String
    let attendeeCount: Int
    let seatsLeft: Int
    let isSaved: Bool?
    let isRsvped: Bool?
}

/// One ticket type of an event.
struct TicketTypeDTO: Decodable {
    let id: String
    let kind: String
    let price: String
    let currency: String
    let capacity: Int
    let seatsLeft: Int
}

/// GET /events/{id}: the summary's fields plus description, address and
/// the ticket types. 404 for unknown, draft and cancelled events.
struct EventDetailDTO: Decodable {
    let id: String
    let title: String
    let category: String
    let startsAt: String
    let endsAt: String
    let locationType: String
    let venueName: String?
    let city: String?
    let bannerUrl: String?
    let isFeatured: Bool?
    let organizer: OrganizerDTO
    let priceType: String
    let attendeeCount: Int
    let seatsLeft: Int
    let isSaved: Bool?
    let isRsvped: Bool?
    let description: String?
    let address: String?
    let ticketTypes: [TicketTypeDTO]?
}

/// A page of events. `nextCursor` is opaque: send it back for the next page
/// (Load more arrives in Phase 9B); nil = last page.
struct EventPageDTO: Decodable {
    let items: [EventSummaryDTO]
    let nextCursor: String?
    let limit: Int
}

/// GET /events/{id}/sessions.
struct ScheduleSessionDTO: Decodable {
    let id: String
    let title: String
    let speakerName: String?
    let startsAt: String
    let endsAt: String
    let isBookmarked: Bool?
}

// MARK: - Tickets

/// POST /events/{id}/rsvp (with an `Idempotency-Key` header).
struct RsvpRequestDTO: Encodable {
    let ticketTypeId: String
    let attendeeNote: String?
}

/// A ticket carries a copy of its event, so it never depends on the event
/// being cached.
struct TicketEventDTO: Decodable {
    let id: String
    let title: String
    let status: String          // PUBLISHED, CANCELLED, …
    let startsAt: String
    let endsAt: String
    let locationType: String
    let venueName: String?
    let address: String?
    let city: String?
    let organizerName: String?
    let cancellationReason: String?
}

struct TicketTypeInfoDTO: Decodable {
    let id: String
    let kind: String
    let price: String
    let currency: String
}

/// GET /me/tickets?when=upcoming|past, POST …/rsvp, POST /me/tickets/{id}/cancel.
struct TicketDTO: Decodable {
    let id: String
    let code: String
    let status: String          // REGISTERED, CHECKED_IN, CANCELLED
    let attendeeNote: String?
    let createdAt: String
    let event: TicketEventDTO
    let ticketType: TicketTypeInfoDTO
}
