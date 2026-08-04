//
//  EventDTO.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// Wire representation of an event as returned by the (fake) API.
///
/// Deliberately loose about domain concerns: category/price are raw strings and
/// the organizer is embedded. Mapping to the domain `Event` happens in a mapper,
/// so a real backend could change this shape without touching the app.
struct EventDTO: Codable, Sendable, Equatable {
    let id: String
    let title: String
    let description: String
    let category: String
    let organizer: OrganizerDTO
    let startTime: Date
    let endTime: Date
    let location: EventLocationDTO
    let bannerURL: URL?
    let attendeeCount: Int
    let priceType: String
    let isFeatured: Bool
}

/// Wire representation of an event's location.
struct EventLocationDTO: Codable, Sendable, Equatable {
    let isOnline: Bool
    let venue: String?
    let city: String?
}
