//
//  EventlyAPI.swift
//  Evently
//
//  Created by BitFuse on 26/11/2026.
//

import Foundation

/// The Evently API (FastAPI + PostgreSQL, port 8002), one function per
/// endpoint (Phase 9A). It replaces the three fake services.
///
/// Every call except login/register/refresh/logout sends the access token
/// (`APIClient` adds it and refreshes it). Public endpoints such as
/// `GET /events` accept a token too: with it, the server fills in the
/// per-user flags `isSaved` and `isRsvped`.
final class EventlyAPI {
    /// The API's maximum page size (422 above it).
    static let maxPageSize = 100
    static let defaultPageSize = 50

    private let client: APIClient

    init(client: APIClient) {
        self.client = client
    }

    private func path(_ base: String, _ id: String) -> String {
        "\(base)/\(id.lowercased())"
    }

    // MARK: - Auth (no token)

    func login(email: String, password: String) async throws -> TokenResponseDTO {
        try await client.send(.form("auth/login", ["username": email, "password": password]))
    }

    func register(_ request: RegisterRequestDTO) async throws -> UserDTO {
        try await client.send(.json("POST", "auth/register", request, isAuthenticated: false))
    }

    /// Revokes this refresh token on the server (204).
    func logout(refreshToken: String) async throws {
        try await client.sendWithoutResponse(.json("POST", "auth/logout", RefreshRequestDTO(refreshToken: refreshToken), isAuthenticated: false))
    }

    // MARK: - Profile

    func me() async throws -> UserDTO {
        try await client.send(.get("auth/me"))
    }

    func updateMe(_ request: UpdateMeRequestDTO) async throws -> UserDTO {
        try await client.send(.json("PATCH", "auth/me", request))
    }

    /// Phase 9B: PATCH /auth/me with ONLY {"timeZone": …} (see TimeZoneSync).
    func updateTimeZone(_ identifier: String) async throws -> UserDTO {
        try await client.send(.json("PATCH", "auth/me", TimeZoneUpdateDTO(timeZone: identifier)))
    }

    // MARK: - Events

    /// Upcoming published events, soonest first.
    /// - Parameters:
    ///   - featured: true = only featured ones.
    ///   - query: full-text search on the server ("workshops" also finds "Workshop").
    ///   - cursor: Phase 9B: the `nextCursor` of the previous page (Load more).
    func events(featured: Bool? = nil, query: String? = nil, limit: Int = defaultPageSize, cursor: String? = nil) async throws -> EventPageDTO {
        var items = [URLQueryItem(name: "limit", value: String(limit))]
        if let featured { items.append(URLQueryItem(name: "featured", value: featured ? "true" : "false")) }
        if let query { items.append(URLQueryItem(name: "q", value: query)) }
        if let cursor { items.append(URLQueryItem(name: "cursor", value: cursor)) }
        return try await client.send(.get("events", query: items))
    }

    /// 404 for unknown, draft and cancelled events.
    func event(id: String) async throws -> EventDetailDTO {
        try await client.send(.get(path("events", id)))
    }

    func sessions(eventId: String) async throws -> [ScheduleSessionDTO] {
        try await client.send(.get(path("events", eventId) + "/sessions"))
    }

    /// Books a seat. The Idempotency-Key (8–64 characters) makes a RETRY safe:
    /// if the first request reached the server but its answer was lost (a
    /// timeout on a train), the SAME key returns the SAME ticket instead of
    /// booking a second one (backend Phase 5).
    ///
    /// 409 codes: SOLD_OUT, ALREADY_REGISTERED, REGISTRATION_CLOSED.
    func rsvp(eventId: String, _ request: RsvpRequestDTO, idempotencyKey: String) async throws -> TicketDTO {
        var call = try APIRequest.json("POST", path("events", eventId) + "/rsvp", request)
        call.headers["Idempotency-Key"] = idempotencyKey
        return try await client.send(call)
    }

    // MARK: - Organizers

    func organizer(id: String) async throws -> OrganizerDTO {
        try await client.send(.get(path("organizers", id)))
    }

    func organizerEvents(id: String) async throws -> EventPageDTO {
        try await client.send(.get(path("organizers", id) + "/events", query: [
            URLQueryItem(name: "limit", value: String(Self.defaultPageSize)),
        ]))
    }

    // MARK: - Me: saved events and bookmarks

    func savedEvents() async throws -> EventPageDTO {
        try await client.send(.get("me/saved-events", query: [
            URLQueryItem(name: "limit", value: String(Self.maxPageSize)),
        ]))
    }

    /// PUT and DELETE are IDEMPOTENT: saving twice is fine (204 both times).
    func saveEvent(id: String) async throws {
        try await client.sendWithoutResponse(APIRequest(method: "PUT", path: path("me/saved-events", id)))
    }

    func unsaveEvent(id: String) async throws {
        try await client.sendWithoutResponse(.delete(path("me/saved-events", id)))
    }

    func bookmarkSession(id: String) async throws {
        try await client.sendWithoutResponse(APIRequest(method: "PUT", path: path("me/bookmarks", id)))
    }

    func removeBookmark(id: String) async throws {
        try await client.sendWithoutResponse(.delete(path("me/bookmarks", id)))
    }

    // MARK: - Me: tickets

    /// `when` = "upcoming" or "past". Cancelled tickets are included.
    func tickets(when: String) async throws -> [TicketDTO] {
        try await client.send(.get("me/tickets", query: [URLQueryItem(name: "when", value: when)]))
    }

    // MARK: - Me: notifications (Phase 9B)

    /// What the server SENT to this user, newest first.
    func notifications(limit: Int = defaultPageSize) async throws -> [SentNotificationDTO] {
        try await client.send(.get("me/notifications", query: [URLQueryItem(name: "limit", value: String(limit))]))
    }

    // MARK: - Settings (Phase 9B)

    func settings() async throws -> SettingsDTO {
        try await client.send(.get("settings"))
    }

    /// Sends ONE changed field (see `SettingsChangeDTO`); returns all settings.
    func updateSettings(_ change: SettingsChangeDTO) async throws -> SettingsDTO {
        try await client.send(.json("PATCH", "settings", change))
    }

    // MARK: - Me: tickets (cancel)

    /// Safe to retry: cancelling a cancelled ticket returns it unchanged.
    func cancelTicket(id: String) async throws -> TicketDTO {
        try await client.send(APIRequest(method: "POST", path: path("me/tickets", id) + "/cancel"))
    }
}
