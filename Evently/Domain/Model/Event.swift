//
//  Event.swift
//  Evently
//
//  Created by BitFuse on 05/08/2026.
//

import Foundation

/// The core domain model of the app.
///
/// A plain, `Sendable` value type decoupled from both the wire format
/// (`EventDTO`) and the persistence layer (`EventEntity`). `isSaved` / `isRsvped`
/// are `var` because they reflect per-user state that toggles at runtime.
struct Event: Identifiable, Sendable, Equatable, Hashable {
    let id: String
    let title: String
    let description: String
    let category: EventCategory
    let organizer: Organizer
    let startTime: Date
    let endTime: Date
    let location: EventLocation
    let bannerURL: URL?
    let attendeeCount: Int
    var isSaved: Bool
    var isRsvped: Bool
    let priceType: PriceType
    // Phase 9A: from the server.
    let isFeatured: Bool
    let seatsLeft: Int
    /// Only after the detail was loaded (`GET /events/{id}`); lists have none.
    let address: String?
    /// The ticket types on sale; empty until the detail was loaded.
    let ticketOptions: [TicketOption]

    init(
        id: String,
        title: String,
        description: String,
        category: EventCategory,
        organizer: Organizer,
        startTime: Date,
        endTime: Date,
        location: EventLocation,
        bannerURL: URL? = nil,
        attendeeCount: Int = 0,
        isSaved: Bool = false,
        isRsvped: Bool = false,
        priceType: PriceType = .free,
        isFeatured: Bool = false,
        seatsLeft: Int = 0,
        address: String? = nil,
        ticketOptions: [TicketOption] = []
    ) {
        self.id = id
        self.title = title
        self.description = description
        self.category = category
        self.organizer = organizer
        self.startTime = startTime
        self.endTime = endTime
        self.location = location
        self.bannerURL = bannerURL
        self.attendeeCount = attendeeCount
        self.isSaved = isSaved
        self.isRsvped = isRsvped
        self.priceType = priceType
        self.isFeatured = isFeatured
        self.seatsLeft = seatsLeft
        self.address = address
        self.ticketOptions = ticketOptions
    }

    /// True once the event's start time is in the past relative to `reference`.
    func hasStarted(asOf reference: Date) -> Bool {
        startTime <= reference
    }
}
