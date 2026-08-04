//
//  FakeEventService.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// In-memory, JSON-backed implementation of `EventService`.
///
/// Decodes bundled seed data, simulates network latency, and offers an error
/// toggle (off by default) so error states are easy to exercise. It is a value
/// type, so it is trivially `Sendable` and safe to share across tasks.
struct FakeEventService: EventService {
    var loader = BundledJSONLoader()
    var artificialDelay: Duration = .milliseconds(400)
    var shouldThrowError = false

    private func simulateNetwork() async throws {
        if artificialDelay > .zero {
            try await Task.sleep(for: artificialDelay)
        }
        if shouldThrowError { throw AppError.network }
    }

    private func allEvents() throws -> [EventDTO] {
        try loader.loadArray("events", as: EventDTO.self)
    }

    func featuredEvents() async throws -> [EventDTO] {
        try await simulateNetwork()
        return try allEvents()
            .filter(\.isFeatured)
            .sorted { $0.startTime < $1.startTime }
    }

    func upcomingEvents() async throws -> [EventDTO] {
        try await simulateNetwork()
        return try allEvents()
            .sorted { $0.startTime < $1.startTime }
    }

    func searchEvents(query: String) async throws -> [EventDTO] {
        try await simulateNetwork()
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !needle.isEmpty else { return [] }
        return try allEvents().filter { event in
            event.title.lowercased().contains(needle)
                || event.organizer.name.lowercased().contains(needle)
                || (event.location.venue?.lowercased().contains(needle) ?? false)
                || (event.location.city?.lowercased().contains(needle) ?? false)
        }
    }

    func eventDetail(id: String) async throws -> EventDTO {
        try await simulateNetwork()
        guard let event = try allEvents().first(where: { $0.id == id }) else {
            throw AppError.notFound
        }
        return event
    }

    func rsvp(_ request: RsvpRequestDTO) async throws -> TicketDTO {
        try await simulateNetwork()
        return TicketDTO(
            id: UUID().uuidString,
            eventId: request.eventId,
            userName: request.userName,
            ticketType: request.ticketType,
            qrCodeText: "EVENTLY-\(request.eventId)-\(UUID().uuidString.prefix(8))",
            createdAt: Date()
        )
    }

    func cancelRsvp(eventId: String) async throws {
        try await simulateNetwork()
        // The fake backend has nothing to persist; cancellation is reflected in
        // SwiftData by the repository layer.
    }
}
