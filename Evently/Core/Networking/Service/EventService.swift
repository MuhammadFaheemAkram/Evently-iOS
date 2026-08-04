//
//  EventService.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// The (fake) remote API for events. Modelled on a Retrofit-style protocol so a
/// real `URLSession` implementation could replace the fake without changing any
/// caller. All members are `async throws` and `Sendable`.
protocol EventService: Sendable {
    func featuredEvents() async throws -> [EventDTO]
    func upcomingEvents() async throws -> [EventDTO]
    func searchEvents(query: String) async throws -> [EventDTO]
    func eventDetail(id: String) async throws -> EventDTO
    func rsvp(_ request: RsvpRequestDTO) async throws -> TicketDTO
    func cancelRsvp(eventId: String) async throws
}

/// The (fake) remote API for organizers.
protocol OrganizerService: Sendable {
    func organizer(id: String) async throws -> OrganizerDTO
}

/// The (fake) remote API for event schedules.
protocol ScheduleService: Sendable {
    func schedule(eventId: String) async throws -> [ScheduleSessionDTO]
}
